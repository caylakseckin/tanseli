import Charts
import PDFKit
import QuickLook
import SwiftUI

struct HistoryView: View {
    @Environment(AppModel.self) private var model
    @State private var chart = DemoMode.value("-screen") == "chart"
    @State private var days = 7

    var body: some View {
        Page(title: T("Geçmiş", "History"),
             trailing: AnyView(CircleButton(symbol: "plus", label: T("Ölçüm ekle", "Add reading")) { model.startAdd() }),
             pinned: AnyView(Segments(options: [(false, T("Liste", "List")), (true, T("Grafik", "Chart"))], selection: $chart)), tabbed: true) {
            if model.state.readings.isEmpty {
                VStack(spacing: 10) {
                    ArtView(art: .book, size: 170)
                    Text(T("Henüz ölçüm yok", "No readings yet")).font(.headline).foregroundStyle(Palette.ink)
                    Text(T("İlk ölçümünü ekleyince burada görünür.", "Your first reading will show up here.")).font(.subheadline).foregroundStyle(Palette.soft)
                }.padding(.top, 50).rise(2)
            } else if chart { graph } else { list }
        }
    }

    private var list: some View {
        let groups = ReadingGroup.make(model.state.readings).reversed()
        let byDay = Dictionary(grouping: groups) { Calendar.current.startOfDay(for: $0.first.date) }
        return LazyVStack(alignment: .leading, spacing: 26) {
            ForEach(Array(byDay.keys.sorted(by: >).enumerated()), id: \.element) { i, day in
                VStack(alignment: .leading, spacing: 14) {
                    SectionTitle(title: day.longDay())
                    ForEach(byDay[day] ?? []) { g in
                        ForEach(Array(g.readings.enumerated()), id: \.element.id) { n, r in row(r, repeatAfter: n == 0 ? nil : Int(r.date.timeIntervalSince(g.first.date) / 60)) }
                    }
                }.rise(2 + i * 2)
            }
        }.padding(.horizontal, 16)
    }

    private func row(_ r: Reading, repeatAfter: Int?) -> some View {
        let sub = [r.date.time()] + (repeatAfter.map { [T("\($0) dk sonra", "\($0) min later")] } ?? []) + (r.notes().isEmpty ? [] : [r.notes()])
        return Button { model.push(.edit(r.id)) } label: {
            HStack(spacing: 14) {
                Coin(symbol: repeatAfter == nil ? DayPart(r.date).symbol : "arrow.turn.down.right")
                VStack(alignment: .leading, spacing: 4) {
                    Text(repeatAfter == nil ? DayPart(r.date).title : T("Tekrar", "Repeat")).font(.callout.weight(.semibold)).foregroundStyle(Palette.ink)
                    Text(sub.joined(separator: " · ")).font(.subheadline).foregroundStyle(Palette.soft).lineLimit(1)
                }
                Spacer(minLength: 4)
                Text(r.value).font(.title3.weight(.semibold)).monospacedDigit().foregroundStyle(Palette.ink)
            }
            .padding(.leading, repeatAfter == nil ? 8 : 30).padding(.trailing, 8).padding(.vertical, 4)
        }.buttonStyle(Press()).accessibilityElement(children: .combine)
    }

    private var graph: some View {
        let cal = Calendar.current
        let start = cal.date(byAdding: .day, value: 1 - days, to: cal.startOfDay(for: .now))!
        let end = cal.date(byAdding: .day, value: 1, to: cal.startOfDay(for: .now))!
        let rs = model.state.readings.filter { $0.date >= start && $0.date < end }
        let low = min(40, (rs.map(\.diastolic).min() ?? 40) - 5), high = max(160, (rs.map(\.systolic).max() ?? 160) + 8)
        return VStack(spacing: 18) {
            Chart(rs) { r in
                let x = PlottableValue.value("t", r.date)
                RuleMark(x: x, yStart: .value("a", r.diastolic), yEnd: .value("b", r.systolic)).lineStyle(.init(lineWidth: 2)).foregroundStyle(Palette.mauve.opacity(0.7))
                PointMark(x: x, y: .value("b", r.systolic)).symbolSize(days == 7 ? 60 : 30).foregroundStyle(Palette.plum)
                PointMark(x: x, y: .value("a", r.diastolic)).symbol { Circle().fill(Palette.card).stroke(Palette.plum, lineWidth: 2).frame(width: days == 7 ? 8 : 5.5) }
            }
            .chartXScale(domain: start...end)
            .chartYScale(domain: low...high)
            // 90, 120 ya da 140'a çizgi konmaz; sınır gibi okunur.
            .chartYAxis { AxisMarks(position: .leading, values: [50, 75, 100, 125, 150]) { _ in
                AxisGridLine().foregroundStyle(Palette.soft.opacity(0.18)); AxisValueLabel().foregroundStyle(Palette.soft)
            } }
            .chartXAxis { AxisMarks(values: .stride(by: .day, count: days == 7 ? 1 : days == 14 ? 2 : 5)) { _ in
                AxisValueLabel(format: .dateTime.day(), centered: days == 7).foregroundStyle(Palette.soft)
            } }
            .frame(height: 270).padding(16).surface().rise(2)
            HStack(spacing: 18) {
                HStack(spacing: 6) { Circle().fill(Palette.plum).frame(width: 9); Text(T("Büyük", "Systolic")) }
                HStack(spacing: 6) { Circle().stroke(Palette.plum, lineWidth: 2).frame(width: 8); Text(T("Küçük", "Diastolic")) }
                Text("mmHg")
            }.font(.footnote).foregroundStyle(Palette.soft).rise(3)
            Segments(options: [7, 14, 30].map { ($0, T("\($0) gün", "\($0) days")) }, selection: $days).rise(3)
            Footnote(text: T("Grafik sadece girdiğin değerleri gösterir. Ne anlama geldiğini doktorunla konuş.", "The chart only shows what you entered. Talk to your doctor about what it means.")).rise(4)
        }.padding(.horizontal, 16)
    }
}

struct ReportView: View {
    @Environment(AppModel.self) private var model
    @State private var days = 7
    @State private var from = Calendar.current.date(byAdding: .day, value: -6, to: .now)!
    @State private var to = Date.now
    @State private var language = L10n.current
    @Environment(\.scenePhase) private var scene
    @State private var file: URL?
    @State private var preview: URL?
    @State private var image: UIImage?
    @State private var count = 0
    @State private var span = ""

    var body: some View {
        Page(title: T("Rapor", "Report"), tabbed: true) {
            VStack(spacing: 14) {
                ArtCard(art: .report, tag: T("PDF rapor", "PDF report"), title: T("\(count) ölçüm", count == 1 ? "1 reading" : "\(count) readings"), detail: span, tint: Palette.artCream).rise(1)
                HStack(spacing: 10) {
                    square(7, "7.square.fill", Palette.pink); square(14, "14.square.fill", Palette.cream); square(30, "30.square.fill", Palette.pink)
                }.rise(2)
                Segments(options: [(false, T("Son günler", "Recent days")), (true, T("Tarih seç", "Pick dates"))],
                         selection: Binding { days == 0 } set: { days = $0 ? 0 : 7 }).rise(2)
                if days == 0 {
                    FormRow(title: T("Başlangıç", "From")) { DatePicker(T("Başlangıç", "From"), selection: $from, in: ...to, displayedComponents: .date).labelsHidden() }
                    FormRow(title: T("Bitiş", "To")) { DatePicker(T("Bitiş", "To"), selection: $to, in: from...Date.now, displayedComponents: .date).labelsHidden() }
                }
                FormRow(title: T("Rapor dili", "Report language")) {
                    Picker(T("Rapor dili", "Report language"), selection: $language) { ForEach(Language.allCases) { Text($0.name).tag($0) } }.tint(Palette.plum)
                }.rise(3)
                if let file {
                    ShareLink(item: file) {
                        Label(T("Raporu paylaş", "Share report"), systemImage: "square.and.arrow.up").font(.callout.weight(.semibold)).foregroundStyle(Palette.onButton)
                            .frame(maxWidth: .infinity, minHeight: 56)
                            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Palette.button).shadow(color: Palette.shadow.opacity(0.22), radius: 12, y: 7))
                    }.buttonStyle(Press()).rise(4)
                }
            }.padding(.horizontal, 16)
            WhiteZone {
                SectionTitle(title: T("PDF önizleme", "PDF preview"))
                if let image {
                    Button { preview = file } label: {
                        Image(uiImage: image).resizable().scaledToFit().clipShape(.rect(cornerRadius: 14, style: .continuous))
                            .padding(8).background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Palette.inset))
                    }
                    .buttonStyle(Press())
                    .accessibilityLabel(T("Raporu aç", "Open report"))
                }
            }.rise(6)
        }
        .task(id: "\(days)|\(from)|\(to)|\(language)|\(model.state.readings.count)") { build() }
        .quickLookPreview($preview)
        // Kilit ekranı önizlemenin altında kalır; kilit açıksa önizlemeyi kapat.
        .onChange(of: scene) { _, new in if new != .active && model.state.locks { preview = nil } }
    }

    private func square(_ n: Int, _ symbol: String, _ glow: Color) -> some View {
        let on = days == n
        return Button { withAnimation(.smooth(duration: 0.3)) { days = n } } label: {
            VStack(spacing: 10) {
                Glow(symbol: symbol, tint: on ? Palette.plum : Palette.mauve, glow: glow)
                Text(T("Son\n\(n) gün", "Last\n\(n) days")).font(.subheadline.weight(.semibold)).multilineTextAlignment(.center).foregroundStyle(on ? Palette.plum : Palette.ink)
            }
            .padding(.vertical, 16).frame(maxWidth: .infinity).surface()
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Palette.mauve.opacity(on ? 0.6 : 0), lineWidth: 1.5))
        }.buttonStyle(Press()).accessibilityAddTraits(on ? .isSelected : [])
    }

    private func build() {
        let cal = Calendar.current
        let first = cal.startOfDay(for: days == 0 ? from : cal.date(byAdding: .day, value: 1 - days, to: .now)!)
        let last = days == 0 ? to : Date.now
        let end = cal.date(byAdding: .day, value: 1, to: cal.startOfDay(for: last))!
        let s = model.state
        let rs = s.readings.filter { $0.date >= first && $0.date < end }
        count = rs.count
        span = "\(first.dayMonth()) – \(last.dayMonth())"
        var weeks: ClosedRange<Int>?
        if let a = s.week(on: first), let b = s.week(on: last), a <= b { weeks = a...b }
        let pdf = ReportPDF(name: s.name, language: language, groups: ReadingGroup.make(rs), from: first, to: last, weeks: weeks)
        file = pdf.write()
        image = file.flatMap { PDFDocument(url: $0)?.page(at: 0)?.thumbnail(of: CGSize(width: 1190, height: 1684), for: .mediaBox) }
    }
}
