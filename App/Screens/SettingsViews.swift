import SwiftUI

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    var body: some View {
        let s = model.state
        let phase: String = switch s.phase {
        case .pregnant: s.week().map { T("Hamilelik · \($0). hafta", "Pregnancy · Week \($0)") } ?? T("Hamilelik", "Pregnancy")
        case .postpartum: T("Doğum sonrası", "After birth")
        case .unspecified: T("Belirtilmedi", "Not specified")
        }
        let times = s.slots.sorted { $0.minutes < $1.minutes }.map { $0.date(on: .now).time() }.joined(separator: " · ")
        Page(title: T("Ayarlar", "Settings")) {
            VStack(spacing: 14) {
                RowCard(symbol: "person.fill", title: T("Profil ve gizlilik", "Profile and privacy"), subtitle: T("Ad, dil, Face ID", "Name, language, Face ID")) { model.push(.profile) }.rise(1)
                RowCard(symbol: "heart.fill", art: .plant, tint: Palette.mauve, glow: Palette.cream, title: T("Dönemim", "My stage"), subtitle: phase) { model.push(.phase) }.rise(2)
                RowCard(symbol: "stethoscope", art: .report, title: T("Doktorumun talimatı", "My doctor’s instructions"), subtitle: T("Not ve telefon numarası", "Note and phone number")) { model.push(.doctor) }.rise(3)
                RowCard(symbol: "bell.fill", art: .bell, tint: Palette.mauve, glow: Palette.cream, title: T("Hatırlatmalar", "Reminders"), subtitle: times.isEmpty ? T("Saat eklenmedi", "No times yet") : times) { model.push(.reminders) }.rise(4)
                RowCard(symbol: "lock.open.fill", title: T("Satın alma", "Purchase"), subtitle: s.fullAccess ? T("Tam erişim açık", "Full Access is on") : T("Tam erişim", "Full Access")) { model.push(.purchase) }.rise(5)
                // GEÇİCİ: yayından önce bu satırı ve TestData.swift'i kaldır.
                TestDataRow().rise(6)
                Footnote(text: T("Tanseli tıbbi tavsiye vermez, teşhis koymaz. Her zaman doktorunun talimatlarına uy.", "Tanseli does not give medical advice or diagnose. Always follow your doctor’s instructions.")).padding(.top, 10).rise(7)
            }.padding(.horizontal, 16)
        }
    }
}

struct ProfileView: View {
    @Environment(AppModel.self) private var model
    var body: some View {
        Page(title: T("Profil ve gizlilik", "Profile and privacy")) {
            VStack(spacing: 14) {
                FormRow(title: T("Ad", "Name")) {
                    TextField(T("Raporda görünür", "Shown on the report"), text: model.binding(\.name)).multilineTextAlignment(.trailing).textContentType(.name).foregroundStyle(Palette.ink)
                }.rise(1)
                FormRow(title: T("Dil", "Language")) {
                    Picker(T("Dil", "Language"), selection: model.binding(\.language)) { ForEach(Language.allCases) { Text($0.name).tag($0) } }.tint(Palette.plum)
                }.rise(2)
                FormRow(title: T("Face ID ile kilitle", "Lock with Face ID")) {
                    Toggle(T("Face ID ile kilitle", "Lock with Face ID"), isOn: Binding { model.state.locks } set: { on in
                        Task { if await Biometrics.check() { model.update { $0.locks = on } } }
                    }).labelsHidden().tint(Palette.button)
                }.rise(3)
                Footnote(text: T("Ölçümlerin bu telefonda kalır, hesap açılmaz. iPhone yedeğin açıksa yeni telefonuna onunla taşınır.", "Your readings stay on this phone, with no account. If iPhone backup is on, they move to a new phone with it.")).rise(4)
            }.padding(.horizontal, 16)
        }
    }
}

struct PhaseView: View {
    enum Change: Identifiable { case born, ended; var id: Self { self } }
    @Environment(AppModel.self) private var model
    @State private var change: Change?
    var body: some View {
        Page(title: T("Dönemim", "My stage")) {
            VStack(spacing: 14) {
                ArtView(art: .plant, size: 136).rise(0)
                if model.state.phase == .pregnant {
                    DueDateRow().rise(1)
                    if let w = model.state.week() { FormRow(title: T("Bugün", "Today")) { Text(T("\(w). hafta", "Week \(w)")).foregroundStyle(Palette.soft) }.rise(2) }
                    RowCard(symbol: "figure.and.child.holdinghands", title: T("Bebeğim doğdu", "My baby was born"), subtitle: T("Hafta sayacı kalkar", "The week counter goes away")) { change = .born }.padding(.top, 14).rise(3)
                    RowCard(symbol: "leaf.fill", tint: Palette.mauve, glow: Palette.cream, title: T("Hamileliğim sona erdi", "My pregnancy ended"), subtitle: T("Hafta bilgisi kalkar", "Week details go away")) { change = .ended }.rise(4)
                    Footnote(text: T("İkisinde de hafta bilgisi kalkar. Ölçümlerin olduğu gibi durur, istersen ölçmeye devam edersin.", "Either way, week details go away. Your readings stay as they are, and you can keep measuring if you like.")).rise(5)
                } else {
                    RowCard(symbol: "heart.fill", title: T("Hamileyim", "I’m pregnant"), subtitle: T("Raporunda haftan da görünür", "Your week shows on the report")) { withAnimation(.smooth) { model.update { $0.phase = .pregnant; $0.asksNewPlan = false } } }.rise(1)
                    if model.state.phase == .unspecified {
                        RowCard(symbol: "figure.and.child.holdinghands", tint: Palette.mauve, glow: Palette.cream, title: T("Doğum yaptım", "I’ve given birth"), subtitle: T("Doğum sonrası", "After birth")) { withAnimation(.smooth) { model.update { $0.phase = .postpartum } } }.rise(2)
                    }
                    Footnote(text: T("Ölçümlerin olduğu gibi durur.", "Your readings stay as they are.")).rise(3)
                }
            }.padding(.horizontal, 16)
        }
        .alert(change == .born ? T("Bebeğim doğdu", "My baby was born") : T("Hamileliğim sona erdi", "My pregnancy ended"),
               isPresented: Binding { change != nil } set: { if !$0 { change = nil } }, presenting: change) { c in
            Button(T("Vazgeç", "Cancel"), role: .cancel) {}
            Button(T("Onayla", "Confirm")) { if c == .born { model.babyBorn() } else { model.pregnancyEnded() }; model.show([]) }
        } message: { _ in Text(T("Hafta bilgisi kalkar, ölçümlerin durur.", "Week details go away. Your readings stay.")) }
    }
}

struct DueDateRow: View {
    @Environment(AppModel.self) private var model
    var body: some View {
        FormRow(title: T("Tahmini doğum tarihi", "Due date"), subtitle: T("İsteğe bağlı", "Optional")) {
            if model.state.dueDate == nil {
                DottedLink(title: T("Tarih seç", "Pick a date")) { model.update { $0.dueDate = Calendar.current.date(byAdding: .day, value: 140, to: .now) } }
            } else {
                DatePicker(T("Tahmini doğum tarihi", "Due date"), selection: Binding { model.state.dueDate ?? .now } set: { d in model.update { $0.dueDate = d } },
                           in: Date.now.addingTimeInterval(-30 * 86400)...Date.now.addingTimeInterval(281 * 86400), displayedComponents: .date).labelsHidden()
            }
        }
    }
}

struct DoctorFields: View {
    @Environment(AppModel.self) private var model
    var base = 1
    var body: some View {
        VStack(spacing: 14) {
            TextField(T("Örnek: “… görürsen tekrar ölç, aynıysa beni ara.”", "Example: “If you see …, check again. If it’s the same, call me.”"), text: model.binding(\.doctor.instruction), axis: .vertical)
                .lineLimit(4...8).foregroundStyle(Palette.ink).padding(16).surface().rise(base)
            FormRow(title: T("Kim", "Who")) { TextField(T("Doktorun adı", "Doctor’s name"), text: model.binding(\.doctor.name)).multilineTextAlignment(.trailing).foregroundStyle(Palette.ink) }.rise(base + 1)
            FormRow(title: T("Telefon", "Phone")) { TextField(T("Aranacak numara", "Number to call"), text: model.binding(\.doctor.phone)).keyboardType(.phonePad).multilineTextAlignment(.trailing).foregroundStyle(Palette.ink) }.rise(base + 2)
        }
    }
}

struct DoctorView: View {
    var body: some View {
        Page(title: T("Doktorumun talimatı", "My doctor’s instructions")) {
            VStack(spacing: 14) {
                ArtView(art: .report, size: 136).rise(0)
                DoctorFields()
                Footnote(text: T("Kendi cümlenle yaz. Hep aynı yerde ve aynı görünür.", "Write it in your own words. It always stays in the same place and looks the same.")).rise(4)
            }.padding(.horizontal, 16)
        }
    }
}

struct SlotFields: View {
    @Environment(AppModel.self) private var model
    var toggles = true
    var body: some View {
        VStack(spacing: 12) {
            ForEach(model.state.slots) { slot in
                HStack(spacing: 8) {
                    Glow(symbol: slot.part.symbol, glow: slot.part == .morning || slot.part == .noon ? Palette.cream : Palette.pink, size: 40)
                    Text(slot.part.title).font(.callout.weight(.medium)).foregroundStyle(Palette.ink)
                    Spacer(minLength: 0)
                    DatePicker(slot.part.title, selection: Binding { slot.date(on: .now) } set: { d in
                        let c = Calendar.current.dateComponents([.hour, .minute], from: d)
                        edit(slot.id) { $0.minutes = (c.hour ?? 0) * 60 + (c.minute ?? 0) }
                    }, displayedComponents: .hourAndMinute).labelsHidden()
                    if toggles { Toggle(slot.part.title, isOn: Binding { slot.reminds } set: { on in edit(slot.id) { $0.reminds = on } }).labelsHidden().tint(Palette.button) }
                    Button { withAnimation(.smooth) { model.update { $0.slots.removeAll { $0.id == slot.id } } } } label: {
                        Image(systemName: "xmark").font(.footnote.weight(.semibold)).foregroundStyle(Palette.soft).frame(width: 32, height: 44)
                    }.buttonStyle(Press()).accessibilityLabel(T("Saati kaldır", "Remove time"))
                }
                .padding(.leading, 12).padding(.trailing, 6).padding(.vertical, 9).surface(18)
            }
            if model.state.slots.count < 6 {
                DottedLink(title: T("Saat ekle", "Add a time")) { withAnimation(.smooth) { model.update { $0.slots.append(Slot(minutes: $0.slots.isEmpty ? 480 : 840)) } } }.padding(.top, 10)
            }
        }
    }
    private func edit(_ id: UUID, _ change: (inout Slot) -> Void) {
        model.update { s in if let i = s.slots.firstIndex(where: { $0.id == id }) { change(&s.slots[i]) } }
    }
}

struct RemindersView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL
    @State private var denied = false
    var body: some View {
        Page(title: T("Hatırlatmalar", "Reminders")) {
            VStack(spacing: 14) {
                if denied {
                    RowCard(symbol: "bell.slash.fill", title: T("Bildirimler kapalı", "Notifications are off"), subtitle: T("iPhone ayarlarından açabilirsin", "Turn them on in iPhone Settings")) {
                        if let u = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(u) }
                    }
                }
                ArtView(art: .bell, size: 136).frame(maxWidth: .infinity).rise(0)
                SectionTitle(title: T("Ölçüm saatleri", "Reading times")).rise(1)
                SlotFields().rise(2)
            }.padding(.horizontal, 16)
            WhiteZone {
                SectionTitle(title: T("Ölçüm girilene kadar", "Until you log it"))
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(T("Tekrar hatırlat", "Remind again")).font(.callout.weight(.medium)).foregroundStyle(Palette.ink)
                        Text(T("45 dk arayla, en fazla 3 bildirim", "Every 45 min, 3 at most")).font(.footnote).foregroundStyle(Palette.soft)
                    }
                    Spacer()
                    if model.state.fullAccess { Toggle(T("Tekrar hatırlat", "Remind again"), isOn: model.binding(\.remindsUntilDone)).labelsHidden().tint(Palette.button) }
                    else { DottedLink(title: T("Tam erişim", "Full Access")) { model.push(.paywall) } }
                }.padding(14).surface()
                Footnote(text: T("Ölçümünü girince ya da “Bugün geç” deyince durur.", "Stops when you log your reading or tap “Skip today”."))
            }.rise(5)
        }
        .task {
            await Reminders.requestPermission()
            denied = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus == .denied
            model.syncReminders(force: true)
        }
    }
}

struct PurchaseView: View {
    @Environment(AppModel.self) private var model
    @Environment(Store.self) private var store
    var body: some View {
        Page(title: T("Satın alma", "Purchase")) {
            VStack(spacing: 14) {
                RowCard(symbol: model.state.fullAccess ? "checkmark" : "lock.open.fill", title: T("Tam erişim", "Full Access"),
                        subtitle: model.state.fullAccess ? T("Açık. Teşekkürler.", "On. Thank you.") : T("Tek seferlik ödeme", "One-time payment")) { if !model.state.fullAccess { model.push(.paywall) } }.rise(1)
                RowCard(symbol: "arrow.clockwise", tint: Palette.mauve, glow: Palette.cream, title: T("Satın alımı geri yükle", "Restore purchase"), subtitle: T("Aynı Apple hesabıyla", "With the same Apple Account")) { Task { await store.restore() } }.rise(2)
                StoreMessage()
            }.padding(.horizontal, 16)
        }.onAppear { store.message = nil }
    }
}

struct StoreMessage: View {
    @Environment(Store.self) private var store
    var body: some View {
        if let m = store.message {
            Text(m == .pending ? T("Satın alma onay bekliyor.", "Your purchase is waiting for approval.")
                 : m == .failed ? T("Satın alma tamamlanamadı. Tekrar deneyebilirsin.", "The purchase didn’t go through. You can try again.")
                 : T("Bu Apple hesabında bir satın alma bulunamadı.", "No purchase was found for this Apple Account."))
                .font(.footnote).foregroundStyle(Palette.soft).multilineTextAlignment(.center)
        }
    }
}

struct PaywallView: View {
    @Environment(AppModel.self) private var model
    @Environment(Store.self) private var store
    var body: some View {
        Page(title: "Tanseli", leading: AnyView(CircleButton(symbol: "xmark", label: T("Kapat", "Close")) { model.pop() }), footer: AnyView(footer)) {
            VStack(spacing: 14) {
                LogoTile(size: 84).rise(1)
                Text(justSaved ? T("İlk ölçümün kaydedildi", "Your first reading is saved") : T("Tam erişim", "Full Access")).font(.title2.weight(.semibold)).foregroundStyle(Palette.ink).rise(1)
                Text(T("Ölçümlerini kaydetmeye devam etmek için Tanseli’nin kilidini aç.", "Unlock Tanseli to keep logging your readings.")).font(.subheadline).foregroundStyle(Palette.soft).multilineTextAlignment(.center).padding(.horizontal, 24).rise(2)
                VStack(spacing: 10) {
                    perk("infinity", Palette.pink, T("Sınırsız ölçüm kaydı", "Unlimited readings")).rise(3)
                    perk("bell.fill", Palette.cream, T("Ölçüm girilene kadar hatırlatma", "Reminders until you log your reading")).rise(4)
                    perk("timer", Palette.pink, T("Kilit ekranında tekrar ölçüm sayacı", "Repeat-reading timer on your Lock Screen")).rise(5)
                }.padding(.top, 8)
                Footnote(text: T("Geçmiş, PDF rapor, doktorunun talimatı ve sabit saatli hatırlatmalar her zaman ücretsiz. Ölçümlerin bu cihazda kalır.", "History, PDF reports, your doctor’s instructions and fixed-time reminders are always free. Your readings stay on this device.")).rise(6)
            }.padding(.horizontal, 16)
        }
        .onAppear { store.message = nil }
        .onChange(of: model.state.fullAccess) { _, on in if on { model.pop() } }
        .task { if store.product == nil { await store.load() } }
    }
    private var justSaved: Bool { model.state.firstReadingAt.map { Date.now.timeIntervalSince($0) < 3600 } ?? false }
    private func perk(_ symbol: String, _ glow: Color, _ title: String) -> some View {
        HStack(spacing: 12) { Glow(symbol: symbol, glow: glow, size: 42); Text(title).font(.callout.weight(.medium)).foregroundStyle(Palette.ink); Spacer(minLength: 0) }.padding(10).surface()
    }
    private var footer: some View {
        VStack(spacing: 6) {
            StoreMessage()
            if let p = store.product {
                Text(p.displayPrice).font(.title.weight(.semibold)).foregroundStyle(Palette.plum)
            } else if store.loading { ProgressView().frame(height: 34) } else {
                Text(T("Fiyat şu an alınamadı.", "The price isn’t available right now.")).font(.subheadline).foregroundStyle(Palette.soft)
            }
            Text(T("Tek seferlik ödeme. Abonelik yok.", "One-time payment. No subscription.")).font(.subheadline.weight(.semibold)).foregroundStyle(Palette.ink).padding(.bottom, 6)
            MainButton(title: store.product == nil ? T("Tekrar dene", "Try again") : T("Tam erişimi aç", "Unlock"), enabled: !store.busy && !store.loading) { Task { await store.buy() } }
            QuietButton(title: T("Satın alımı geri yükle", "Restore purchase")) { Task { await store.restore() } }
        }
    }
}

struct LogoTile: View {
    var size: CGFloat
    var body: some View {
        Image("Logo").resizable().scaledToFit().foregroundStyle(Palette.plum).padding(size * 0.2).frame(width: size, height: size)
            .background(RoundedRectangle(cornerRadius: size * 0.27, style: .continuous).fill(Palette.cream).shadow(color: Palette.shadow.opacity(0.1), radius: 12, y: 7))
            .accessibilityHidden(true)
    }
}
