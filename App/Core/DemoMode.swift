import Foundation

/// Yalnızca Debug derlemesinde, ekran görüntüsü ve hareket denemesi için: -demo -screen <ad> -lang en -tour
enum DemoMode {
    #if DEBUG
    static let args = ProcessInfo.processInfo.arguments
    static let active = args.contains("-demo")
    static func value(_ k: String) -> String? { args.firstIndex(of: k).flatMap { args.indices.contains($0 + 1) ? args[$0 + 1] : nil } }

    @MainActor static func apply() {
        if args.contains("-reset") { AppModel.shared.update { $0 = AppState(); $0.language = .tr } }
        guard active else { return }
        let m = AppModel.shared, cal = Calendar.current
        var s = AppState()
        s.onboarded = value("-screen") != "onboarding"
        s.language = value("-lang") == "en" ? .en : .tr
        s.fullAccess = true
        s.name = "Elif Yılmaz"
        s.phase = .pregnant
        s.dueDate = cal.date(byAdding: .day, value: 84, to: .now)
        s.doctor = Doctor(instruction: T("140/90 görürsen 15 dk sonra tekrar ölç, aynıysa beni ara.", "If you see 140/90, check again in 15 minutes. If it is the same, call me.", s.language), name: "Dr. Aylin", phone: "0532 000 00 00")
        let v = [(121,78),(124,80),(119,77),(125,81),(122,79),(123,80),(123,79),(125,80),(119,77),(122,78),(121,78),(126,81)]
        for (i, p) in v.enumerated() {
            let day = cal.date(byAdding: .day, value: -6 + i / 2, to: .now)!
            let d = cal.date(bySettingHour: i % 2 == 0 ? 8 : 20, minute: (i * 7) % 20, second: 0, of: day)!
            s.readings.append(Reading(date: d, systolic: p.0, diastolic: p.1, pulse: 72 + i % 6, tags: i == 3 ? [.unrested] : i == 9 ? [.afterMedication] : []))
        }
        let y = cal.date(byAdding: .day, value: -1, to: .now)!
        s.readings.append(Reading(date: cal.date(bySettingHour: 20, minute: 33, second: 0, of: y)!, systolic: 122, diastolic: 79, pulse: 76))
        // Sabahı gelmiş gibi göstermek için planı günün saatine göre kur.
        let nowMin = cal.component(.hour, from: .now) * 60 + cal.component(.minute, from: .now)
        s.slots = [Slot(minutes: max(0, nowMin - 60)), Slot(minutes: min(1439, nowMin + 360))]
        s.readings.append(Reading(date: .now.addingTimeInterval(-3000), systolic: 124, diastolic: 80, pulse: 74, tags: [.stressed]))
        s.firstReadingAt = s.readings[0].date
        m.update { $0 = s }
        let last = s.readings.last!.id
        switch value("-screen") {
        case "history", "chart": m.tab = .history
        case "report": m.tab = .report
        case "settings": m.stack = [.settings]
        case "phase": m.stack = [.phase]
        case "doctor": m.stack = [.doctor]
        case "reminders": m.stack = [.reminders]
        case "profile": m.stack = [.profile]
        case "paywall": m.update { $0.fullAccess = false }; m.stack = [.paywall]
        case "add": m.draft.values = ["128", "82", ""]; m.draft.field = .diastolic; m.draft.tags = [.stressed]; m.stack = [.add]
        case "rest": m.stack = [.rest]
        case "saved": m.stack = [.saved(last)]
        case "edit": m.stack = [.edit(last)]
        case "timer": m.startTimer(minutes: 15, after: last)
        case "postpartum": m.babyBorn()
        default: break
        }
        if args.contains("-tour") {
            Task {
                func wait(_ s: Double) async { try? await Task.sleep(for: .seconds(s)) }
                await wait(4); m.select(.history); await wait(2.2); m.select(.report); await wait(2.2)
                m.select(.today); await wait(2.5); m.push(.settings); await wait(2.2); m.pop()
            }
        }
    }
    #else
    static let active = false
    static func value(_ k: String) -> String? { nil }
    @MainActor static func apply() {}
    #endif
}
