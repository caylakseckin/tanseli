import SwiftUI

struct OnboardingView: View {
    @Environment(AppModel.self) private var model
    @State private var step = DemoMode.value("-step").flatMap(Int.init) ?? 0

    var body: some View {
        ZStack {
            Page(title: "", leading: step == 0 ? AnyView(EmptyView()) : AnyView(CircleButton(symbol: "arrow.left", label: T("Geri", "Back")) { go(step - 1) }), footer: AnyView(footer)) {
                VStack(spacing: 14) {
                    if step > 0 { ArtView(art: [.monitor, .clock, .report, .plant, .bell][step], size: 148).rise(1) }
                    Text(title).font(.title2.weight(.semibold)).foregroundStyle(Palette.ink).multilineTextAlignment(.center).padding(.top, 6).rise(2).accessibilityAddTraits(.isHeader)
                    Text(subtitle).font(.callout).foregroundStyle(Palette.soft).multilineTextAlignment(.center).padding(.horizontal, 20).rise(3)
                    form.padding(.top, 16)
                }.padding(.horizontal, 16)
            }
            .id(step)
            .transition(.asymmetric(insertion: .identity, removal: .opacity.animation(AppModel.leave)))
            VStack {
                HStack(spacing: 6) { ForEach(0..<5) { i in Capsule().fill(i <= step ? Palette.button : Palette.card.opacity(0.9)).frame(width: i == step ? 26 : 9, height: 9) } }
                    .frame(height: 46).padding(.top, 6).animation(.smooth(duration: 0.5), value: step)
                    .accessibilityElement().accessibilityLabel(T("Adım \(step + 1) / 5", "Step \(step + 1) of 5"))
                Spacer()
            }
        }
    }

    private func go(_ s: Int) { withAnimation(AppModel.leave) { step = s } }

    private var title: String {
        [T("Sen ölç, gerisini Tanseli hatırlasın", "You measure, Tanseli remembers the rest"), T("Doktorun ne zaman ölçmeni istedi?", "When did your doctor ask you to measure?"),
         T("Yüksek çıkarsa ne yapmanı söyledi?", "What did they say to do if it’s high?"), T("Şu an hangi dönemdesin?", "Where are you right now?"), T("Hatırlatalım mı?", "Shall we remind you?")][step]
    }
    private var subtitle: String {
        [T("Tansiyon ölçümlerini hatırlatır, saklar ve doktorun için rapora çevirir.", "It reminds you to measure, keeps every reading and turns them into a report for your doctor."), T("Sonra değiştirebilirsin.", "You can change this later."),
         T("Kendi cümlenle yaz. Hep elinin altında dursun.", "Write it in your own words, so it’s always at hand."), T("Raporunda haftan da görünür.", "Your week will show on the report."),
         T("Ölçüm saatin gelince haber veririz. Sakin bir bildirim, o kadar.", "We’ll let you know when it’s time. One calm notification, that’s all.")][step]
    }

    @ViewBuilder private var form: some View {
        switch step {
        case 0:
            TicketCarousel().padding(.horizontal, -16).padding(.top, -14).rise(4)
        case 1: SlotFields(toggles: false).rise(4)
        case 2: DoctorFields(base: 4)
        case 3:
            VStack(spacing: 12) {
                option(.pregnant, T("Hamileyim", "I’m pregnant")).rise(4)
                option(.postpartum, T("Doğum yaptım", "I’ve given birth")).rise(5)
                option(.unspecified, T("Söylemek istemiyorum", "I’d rather not say")).rise(6)
                if model.state.phase == .pregnant { DueDateRow() }
            }
        default:
            VStack(spacing: 12) {
                SlotFields().rise(4)
                Footnote(text: T("Devam edince iPhone senden bildirim izni isteyecek.", "When you continue, iPhone will ask for permission.")).rise(5)
            }
        }
    }

    private func option(_ p: Phase, _ title: String) -> some View {
        let on = model.state.phase == p
        return Button { withAnimation(.smooth) { model.update { $0.phase = p; if p != .pregnant { $0.dueDate = nil } } } } label: {
            HStack {
                Text(title).font(.callout.weight(.medium)).foregroundStyle(on ? Palette.plum : Palette.ink)
                Spacer()
                Image(systemName: on ? "checkmark.circle.fill" : "circle").font(.title3).foregroundStyle(on ? Palette.plum : Palette.soft.opacity(0.5))
            }.padding(.horizontal, 16).frame(minHeight: 60).surface(18)
        }.buttonStyle(Press()).accessibilityAddTraits(on ? .isSelected : [])
    }

    private var footer: some View {
        VStack(spacing: 4) {
            MainButton(title: step == 0 ? T("Başlayalım", "Let’s start") : T("Devam et", "Continue")) {
                if step < 4 { go(step + 1) } else { finish(remind: true) }
            }
            if step > 0 {
                QuietButton(title: [T("", ""), T("Net bir şey söylemedi", "Nothing specific"), T("Atla", "Skip"), T("Atla", "Skip"), T("Şimdi değil", "Not now")][step]) {
                    if step == 1 { model.update { $0.slots = [] }; go(2) }
                    else if step == 4 { finish(remind: false) } else { go(step + 1) }
                }
            }
        }
    }

    private func finish(remind: Bool) {
        Task {
            if remind && !model.state.slots.isEmpty { await Reminders.requestPermission() }
            withAnimation(AppModel.leave) {
                model.update { s in
                    s.onboarded = true
                    if !remind { for i in s.slots.indices { s.slots[i].reminds = false } }
                }
            }
        }
    }
}
