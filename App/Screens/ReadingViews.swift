import SwiftUI

struct AddReadingView: View {
    @Environment(AppModel.self) private var model
    @State private var checking = false
    @State private var writing = false

    private var ready: Bool { !model.draft.values[0].isEmpty && !model.draft.values[1].isEmpty }

    var body: some View {
        @Bindable var model = model
        Page(title: T("Yeni ölçüm", "New reading"),
             footer: AnyView(footer)) {
            VStack(spacing: 14) {
                HStack(spacing: 10) {
                    box(.systolic, T("Büyük", "Systolic")); box(.diastolic, T("Küçük", "Diastolic")); box(.pulse, T("Nabız", "Pulse"))
                }.rise(1)
                HStack {
                    DottedLink(title: T("Önce 5 dk dinlen", "Rest 5 min first")) { model.restEnd = .now.addingTimeInterval(300); model.push(.rest) }
                    Spacer()
                    DatePicker(T("Saat", "Time"), selection: Binding { model.draft.date ?? .now } set: { model.draft.date = $0 }, in: ...Date.now)
                        .labelsHidden().scaleEffect(0.88, anchor: .trailing)
                }.rise(2)
                LazyVGrid(columns: [GridItem(spacing: 6), GridItem()], spacing: 6) {
                    ForEach(NoteTag.allCases) { tag in chip(tag.title(), tag.symbol, model.draft.tags.contains(tag)) {
                        if let i = model.draft.tags.firstIndex(of: tag) { model.draft.tags.remove(at: i) } else { model.draft.tags.append(tag) }
                    } }
                    chip(model.draft.note.isEmpty ? T("Diğer…", "Other…") : model.draft.note, "pencil", !model.draft.note.isEmpty) { writing = true }
                }.rise(3)
                Footnote(text: T("Nabız ve notlar isteğe bağlı.", "Pulse and notes are optional.")).rise(4)
            }
            .padding(.horizontal, 16)
        }
        .alert(T("Aletindeki sayıyı bir daha kontrol eder misin?", "Could you check the number on your monitor again?"), isPresented: $checking) {
            Button(T("Düzelt", "Edit"), role: .cancel) {}
            Button(T("Doğru, kaydet", "It’s right, save")) { model.saveDraft() }
        }
        .alert(T("Not", "Note"), isPresented: $writing) {
            TextField(T("Kendi notun", "Your note"), text: $model.draft.note)
            Button(T("Tamam", "Done")) {}
        }
        .sensoryFeedback(.selection, trigger: model.draft.values)
    }

    private func box(_ f: Draft.Field, _ title: String) -> some View {
        let on = model.draft.field == f, v = model.draft.values[f.rawValue]
        return Button { model.draft.field = f } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.footnote).foregroundStyle(on ? Palette.plum : Palette.soft)
                Text(v.isEmpty ? "–" : v).font(.system(size: 34, weight: .semibold)).monospacedDigit()
                    .foregroundStyle(v.isEmpty ? Palette.soft.opacity(0.5) : Palette.ink)
            }
            .padding(14).frame(maxWidth: .infinity, alignment: .leading).surface()
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Palette.mauve.opacity(on ? 0.8 : 0), lineWidth: 1.5))
        }
        .buttonStyle(Press()).accessibilityAddTraits(on ? .isSelected : [])
    }

    private func chip(_ title: String, _ symbol: String, _ on: Bool, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 9) {
                Image(systemName: symbol).font(.system(size: 14, weight: .semibold)).frame(width: 20)
                Text(title).font(.subheadline.weight(.medium)).lineLimit(1).minimumScaleFactor(0.8)
            }
            .foregroundStyle(on ? Palette.plum : Palette.ink)
            .padding(.horizontal, 12).frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 15, style: .continuous).fill(on ? Palette.pink.opacity(0.7) : Palette.card))
        }
        .buttonStyle(Press()).accessibilityAddTraits(on ? .isSelected : [])
    }

    private var footer: some View {
        VStack(spacing: 10) {
            MainButton(title: T("Kaydet", "Save"), enabled: ready, action: save)
            LazyVGrid(columns: Array(repeating: GridItem(spacing: 8), count: 3), spacing: 8) {
                ForEach(1..<10) { n in key("\(n)") { type("\(n)") } }
                key(T("İleri", "Next")) { advance() }
                key("0") { type("0") }
                Button(action: erase) { Image(systemName: "delete.left").font(.title3).foregroundStyle(Palette.plum).frame(maxWidth: .infinity, minHeight: 52) }
                    .buttonStyle(Press()).accessibilityLabel(T("Sil", "Delete"))
            }
        }
    }

    private func key(_ s: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(s).font(s.count == 1 ? .title2.weight(.medium) : .subheadline.weight(.semibold))
                .foregroundStyle(s.count == 1 ? Palette.ink : Palette.plum)
                .frame(maxWidth: .infinity, minHeight: 52).surface(17)
        }.buttonStyle(Press())
    }

    private func type(_ n: String) {
        let i = model.draft.field.rawValue
        if model.draft.values[i].count >= 3 { model.draft.values[i] = "" }
        if model.draft.values[i].isEmpty && n == "0" { return }
        model.draft.values[i] += n
        if model.draft.values[i].count == 3 { advance() }
    }
    private func erase() {
        let i = model.draft.field.rawValue
        if model.draft.values[i].isEmpty { if i > 0 { model.draft.field = Draft.Field(rawValue: i - 1)! } } else { model.draft.values[i].removeLast() }
    }
    private func advance() { if let f = Draft.Field(rawValue: model.draft.field.rawValue + 1) { model.draft.field = f } }

    private func save() {
        if Typing.looksOff(model.draft.values[0], model.draft.values[1], model.draft.values[2]) { checking = true } else { model.saveDraft() }
    }
}

/// Yalnızca yazım kontrolü; aralıklar aletlerin gösterebildiği sayılardır, sağlık sınırı değildir.
enum Typing {
    static func looksOff(_ s: String, _ d: String, _ p: String) -> Bool {
        guard let s = Int(s), let d = Int(d) else { return true }
        if d >= s || !(40...300).contains(s) || !(20...250).contains(d) { return true }
        return Int(p).map { !(25...250).contains($0) } ?? false
    }
}

struct SavedView: View {
    @Environment(AppModel.self) private var model
    var id: UUID
    var body: some View {
        Page(title: T("Kaydedildi", "Saved"), leading: AnyView(EmptyView()),
             footer: AnyView(MainButton(title: T("Tamam", "Done")) { model.finishSaved() })) {
            if let r = model.reading(id) {
                VStack(spacing: 4) {
                    // Her değerde aynı çizim.
                    ArtView(art: .book, size: 112).padding(.top, -12)
                    Text(r.value).font(.system(size: 54, weight: .semibold)).monospacedDigit().foregroundStyle(Palette.ink)
                    Text(([DayPart(r.date).title, r.date.time()] + (r.pulse.map { [T("Nabız \($0)", "Pulse \($0)")] } ?? [])).joined(separator: " · "))
                        .font(.subheadline).foregroundStyle(Palette.soft)
                    if !r.notes().isEmpty { Text(r.notes()).font(.subheadline).foregroundStyle(Palette.soft) }
                }
                .padding(.vertical, 22).frame(maxWidth: .infinity).surface().padding(.horizontal, 16).rise(1)
            }
            VStack(spacing: 14) {
                SectionTitle(title: T("Tekrar ölçeceğim", "I’ll measure again"))
                HStack(spacing: 10) {
                    ForEach([1, 5, 15, 30], id: \.self) { m in
                        Button { model.startTimer(minutes: m, after: id) } label: {
                            VStack(spacing: 4) {
                                Text("\(m)").font(.title3.weight(.semibold)).foregroundStyle(Palette.ink)
                                Text(T("dk", "min")).font(.footnote).foregroundStyle(Palette.soft)
                            }.frame(maxWidth: .infinity, minHeight: 74).surface(18)
                        }.buttonStyle(Press())
                    }
                }
                Footnote(text: T("Seçince kilit ekranında geri sayım başlar.", "A countdown starts on your Lock Screen."))
            }
            .padding(.horizontal, 16).padding(.top, 28).rise(3)
            WhiteZone {
                SectionTitle(title: T("Doktorumun talimatı", "My doctor’s instructions"))
                DoctorTray()
            }.rise(5)
        }
    }
}

struct Countdown: View {
    var start: Date, end: Date, caption: String
    @State private var shown = false
    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { c in
            let left = max(0, end.timeIntervalSince(c.date).rounded(.up))
            let part = min(1, max(0, c.date.timeIntervalSince(start) / max(1, end.timeIntervalSince(start))))
            HalfDial(progress: shown ? part : 0) {
                VStack(spacing: 2) {
                    Text(String(format: "%d:%02d", Int(left) / 60, Int(left) % 60)).font(.system(size: 46, weight: .semibold)).monospacedDigit().contentTransition(.numericText(countsDown: true))
                    Text(caption).font(.subheadline.weight(.medium))
                }.foregroundStyle(Palette.ink)
            }
            .animation(.linear(duration: 1), value: left)
        }
        .padding(.horizontal, 30)
        .onAppear { withAnimation(.smooth(duration: 0.9).delay(1)) { shown = true } }
    }
}

struct TimerView: View {
    @Environment(AppModel.self) private var model
    var body: some View {
        Page(title: T("Tekrar ölçüm", "Repeat reading"),
             leading: AnyView(CircleButton(symbol: "arrow.left", label: T("Geri", "Back")) { model.show([]) }),
             footer: AnyView(VStack(spacing: 4) {
                 MainButton(title: T("Ölçüm ekle", "Add reading"), symbol: "plus") { model.startAdd() }
                 QuietButton(title: T("Sayacı iptal et", "Cancel timer")) { model.cancelTimer() }
             })) {
            if let t = model.state.timer {
                VStack(spacing: 0) {
                    Countdown(start: t.start, end: t.end, caption: T("Ölçüme kalan", "Until your reading")).rise(1)
                    HStack(spacing: 12) {
                        Glow(symbol: "clock.fill", size: 42)
                        Text(T("Ölçüm saati \(t.end.time())", "Reading at \(t.end.time())")).font(.callout.weight(.semibold)).foregroundStyle(Palette.ink)
                    }
                    .padding(.vertical, 14).frame(maxWidth: .infinity).surface().rise(2)
                    ArtView(art: .clock, size: 168).padding(.top, 34).rise(4)
                }.padding(.horizontal, 16).padding(.top, 24)
            }
        }
    }
}

struct RestView: View {
    @Environment(AppModel.self) private var model
    private let tips = [("chair.fill", "Sırtını yasla, ayakların yerde", "Back supported, feet on the floor"),
                        ("heart.fill", "Kolun masada, kalp hizasında", "Arm on the table, at heart level"),
                        ("bubble.left.fill", "Ölçerken konuşma", "No talking while you measure")]
    var body: some View {
        Page(title: T("Biraz dinlen", "Rest a little"),
             footer: AnyView(MainButton(title: T("Şimdi ölçeceğim", "I’ll measure now")) { model.pop() })) {
            let end = model.restEnd ?? .now.addingTimeInterval(300)
            VStack(spacing: 14) {
                Countdown(start: end.addingTimeInterval(-300), end: end, caption: T("İstediğin an bitir", "Stop any time")).rise(1)
                ArtView(art: .tea, size: 132).padding(.vertical, 2).rise(2)
                ForEach(Array(tips.enumerated()), id: \.offset) { i, tip in
                    HStack(spacing: 14) {
                        Glow(symbol: tip.0, tint: i == 1 ? Palette.plum : Palette.mauve, glow: i == 1 ? Palette.pink : Palette.cream)
                        Text(T(tip.1, tip.2)).font(.callout.weight(.medium)).foregroundStyle(Palette.ink)
                        Spacer(minLength: 0)
                    }.padding(12).surface().rise(3 + i)
                }
            }.padding(.horizontal, 16)
        }
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }
}

struct EditReadingView: View {
    @Environment(AppModel.self) private var model
    var id: UUID
    @State private var fields = ["", "", ""]
    @State private var date = Date.now
    @State private var tags: [NoteTag] = []
    @State private var note = ""
    @State private var deleting = false
    @State private var checking = false

    var body: some View {
        Page(title: T("Ölçümü düzenle", "Edit reading"),
             trailing: AnyView(CircleButton(symbol: "trash", label: T("Sil", "Delete")) { deleting = true }),
             footer: AnyView(MainButton(title: T("Kaydet", "Save"), enabled: Int(fields[0]) != nil && Int(fields[1]) != nil) {
                 if Typing.looksOff(fields[0], fields[1], fields[2]) { checking = true } else { save() }
             })) {
            VStack(spacing: 12) {
                ForEach(Array([T("Büyük", "Systolic"), T("Küçük", "Diastolic"), T("Nabız", "Pulse")].enumerated()), id: \.offset) { i, title in
                    FormRow(title: title) {
                        TextField("–", text: Binding { fields[i] } set: { fields[i] = String($0.filter(\.isASCII).filter(\.isNumber).prefix(3)) })
                            .keyboardType(.numberPad).multilineTextAlignment(.trailing).font(.title2.weight(.semibold)).foregroundStyle(Palette.ink)
                            .accessibilityLabel(title)
                    }.rise(1 + i)
                }
                FormRow(title: T("Zaman", "Time")) { DatePicker(T("Zaman", "Time"), selection: $date, in: ...Date.now).labelsHidden() }.rise(4)
                ForEach(NoteTag.allCases) { tag in
                    FormRow(title: tag.title()) {
                        Toggle(tag.title(), isOn: Binding { tags.contains(tag) } set: { on in if on { tags.append(tag) } else { tags.removeAll { $0 == tag } } }).labelsHidden().tint(Palette.button)
                    }.rise(5)
                }
                FormRow(title: T("Not", "Note")) { TextField(T("Kendi notun", "Your note"), text: $note).multilineTextAlignment(.trailing).foregroundStyle(Palette.ink) }.rise(6)
            }.padding(.horizontal, 16)
        }
        .onAppear {
            guard let r = model.reading(id) else { return }
            fields = ["\(r.systolic)", "\(r.diastolic)", r.pulse.map(String.init) ?? ""]; date = r.date; tags = r.tags; note = r.note
        }
        .alert(T("Bu ölçümü sil?", "Delete this reading?"), isPresented: $deleting) {
            Button(T("Düzelt", "Edit"), role: .cancel) {}
            Button(T("Sil", "Delete")) { model.pop(); model.delete(id) }
        } message: {
            Text(T("Yanlış yazdıysan düzeltebilirsin. Gerçek bir ölçümse kalsın, doktorun hepsini görmek ister.",
                   "If you mistyped it, you can fix it. If it was a real reading, keep it. Your doctor will want to see them all."))
        }
        .alert(T("Aletindeki sayıyı bir daha kontrol eder misin?", "Could you check the number on your monitor again?"), isPresented: $checking) {
            Button(T("Düzelt", "Edit"), role: .cancel) {}
            Button(T("Doğru, kaydet", "It’s right, save"), action: save)
        }
    }

    private func save() {
        guard var r = model.reading(id), let s = Int(fields[0]), let d = Int(fields[1]) else { return }
        r.systolic = s; r.diastolic = d; r.pulse = Int(fields[2]); r.date = date; r.tags = tags; r.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        model.replace(r); model.pop()
    }
}
