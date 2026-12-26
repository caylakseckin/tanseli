import UIKit

struct ReportPDF {
    var name: String
    var language: Language
    var groups: [ReadingGroup]
    var from: Date
    var to: Date
    var weeks: ClosedRange<Int>?

    private let page = CGRect(x: 0, y: 0, width: 595, height: 842)
    private let margin: CGFloat = 40
    private let accent = UIColor(red: 0x6C/255, green: 0x26/255, blue: 0x45/255, alpha: 1)
    private let ink = UIColor(red: 0x24/255, green: 0x1C/255, blue: 0x21/255, alpha: 1)
    private let soft = UIColor(red: 0x6E/255, green: 0x61/255, blue: 0x6A/255, alpha: 1)
    private let line = UIColor(white: 0.86, alpha: 1)
    private let widths: [CGFloat] = [72, 62, 56, 56, 52, 217]

    private func t(_ tr: String, _ en: String) -> String { T(tr, en, language) }

    private func draw(_ s: String, in r: CGRect, size: CGFloat, weight: UIFont.Weight = .regular, color: UIColor, align: NSTextAlignment = .left) {
        let p = NSMutableParagraphStyle(); p.alignment = align
        (s as NSString).draw(with: r, options: [.usesLineFragmentOrigin, .usesFontLeading], attributes: [
            .font: UIFont.systemFont(ofSize: size, weight: weight), .foregroundColor: color, .paragraphStyle: p], context: nil)
    }

    private func noteHeight(_ s: String) -> CGFloat {
        ceil((s as NSString).boundingRect(with: CGSize(width: widths[5] - 12, height: 2000), options: [.usesLineFragmentOrigin, .usesFontLeading],
            attributes: [.font: UIFont.systemFont(ofSize: 10)], context: nil).height)
    }

    func render() -> Data {
        UIGraphicsPDFRenderer(bounds: page).pdfData { ctx in
            var y: CGFloat = 0
            let width = page.width - margin * 2
            func tableHead() {
                accent.setFill(); UIBezierPath(roundedRect: CGRect(x: margin, y: y, width: width, height: 24), cornerRadius: 5).fill()
                var x = margin
                for (i, h) in [t("Tarih", "Date"), t("Saat", "Time"), t("Büyük", "Sys"), t("Küçük", "Dia"), t("Nabız", "Pulse"), t("Not", "Note")].enumerated() {
                    draw(h, in: CGRect(x: x + 6, y: y + 6, width: widths[i] - 8, height: 14), size: 10, weight: .semibold, color: .white)
                    x += widths[i]
                }
                y += 24
            }
            func newPage(first: Bool) {
                ctx.beginPage()
                y = margin
                if first {
                    let count = groups.reduce(0) { $0 + $1.readings.count }
                    draw(t("Tansiyon raporu", "Blood pressure report"), in: CGRect(x: margin, y: y, width: 330, height: 28), size: 20, weight: .bold, color: accent)
                    draw(name, in: CGRect(x: 320, y: y + 4, width: page.width - margin - 320, height: 16), size: 12, weight: .semibold, color: ink, align: .right)
                    y += 28
                    var parts = ["\(from.dayMonth(language)) – \(to.longDay(language))"]
                    if let w = weeks {
                        let span = w.lowerBound == w.upperBound ? "\(w.lowerBound)" : "\(w.lowerBound)–\(w.upperBound)"
                        parts.append(t("\(span). hafta", "Week \(span)"))
                    }
                    parts.append("mmHg")
                    draw(parts.joined(separator: " · "), in: CGRect(x: margin, y: y, width: 380, height: 16), size: 10.5, color: soft)
                    draw(t("\(count) ölçüm", count == 1 ? "1 reading" : "\(count) readings"), in: CGRect(x: 420, y: y, width: page.width - margin - 420, height: 16), size: 10.5, color: soft, align: .right)
                    y += 30
                }
                tableHead()
            }
            newPage(first: true)
            var lastDay: Date?
            for group in groups {
                for (i, r) in group.readings.enumerated() {
                    var note = r.notes(language)
                    if i > 0 { note = t("Tekrar", "Repeat") + (note.isEmpty ? "" : " · " + note) }
                    let h = max(24, noteHeight(note) + 12)
                    if y + h > page.height - margin - 40 { newPage(first: false); lastDay = nil }
                    let day = Calendar.current.startOfDay(for: r.date)
                    let newDay = day != lastDay
                    (newDay ? accent.withAlphaComponent(0.35) : line).setFill()
                    // Tekrarlar aynı grubun altında: çizgi tarih sütununu ve girintiyi atlar.
                    let inset: CGFloat = newDay ? 0 : widths[0] + (i > 0 ? 6 : 0)
                    UIRectFill(CGRect(x: margin + inset, y: y, width: width - inset, height: 0.6))
                    let cells = [newDay ? r.date.dayMonth(language) : "", (i > 0 ? "↳ " : "") + r.date.time(language), "\(r.systolic)", "\(r.diastolic)", r.pulse.map(String.init) ?? "", note]
                    var x = margin
                    for (c, s) in cells.enumerated() {
                        draw(s, in: CGRect(x: x + 6, y: y + 6, width: widths[c] - 8, height: h), size: 10, weight: c == 2 || c == 3 ? .semibold : .regular, color: c == 5 ? soft : ink)
                        x += widths[c]
                    }
                    y += h
                    lastDay = day
                }
            }
            if groups.isEmpty {
                draw(t("Bu aralıkta ölçüm yok.", "No readings in this period."), in: CGRect(x: margin, y: y + 16, width: width, height: 20), size: 11, color: soft)
                y += 40
            }
            draw(t("Ölçümler kullanıcı tarafından girilmiştir. Tanseli tıbbi tavsiye vermez, teşhis koymaz. Her zaman doktorunun talimatlarına uy.",
                   "Readings were entered by the user. Tanseli does not give medical advice or diagnose. Always follow your doctor’s instructions."),
                 in: CGRect(x: margin, y: y + 14, width: width, height: 40), size: 9, color: soft)
        }
    }

    func write() -> URL? {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; f.locale = Locale(identifier: "en_US_POSIX")
        let url = URL.temporaryDirectory.appending(path: "Tanseli-\(t("Rapor", "Report"))-\(f.string(from: to)).pdf")
        do { try render().write(to: url, options: [.atomic, .completeFileProtection]); return url } catch { return nil }
    }
}
