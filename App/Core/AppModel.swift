import ActivityKit
import Observation
import SwiftUI
import UserNotifications

enum Tab: Int, CaseIterable, Identifiable {
    case today, history, report
    var id: Int { rawValue }
    var title: String {
        switch self {
        case .today: T("Bugün", "Today")
        case .history: T("Geçmiş", "History")
        case .report: T("Rapor", "Report")
        }
    }
    var symbol: String {
        switch self {
        case .today: "house.fill"
        case .history: "clock.fill"
        case .report: "doc.text.fill"
        }
    }
}

enum Route: Hashable {
    case add, rest, timer, saved(UUID), edit(UUID), paywall
    case settings, profile, phase, doctor, reminders, purchase
}

/// Yarım kalan ölçüm; dinlenme ekranına gidip dönünce kaybolmaz.
struct Draft {
    enum Field: Int, CaseIterable { case systolic, diastolic, pulse }
    var values = ["", "", ""]
    var field = Field.systolic
    var tags: [NoteTag] = []
    var note = ""
    /// Elle seçilmediyse kayıt anı kullanılır.
    var date: Date?
}

@MainActor @Observable
final class AppModel {
    static let shared = AppModel()

    private(set) var state = AppState()
    var tab = Tab.today
    var stack: [Route] = []
    var draft = Draft()
    var restEnd: Date?
    private(set) var saveFailed = false
    @ObservationIgnored private let fileURL: URL

    private init() {
        let dir = URL.applicationSupportDirectory
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        fileURL = dir.appending(path: "tanseli.json")
        if let data = try? Data(contentsOf: fileURL) {
            do { state = try JSONDecoder().decode(AppState.self, from: data) } catch {
                // Okunamayan kaydın üzerine asla yazma, yanına kopyala.
                try? FileManager.default.copyItem(at: fileURL, to: dir.appending(path: "tanseli-\(Int(Date.now.timeIntervalSince1970)).bak"))
            }
        }
        L10n.current = state.language
    }

    // MARK: Kayıt

    func update(_ change: (inout AppState) -> Void) {
        change(&state)
        L10n.current = state.language
        do {
            try JSONEncoder().encode(state).write(to: fileURL, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            saveFailed = false
        } catch { saveFailed = true }
        syncReminders()
    }

    func reading(_ id: UUID) -> Reading? { state.readings.first { $0.id == id } }

    func binding<V>(_ path: WritableKeyPath<AppState, V>) -> Binding<V> {
        Binding { self.state[keyPath: path] } set: { v in self.update { $0[keyPath: path] = v } }
    }

    // MARK: Gezinme

    static let leave = Animation.easeOut(duration: 0.22)
    func select(_ t: Tab) { withAnimation(.smooth(duration: 0.5)) { tab = t; stack = [] } }
    func push(_ r: Route) { withAnimation(Self.leave) { stack.append(r) } }
    func pop() { withAnimation(Self.leave) { _ = stack.popLast() } }
    func show(_ s: [Route]) { withAnimation(Self.leave) { stack = s } }

    // MARK: Ölçüm

    /// İlk ölçüm ve onun tekrarları ücretsizdir.
    var canAdd: Bool {
        guard !state.fullAccess, let first = state.firstReadingAt else { return true }
        return Date.now.timeIntervalSince(first) <= ReadingGroup.window || state.timer != nil
    }

    func startAdd() {
        guard state.onboarded else { return }
        if canAdd {
            draft = Draft()
            restEnd = nil
            show([.add])
        } else { show([.paywall]) }
    }

    func saveDraft() {
        guard let s = Int(draft.values[0]), let d = Int(draft.values[1]) else { return }
        let date = draft.date ?? .now
        // Sayaç çalışırken geçmiş bir saat girildiyse bu, sayacın tekrarı değildir.
        let timer = state.timer.flatMap { date >= $0.start ? $0 : nil }
        let r = Reading(date: date, systolic: s, diastolic: d, pulse: Int(draft.values[2]), tags: draft.tags,
                        note: draft.note.trimmingCharacters(in: .whitespacesAndNewlines), repeatOf: timer?.readingID)
        update {
            $0.readings.append(r)
            $0.firstReadingAt = $0.firstReadingAt ?? .now
            if timer != nil { $0.timer = nil }
        }
        if timer != nil { endActivities() }
        UNUserNotificationCenter.current().removeAllDeliveredNotifications()
        restEnd = nil
        show([.saved(r.id)])
    }

    func finishSaved() {
        show(!state.fullAccess && state.timer == nil ? [.paywall] : [])
    }

    func replace(_ r: Reading) { update { s in if let i = s.readings.firstIndex(where: { $0.id == r.id }) { s.readings[i] = r } } }
    func delete(_ id: UUID) { update { $0.readings.removeAll { $0.id == id } } }

    // MARK: Tekrar sayacı

    func startTimer(minutes: Int, after id: UUID) {
        let now = Date.now
        let end = now.addingTimeInterval(Double(minutes) * 60)
        update { $0.timer = RepeatTimer(readingID: id, start: now, end: end) }
        endActivities()
        if ActivityAuthorizationInfo().areActivitiesEnabled {
            let attributes = RepeatActivityAttributes(
                title: T("Tekrar ölçüm", "Repeat reading"), atLabel: T("Ölçüm \(end.time())", "Reading at \(end.time())"),
                button: T("Ölçüm ekle", "Add reading"), ready: T("Ölçüm zamanı", "Time to measure"))
            _ = try? Activity.request(attributes: attributes, content: .init(state: .init(start: now, end: end), staleDate: end))
        }
        Task { await Reminders.requestPermission(); syncReminders(force: true) }
        show([.timer])
    }

    func cancelTimer() {
        update { $0.timer = nil }
        endActivities()
        show([])
    }

    private func endActivities() {
        let running = Activity<RepeatActivityAttributes>.activities
        Task { for a in running { await a.end(nil, dismissalPolicy: .immediate) } }
    }

    // MARK: Hatırlatma

    @ObservationIgnored private var scheduled: (plan: [ReminderPlanner.Planned], timer: RepeatTimer?, language: Language)?

    /// Plan değişmediyse bildirimler yeniden kurulmaz; izin yeni verildiyse `force` gerekir.
    func syncReminders(force: Bool = false) {
        guard state.onboarded else { return }
        let plan = ReminderPlanner.plan(state)
        if !force, let s = scheduled, s.plan == plan, s.timer == state.timer, s.language == state.language { return }
        scheduled = (plan, state.timer, state.language)
        Reminders.schedule(plan, timer: state.timer)
    }

    func refresh() {
        let limit = Date.now.addingTimeInterval(-3 * 86400)
        let timerExpired = state.timer.map { $0.end < .now.addingTimeInterval(-3600) } ?? false
        update { s in
            let day = ReminderPlanner.key(Slot(minutes: 0), limit).suffix(10)
            s.skipped = s.skipped.filter { $0.suffix(10) >= day }
            s.snoozes = s.snoozes.filter { $0.value.start > limit }
            if timerExpired { s.timer = nil }
        }
        if timerExpired { endActivities() }
    }

    func snooze(_ key: String, sent: Int) { update { $0.snoozes[key] = Snooze(start: .now.addingTimeInterval(30 * 60), sent: sent) } }
    func skip(_ key: String) { update { $0.skipped.insert(key); $0.snoozes[key] = nil } }

    // MARK: Dönem

    func babyBorn() { update { $0.phase = .postpartum; $0.dueDate = nil; $0.asksNewPlan = true } }
    func pregnancyEnded() { update { $0.phase = .unspecified; $0.dueDate = nil; $0.asksNewPlan = false } }
}
