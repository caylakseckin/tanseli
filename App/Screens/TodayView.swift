import SwiftUI

struct TodayView: View {
    @Environment(AppModel.self) private var model
    @State private var dial = 0.0

    var body: some View {
        // Gün değişimi ve sayaç için dakikada bir tazelenir.
        TimelineView(.everyMinute) { context in page(context.date) }
    }

    private func page(_ now: Date) -> some View {
        let s = model.state
        let done = ReminderPlanner.fulfilled(s.readings.filter { now.timeIntervalSince($0.date) < 2 * 86400 }, slots: s.slots)
        let slots = s.slots.sorted { $0.minutes < $1.minutes }
        let count = slots.filter { done[ReminderPlanner.key($0, now)] != nil }.count
        let todays = s.readings.filter { Calendar.current.isDate($0.date, inSameDayAs: now) }
        let progress = slots.isEmpty ? 0 : Double(count) / Double(slots.count)
        let next = slots.first { done[ReminderPlanner.key($0, now)] == nil }

        return Page(title: DayPart(now).greeting,
             leading: AnyView(CircleButton(symbol: "slider.horizontal.3", label: T("Ayarlar", "Settings")) { model.push(.settings) }),
             trailing: AnyView(CircleButton(symbol: "stethoscope", label: T("Doktorumun talimatı", "My doctor’s instructions")) { model.push(.doctor) }),
             tabbed: true) {
            VStack(spacing: 0) {
                HalfDial(progress: dial) {
                    VStack(spacing: 2) {
                        // Sayı bugün girilen her ölçümü sayar; yay ve alt satır planı gösterir.
                        Text("\(todays.count)")
                            .font(.system(size: 42, weight: .semibold)).monospacedDigit()
                        Text(T("Bugünkü ölçüm", todays.count == 1 ? "Reading today" : "Readings today")).font(.subheadline.weight(.medium))
                        if !slots.isEmpty {
                            Text(T("Plan \(count)/\(slots.count)", "Plan \(count)/\(slots.count)")).font(.footnote).foregroundStyle(Palette.soft).monospacedDigit()
                        }
                    }
                    .foregroundStyle(Palette.ink).accessibilityElement(children: .combine)
                }
                .padding(.horizontal, 30).rise(1)
                HStack(spacing: 0) {
                    stat("heart.fill", Palette.plum, Palette.pink, s.readings.max { $0.date < $1.date }?.value ?? "–", T("Son ölçüm", "Last reading"))
                    if let week = s.week(on: now) {
                        stat("calendar", Palette.mauve, Palette.cream, "\(week)", T("Hafta", "Week"))
                    } else {
                        stat("clock.fill", Palette.mauve, Palette.cream, next.map { $0.date(on: now).time() } ?? "–", T("Sıradaki", "Up next"))
                    }
                }
                .padding(.vertical, 14).surface().rise(2)
            }
            .padding(.horizontal, 16)
            .onAppear { withAnimation(.timingCurve(0.3, 0, 0.2, 1, duration: 0.9).delay(1)) { dial = progress } }
            .onChange(of: progress) { _, p in withAnimation(.smooth(duration: 0.8)) { dial = p } }

            VStack(spacing: 14) {
                ArtCard(art: .monitor, tag: next == nil ? T("Bugün", "Today") : T("Sıradaki", "Up next"),
                        title: next.map { T("\($0.part.title) ölçümü", "\($0.part.title) reading") } ?? (slots.isEmpty ? T("Yeni ölçüm", "New reading") : T("Bugünün planı tamam", "Today’s plan is done")),
                        detail: next.map { $0.date(on: now).time() }) {
                    MainButton(title: T("Ölçüm ekle", "Add reading"), symbol: "plus") { model.startAdd() }
                }.rise(3)
                if s.asksNewPlan { newPlan.rise(4) }
                if let timer = s.timer {
                    RowCard(symbol: "timer", title: T("Tekrar ölçüm", "Repeat reading"),
                            subtitle: T("Ölçüm saati \(timer.end.time())", "Reading at \(timer.end.time())")) { model.push(.timer) }.rise(4)
                }
                ForEach(Array(slots.enumerated()), id: \.element.id) { i, slot in
                    row(slot, done[ReminderPlanner.key(slot, now)], now).rise(4 + i)
                }
                if slots.isEmpty {
                    RowCard(symbol: "clock.fill", glow: Palette.cream, title: T("Ölçüm saati ekle", "Add a reading time"),
                            subtitle: T("İstersen hatırlatalım", "We can remind you")) { model.push(.reminders) }.rise(4)
                }
            }
            .padding(.horizontal, 16).padding(.top, 22)

            WhiteZone {
                SectionTitle(title: T("Doktorumun talimatı", "My doctor’s instructions"), link: T("Düzenle", "Edit")) { model.push(.doctor) }
                DoctorTray()
            }
            .rise(7)
        }
    }

    private func stat(_ symbol: String, _ tint: Color, _ glow: Color, _ value: String, _ label: String) -> some View {
        HStack(spacing: 10) {
            Glow(symbol: symbol, tint: tint, glow: glow, size: 42)
            VStack(alignment: .leading, spacing: 2) {
                Text(value).font(.callout.weight(.semibold)).foregroundStyle(Palette.ink).monospacedDigit()
                Text(label).font(.footnote).foregroundStyle(Palette.soft)
            }
        }
        .frame(maxWidth: .infinity).accessibilityElement(children: .combine)
    }

    private func row(_ slot: Slot, _ readings: [Reading]?, _ now: Date) -> some View {
        let warm = slot.part == .morning || slot.part == .noon
        var subtitle = slot.date(on: now).time()
        if let readings, let first = readings.first {
            subtitle = "\(first.value) · \(first.date.time())"
            if readings.count > 1 { subtitle += T(" · +\(readings.count - 1) tekrar", " · +\(readings.count - 1) more") }
        }
        return RowCard(symbol: slot.part.symbol, tint: warm ? Palette.mauve : Palette.plum, glow: warm ? Palette.cream : Palette.pink,
                       title: T("\(slot.part.title) ölçümü", "\(slot.part.title) reading"), subtitle: subtitle,
                       arrow: readings == nil ? "plus" : "arrow.right") {
            if readings == nil { model.startAdd() } else { model.select(.history) }
        }
    }

    private var newPlan: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(T("Doktorun yeni bir plan verdi mi?", "Did your doctor give you a new plan?")).font(.headline).foregroundStyle(Palette.ink)
            Text(T("Ölçüm saatlerin ve talimatın değişmiş olabilir.", "Your reading times and instructions may have changed.")).font(.subheadline).foregroundStyle(Palette.soft)
            HStack {
                DottedLink(title: T("Güncelle", "Update")) { model.update { $0.asksNewPlan = false }; model.show([.doctor, .reminders]) }
                Spacer()
                DottedLink(title: T("Aynı kalsın", "Keep as is")) { withAnimation(.smooth) { model.update { $0.asksNewPlan = false } } }
            }
        }
        .padding(18).frame(maxWidth: .infinity, alignment: .leading).surface()
    }
}
