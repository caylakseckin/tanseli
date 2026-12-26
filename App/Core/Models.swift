import Foundation

enum NoteTag: String, Codable, CaseIterable, Identifiable {
    case unrested, stressed, afterMedication, headache
    var id: String { rawValue }
    func title(_ l: Language = L10n.current) -> String {
        switch self {
        case .unrested: T("Dinlenmeden", "Without resting", l)
        case .stressed: T("Stresliydim", "Felt stressed", l)
        case .afterMedication: T("İlaçtan sonra", "After medication", l)
        case .headache: T("Baş ağrısı", "Headache", l)
        }
    }
    var symbol: String {
        switch self {
        case .unrested: "figure.walk"
        case .stressed: "wind"
        case .afterMedication: "pills.fill"
        case .headache: "brain.head.profile"
        }
    }
}

struct Reading: Codable, Identifiable, Equatable {
    var id = UUID()
    var date: Date
    var systolic: Int
    var diastolic: Int
    var pulse: Int?
    var tags: [NoteTag] = []
    var note = ""
    /// Tekrar sayacıyla alındıysa bağlı olduğu ölçüm.
    var repeatOf: UUID?
    /// GEÇİCİ: TestData ile eklendi. Alan kaldırılsa da eski kayıtlar okunur.
    var isTest: Bool?

    var value: String { "\(systolic)/\(diastolic)" }
    func notes(_ l: Language = L10n.current) -> String {
        (tags.map { $0.title(l) } + (note.isEmpty ? [] : [note])).joined(separator: ", ")
    }
}

struct ReadingGroup: Identifiable {
    static let window: TimeInterval = 30 * 60
    var readings: [Reading]
    var id: UUID { readings[0].id }
    var first: Reading { readings[0] }

    /// İlk ölçümden sonraki 30 dakika içindekiler ve sayaçla alınan tekrarlar tek gruptur.
    static func make(_ readings: [Reading]) -> [ReadingGroup] {
        var groups: [ReadingGroup] = []
        for r in readings.sorted(by: { $0.date < $1.date }) {
            if let last = groups.indices.last {
                let linked = r.repeatOf.map { id in groups[last].readings.contains { $0.id == id } } ?? false
                if linked || r.date.timeIntervalSince(groups[last].first.date) <= window {
                    groups[last].readings.append(r)
                    continue
                }
            }
            groups.append(ReadingGroup(readings: [r]))
        }
        return groups
    }
}

enum DayPart {
    case morning, noon, evening, night
    init(hour: Int) {
        switch hour {
        case 4..<11: self = .morning
        case 11..<17: self = .noon
        case 17..<22: self = .evening
        default: self = .night
        }
    }
    init(_ date: Date) { self.init(hour: Calendar.current.component(.hour, from: date)) }
    var title: String {
        switch self {
        case .morning: T("Sabah", "Morning")
        case .noon: T("Öğle", "Afternoon")
        case .evening: T("Akşam", "Evening")
        case .night: T("Gece", "Night")
        }
    }
    var symbol: String {
        switch self {
        case .morning: "sunrise.fill"
        case .noon: "sun.max.fill"
        case .evening: "sunset.fill"
        case .night: "moon.fill"
        }
    }
    var greeting: String {
        switch self {
        case .morning: T("Günaydın", "Good morning")
        case .noon: T("İyi günler", "Good afternoon")
        case .evening: T("İyi akşamlar", "Good evening")
        case .night: T("İyi geceler", "Good night")
        }
    }
}

struct Slot: Codable, Identifiable, Equatable {
    var id = UUID()
    var minutes: Int
    var reminds = true
    var part: DayPart { DayPart(hour: minutes / 60) }
    func date(on day: Date) -> Date {
        Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: day) ?? day
    }
}

struct Doctor: Codable, Equatable {
    var instruction = ""
    var name = ""
    var phone = ""
    var callURL: URL? {
        let digits = phone.filter { $0.isNumber || $0 == "+" }
        return digits.isEmpty ? nil : URL(string: "tel:\(digits)")
    }
}

enum Phase: String, Codable { case pregnant, postpartum, unspecified }

struct RepeatTimer: Codable, Equatable {
    var readingID: UUID
    var start: Date
    var end: Date
}

struct Snooze: Codable, Equatable {
    var start: Date
    /// O öğün için şimdiye dek gönderilen bildirim sayısı.
    var sent: Int
}

struct AppState: Codable {
    var onboarded = false
    var language: Language = .device
    var name = ""
    var locks = false
    var fullAccess = false
    var readings: [Reading] = []
    /// İlk ölçüm silinse de ücretsiz hak yeniden başlamaz.
    var firstReadingAt: Date?
    var slots: [Slot] = [Slot(minutes: 8 * 60), Slot(minutes: 20 * 60)]
    var remindsUntilDone = true
    var doctor = Doctor()
    var phase: Phase = .unspecified
    var dueDate: Date?
    var asksNewPlan = false
    var timer: RepeatTimer?
    var skipped: Set<String> = []
    var snoozes: [String: Snooze] = [:]

    /// Tamamlanan gebelik haftası. Yalnızca hamileyken ve tarih girildiyse vardır.
    func week(on date: Date = .now) -> Int? {
        guard phase == .pregnant, let dueDate else { return nil }
        let cal = Calendar.current
        let left = cal.dateComponents([.day], from: cal.startOfDay(for: date), to: cal.startOfDay(for: dueDate)).day ?? 0
        let days = 280 - left
        return (0...310).contains(days) ? days / 7 : nil
    }
}
