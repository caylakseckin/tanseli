import Foundation

enum Language: String, Codable, CaseIterable, Identifiable {
    case tr, en
    var id: String { rawValue }
    var name: String { self == .tr ? "Türkçe" : "English" }
    static var device: Language { Locale.preferredLanguages.first?.hasPrefix("tr") == true ? .tr : .en }

    /// Seçilen dil, cihazın bölgesiyle birlikte (saat biçimi bölgeye uyar).
    var locale: Locale {
        Locale(identifier: "\(rawValue)_\(Locale.current.region?.identifier ?? (self == .tr ? "TR" : "US"))")
    }
}

enum L10n { static var current: Language = .device }

/// İki dil yan yana yazılır; rapor gibi yerlerde dil ayrıca verilebilir.
func T(_ tr: String, _ en: String, _ language: Language = L10n.current) -> String {
    language == .tr ? tr : en
}

extension Date {
    func time(_ l: Language = L10n.current) -> String {
        l == .tr ? formatted(Date.FormatStyle(locale: l.locale).hour(.twoDigits(amPM: .omitted)).minute(.twoDigits))
                 : formatted(Date.FormatStyle(date: .omitted, time: .shortened, locale: l.locale))
    }
    func dayMonth(_ l: Language = L10n.current) -> String {
        formatted(Date.FormatStyle(locale: l.locale).day().month(.abbreviated))
    }
    func longDay(_ l: Language = L10n.current) -> String {
        formatted(Date.FormatStyle(locale: l.locale).day().month(.wide).year())
    }
    func weekday(_ l: Language = L10n.current) -> String {
        formatted(Date.FormatStyle(locale: l.locale).day().month(.wide).weekday(.wide))
    }
}
