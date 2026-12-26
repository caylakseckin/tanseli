import Foundation

/// Hangi hatırlatmanın ne zaman çıkacağını hesaplar. Sistemle konuşmaz, bu yüzden test edilebilir.
struct ReminderPlanner {
    struct Planned: Equatable {
        var key: String
        var date: Date
        var part: DayPart
        /// Bu bildirimle birlikte o öğün için gönderilmiş toplam.
        var sent: Int
        var id: String { "reminder.\(key).\(sent)" }
    }
    struct Occurrence { var key: String; var slot: Slot; var date: Date }

    static let gap: TimeInterval = 45 * 60
    static let maxPerSlot = 3
    /// iOS en fazla 64 bekleyen bildirim tutar; tekrar sayacına pay bırakılır.
    static let budget = 60
    static let followUpDays = 5

    static func key(_ slot: Slot, _ day: Date) -> String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: day)
        return String(format: "%@.%04d-%02d-%02d", slot.id.uuidString, c.year!, c.month!, c.day!)
    }

    static func occurrences(_ slots: [Slot], around day: Date, offsets: ClosedRange<Int>) -> [Occurrence] {
        offsets.flatMap { offset -> [Occurrence] in
            let d = Calendar.current.date(byAdding: .day, value: offset, to: day)!
            return slots.map { Occurrence(key: key($0, d), slot: $0, date: $0.date(on: d)) }
        }
    }

    /// Ölçüm, saatinden en çok 3 saat önce ya da 5 saat sonraysa en yakın plan satırını doldurur.
    static func fulfilled(_ readings: [Reading], slots: [Slot]) -> [String: [Reading]] {
        var result: [String: [Reading]] = [:]
        for r in readings.sorted(by: { $0.date < $1.date }) {
            let match = occurrences(slots, around: r.date, offsets: -1...1)
                .filter { (-3 * 3600...5 * 3600).contains(r.date.timeIntervalSince($0.date)) }
                .min { abs($0.date.timeIntervalSince(r.date)) < abs($1.date.timeIntervalSince(r.date)) }
            if let match { result[match.key, default: []].append(r) }
        }
        return result
    }

    static func plan(_ state: AppState, now: Date = .now) -> [Planned] {
        let slots = state.slots.filter(\.reminds)
        let recent = state.readings.filter { now.timeIntervalSince($0.date) < 3 * 86400 }
        let done = fulfilled(recent, slots: state.slots)
        let followUps = state.fullAccess && state.remindsUntilDone
        var result: [Planned] = []
        for offset in -1...budget {
            for o in occurrences(slots, around: now, offsets: offset...offset) {
                if done[o.key] != nil || state.skipped.contains(o.key) { continue }
                let snooze = state.snoozes[o.key]
                let start = snooze?.start ?? o.date
                let sent = snooze?.sent ?? 0
                let count = followUps && offset < followUpDays ? max(1, maxPerSlot - sent) : 1
                for i in 0..<count {
                    let date = start.addingTimeInterval(Double(i) * gap)
                    if date > now { result.append(Planned(key: o.key, date: date, part: o.slot.part, sent: sent + i + 1)) }
                }
            }
        }
        return Array(result.sorted { $0.date < $1.date }.prefix(budget))
    }
}
