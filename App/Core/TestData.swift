import SwiftUI

/// GEÇİCİ: Release'de de çalışır. Yayından önce bu dosyayı, SettingsView'daki `TestDataRow` satırını
/// ve `Reading.isTest` alanını kaldır.
enum TestData {
    static let days = 90

    /// Son 90 gün: sabah ve akşam ölçümleri, ara sıra atlanan öğün, öğle ölçümü, tekrar, etiket ve not.
    static func make(now: Date = .now) -> [Reading] {
        let cal = Calendar.current
        let notes = [T("Kahveden sonra", "After coffee"), T("Yürüyüşten döndüm", "Back from a walk"), T("Az uyudum", "Slept badly"), T("Sol koldan ölçtüm", "Measured on the left arm")]
        var result: [Reading] = []
        for offset in (0..<days).reversed() {
            let day = cal.date(byAdding: .day, value: -offset, to: now)!
            // Haftalara yayılan hafif dalga, grafik düz görünmesin.
            let wave = Int((sin(Double(offset) / 9) * 5).rounded())
            func add(_ hour: Int, _ minutes: ClosedRange<Int>, _ shift: Int) {
                guard let date = cal.date(bySettingHour: hour, minute: .random(in: minutes), second: 0, of: day), date <= now else { return }
                var r = Reading(date: date, systolic: 120 + wave + shift + .random(in: -6...7), diastolic: 77 + wave / 2 + shift / 2 + .random(in: -4...5), isTest: true)
                if Int.random(in: 0..<10) > 0 { r.pulse = .random(in: 66...88) }
                if Int.random(in: 0..<5) == 0 { r.tags = [NoteTag.allCases.randomElement()!] }
                if Int.random(in: 0..<9) == 0 { r.note = notes.randomElement()! }
                result.append(r)
                let again = date.addingTimeInterval(15 * 60)
                if Int.random(in: 0..<8) == 0, again <= now {
                    result.append(Reading(date: again, systolic: r.systolic - .random(in: 1...6), diastolic: r.diastolic - .random(in: 0...3),
                                          pulse: .random(in: 66...84), repeatOf: r.id, isTest: true))
                }
            }
            if Int.random(in: 0..<12) > 0 { add(8, 0...40, 0) }
            if Int.random(in: 0..<6) == 0 { add(13, 0...59, 2) }
            if Int.random(in: 0..<12) > 0 { add(20, 0...40, 3) }
        }
        return result
    }
}

extension AppModel {
    var hasTestData: Bool { state.readings.contains { $0.isTest == true } }

    func addTestData() {
        guard !hasTestData else { return }
        update { $0.readings += TestData.make() }
    }

    /// Yalnızca test ölçümlerini siler; kullanıcının girdikleri kalır.
    func removeTestData() {
        let ids = Set(state.readings.filter { $0.isTest == true }.map(\.id))
        if let timer = state.timer, ids.contains(timer.readingID) { cancelTimer() }
        update { $0.readings.removeAll { ids.contains($0.id) } }
    }
}

struct TestDataRow: View {
    @Environment(AppModel.self) private var model
    var body: some View {
        let count = model.state.readings.filter { $0.isTest == true }.count
        if count == 0 {
            RowCard(symbol: "testtube.2", tint: Palette.mauve, glow: Palette.cream, title: T("Test verisi ekle", "Add test data"),
                    subtitle: T("Son \(TestData.days) güne örnek ölçümler", "Sample readings, last \(TestData.days) days"), arrow: "plus") { model.addTestData() }
        } else {
            RowCard(symbol: "testtube.2", tint: Palette.mauve, glow: Palette.cream, title: T("Test verisini sil", "Remove test data"),
                    subtitle: T("\(count) örnek ölçüm, seninkiler kalır", "\(count) samples. Yours stay"), arrow: "trash") { model.removeTestData() }
        }
    }
}
