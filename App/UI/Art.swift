import SwiftUI

/// Kodla çizilen canlı nesneler. Hiçbiri ölçüm değerine göre değişmez.
enum Art: CaseIterable { case monitor, report, bell, clock, tea, book, plant }

struct ArtView: View {
    var art: Art
    var size: CGFloat = 120
    /// Küçük satır ikonlarında hareketsiz.
    var still = false
    @Environment(\.accessibilityReduceMotion) private var reduce
    @Environment(\.scenePhase) private var scene
    @State private var start = Date.now
    @State private var popped = false

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 60, paused: still || reduce || scene == .background)) { c in
            let t = still || reduce ? 2.1 : c.date.timeIntervalSince(start)
            Canvas { ctx, s in
                ctx.scaleBy(x: s.width / 200, y: s.height / 200)
                Pen(c: ctx).draw(art, t, sways: !(still || reduce))
            }
        }
        .frame(width: size, height: size)
        .scaleEffect(popped || still || reduce ? 1 : 0.55, anchor: .bottom)
        .rotationEffect(.degrees(popped || still || reduce ? 0 : -14), anchor: .bottom)
        .onAppear { withAnimation(.spring(duration: 0.8, bounce: 0.42).delay(0.35)) { popped = true } }
        .accessibilityHidden(true)
    }
}

enum Ink {
    static let plum = Color(0x6C2645, 0x9C4A6E)
    static let deep = Color(0x471529, 0x5E2540)
    static let mauve = Color(0x99627A, 0xB47C95)
    static let mauveDeep = Color(0x7A465E, 0x86536B)
    static let pink = Color(0xECC0D3, 0xECC0D3)
    static let rose = Color(0xD98FAF, 0xD98FAF)
    static let cream = Color(0xFEEBC8, 0xFEEBC8)
    static let sand = Color(0xEBC78F, 0xE3BD84)
    static let paper = Color(0xFFFCF6, 0xFFF8EE)
    static let line = Color(0xD9C3B4, 0xD9C3B4)
}

/// 200×200'lük alanda çizen kalem.
private struct Pen {
    var c: GraphicsContext

    // MARK: Araçlar
    func box(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ r: Double, _ color: Color) {
        c.fill(Path(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: r, style: .continuous), with: .color(color))
    }
    func oval(_ cx: Double, _ cy: Double, _ rx: Double, _ ry: Double, _ color: Color) {
        c.fill(Path(ellipseIn: CGRect(x: cx - rx, y: cy - ry, width: rx * 2, height: ry * 2)), with: .color(color))
    }
    func fill(_ color: Color, _ build: (inout Path) -> Void) { c.fill(Path(build), with: .color(color)) }
    func stroke(_ color: Color, _ w: Double, from: Double = 0, to: Double = 1, _ build: (inout Path) -> Void) {
        c.stroke(Path(build).trimmedPath(from: max(0, from), to: min(1, to)), with: .color(color), style: StrokeStyle(lineWidth: w, lineCap: .round, lineJoin: .round))
    }
    func turned(_ degrees: Double, _ x: Double, _ y: Double, scale: Double = 1) -> Pen {
        var p = self
        p.c.translateBy(x: x, y: y); p.c.rotate(by: .degrees(degrees)); p.c.scaleBy(x: scale, y: scale); p.c.translateBy(x: -x, y: -y)
        return p
    }
    func faded(_ o: Double) -> Pen { var p = self; p.c.opacity *= max(0, min(1, o)); return p }
    func heart(_ x: Double, _ y: Double, _ s: Double, _ color: Color) {
        fill(color) {
            $0.move(to: CGPoint(x: x, y: y + s * 0.9))
            $0.addCurve(to: CGPoint(x: x, y: y - s * 0.45), control1: CGPoint(x: x - s * 1.75, y: y - s * 0.15), control2: CGPoint(x: x - s * 0.85, y: y - s * 1.35))
            $0.addCurve(to: CGPoint(x: x, y: y + s * 0.9), control1: CGPoint(x: x + s * 0.85, y: y - s * 1.35), control2: CGPoint(x: x + s * 1.75, y: y - s * 0.15))
        }
    }
    static func loop(_ t: Double, _ period: Double) -> Double { let v = (t / period).truncatingRemainder(dividingBy: 1); return v < 0 ? v + 1 : v }
    static func ease(_ v: Double) -> Double { let x = max(0, min(1, v)); return x * x * (3 - 2 * x) }
    static func part(_ v: Double, _ a: Double, _ b: Double) -> Double { ease((v - a) / (b - a)) }

    func draw(_ art: Art, _ t: Double, sways: Bool) {
        oval(100, 184, 62, 7, Color(0x471529, 0x000000).opacity(0.14))
        let p = turned(sways ? sin(t * 1.5) * 3.2 : -2, 100, 182)
        switch art {
        case .monitor: p.monitor(t)
        case .report: p.report(t)
        case .bell: p.bell(t)
        case .clock: p.clock(t)
        case .tea: p.tea(t)
        case .book: p.book(t)
        case .plant: p.plant(t)
        }
    }

    // MARK: Nesneler

    /// Tansiyon aleti: manşon nefes gibi şişer, ekranda kalp atar. Ekranda sayı yoktur.
    func monitor(_ t: Double) {
        let breath = 1 + 0.06 * Pen.ease(0.5 + 0.5 * sin(t * 1.5))
        stroke(Ink.deep, 7) { $0.move(to: CGPoint(x: 128, y: 152)); $0.addCurve(to: CGPoint(x: 160, y: 98), control1: CGPoint(x: 182, y: 172), control2: CGPoint(x: 178, y: 122)) }
        let cuff = turned(9, 152, 62, scale: breath)
        cuff.box(124, 24, 62, 78, 20, Ink.mauveDeep)
        cuff.box(118, 20, 62, 78, 20, Ink.mauve)
        cuff.box(118, 48, 62, 20, 0, Ink.pink)
        cuff.oval(149, 28, 19, 5, Ink.mauveDeep)
        cuff.box(126, 74, 8, 14, 4, Color.white.opacity(0.28))
        box(24, 70, 122, 112, 26, Ink.deep)
        box(16, 64, 122, 112, 26, Ink.cream)
        box(24, 70, 8, 60, 4, Color.white.opacity(0.65))
        box(30, 78, 94, 56, 14, Ink.deep)
        box(33, 81, 88, 50, 12, Ink.plum)
        let b = Pen.loop(t, 1.25)
        let beat = 1 + 0.2 * exp(-pow((b - 0.12) / 0.06, 2)) + 0.12 * exp(-pow((b - 0.34) / 0.07, 2))
        heart(54, 107, 11 * beat, Ink.pink)
        let run = Pen.loop(t, 2.5)
        stroke(Ink.cream, 4, from: run * 1.5 - 0.5, to: run * 1.5) { p in
            for (i, q) in [(74, 107), (84, 107), (89, 95), (96, 119), (101, 107), (113, 107)].enumerated() {
                let pt = CGPoint(x: q.0, y: q.1); if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
            }
        }
        oval(48, 155, 11, 11, Ink.deep); oval(48, 153, 11, 11, Ink.rose)
        box(70, 147, 22, 12, 6, Ink.sand); box(98, 147, 22, 12, 6, Ink.sand)
    }

    /// Pano: kalem satırları yazar, sonra sayfa çevrilir.
    func report(_ t: Double) {
        let v = Pen.loop(t, 5.2)
        box(48, 38, 118, 144, 20, Ink.deep)
        box(40, 32, 118, 144, 20, Ink.plum)
        box(51, 48, 96, 116, 10, Ink.line)
        box(51, 46, 96, 114, 10, Ink.paper)
        let flip = Pen.part(v, 0.84, 0.98)
        var sheet = self
        sheet.c.translateBy(x: 0, y: 46); sheet.c.scaleBy(x: 1, y: max(0.001, 1 - flip)); sheet.c.translateBy(x: 0, y: -46)
        sheet.box(51, 46, 96, 114, 10, flip > 0 ? Ink.cream : Ink.paper)
        sheet.box(62, 62, 40, 9, 4.5, Ink.rose)
        var tip = CGPoint(x: 62, y: 88)
        for i in 0..<4 {
            let a = 0.06 + Double(i) * 0.17, w = [70.0, 58, 70, 40][i], y = 88.0 + Double(i) * 18
            let k = Pen.part(v, a, a + 0.14)
            if k > 0 { sheet.stroke(Ink.mauve, 5, to: k) { $0.move(to: CGPoint(x: 64, y: y)); $0.addLine(to: CGPoint(x: 64 + w, y: y)) }; tip = CGPoint(x: 64 + w * k, y: y) }
        }
        box(76, 22, 46, 22, 9, Ink.sand); box(82, 25, 34, 6, 3, Ink.cream); oval(99, 22, 9, 8, Ink.sand); oval(99, 22, 3.5, 3.5, Ink.plum)
        let away = Pen.part(v, 0.72, 0.82) - Pen.part(v, 0.98, 1)
        let pencil = turned(38 + sin(t * 16) * (away > 0 ? 0 : 3), tip.x + away * 26, tip.y - away * 8)
        let x = tip.x + away * 26, y = tip.y - away * 8
        pencil.fill(Ink.cream) { $0.move(to: CGPoint(x: x, y: y)); $0.addLine(to: CGPoint(x: x - 7, y: y - 16)); $0.addLine(to: CGPoint(x: x + 7, y: y - 16)); $0.closeSubpath() }
        pencil.fill(Ink.deep) { $0.move(to: CGPoint(x: x, y: y)); $0.addLine(to: CGPoint(x: x - 3, y: y - 7)); $0.addLine(to: CGPoint(x: x + 3, y: y - 7)); $0.closeSubpath() }
        pencil.box(x - 7, y - 62, 14, 47, 2, Ink.rose); pencil.box(x - 7, y - 62, 5, 47, 2, Ink.pink); pencil.box(x - 7, y - 72, 14, 12, 5, Ink.deep)
    }

    /// Zil: çalar, sönümlenir, susar.
    func bell(_ t: Double) {
        let v = Pen.loop(t, 3.4) * 3.4
        let swing = v < 2.4 ? sin(v * 11) * 15 * exp(-v * 1.5) * Pen.ease(v / 0.12) : 0
        let lag = v < 2.4 ? sin(v * 11 - 0.9) * 17 * exp(-v * 1.4) : 0
        for (i, r) in [18.0, 32].enumerated() {
            let o = Pen.part(v, 0.1 + Double(i) * 0.14, 0.35 + Double(i) * 0.14) * (1 - Pen.part(v, 0.9, 1.5))
            for side in [-1.0, 1] {
                faded(o).stroke(Ink.rose, 6) { $0.addArc(center: CGPoint(x: 100 + side * 56, y: 70), radius: r, startAngle: .degrees(side > 0 ? -48 : 132), endAngle: .degrees(side > 0 ? 30 : 228), clockwise: false) }
            }
        }
        let p = turned(swing, 100, 30)
        p.turned(lag, 100, 60).oval(100, 164, 14, 14, Ink.deep)
        p.stroke(Ink.deep, 8) { $0.addEllipse(in: CGRect(x: 90, y: 16, width: 20, height: 22)) }
        func shape(_ q: inout Path, _ d: Double) {
            q.move(to: CGPoint(x: 100 + d, y: 34))
            q.addCurve(to: CGPoint(x: 146 + d, y: 86), control1: CGPoint(x: 130 + d, y: 34), control2: CGPoint(x: 146 + d, y: 54))
            q.addCurve(to: CGPoint(x: 160 + d, y: 142), control1: CGPoint(x: 146 + d, y: 116), control2: CGPoint(x: 152 + d, y: 126))
            q.addLine(to: CGPoint(x: 40 + d, y: 142))
            q.addCurve(to: CGPoint(x: 54 + d, y: 86), control1: CGPoint(x: 48 + d, y: 126), control2: CGPoint(x: 54 + d, y: 116))
            q.addCurve(to: CGPoint(x: 100 + d, y: 34), control1: CGPoint(x: 54 + d, y: 54), control2: CGPoint(x: 70 + d, y: 34))
        }
        p.fill(Ink.mauveDeep) { shape(&$0, 5) }
        p.fill(Ink.sand) { shape(&$0, 0) }
        p.stroke(Ink.cream, 9) { $0.move(to: CGPoint(x: 71, y: 74)); $0.addQuadCurve(to: CGPoint(x: 65, y: 116), control: CGPoint(x: 70, y: 98)) }
        p.stroke(Ink.cream, 9) { $0.move(to: CGPoint(x: 79, y: 56)); $0.addLine(to: CGPoint(x: 79.5, y: 55.5)) }
        p.box(35, 139, 134, 18, 9, Ink.deep); p.box(31, 135, 134, 18, 9, Ink.plum); p.box(40, 139, 40, 5, 2.5, Ink.mauve)
    }

    /// Çalar saat: yelkovan yumuşak adımlarla ilerler.
    func clock(_ t: Double) {
        for s in [-1.0, 1] {
            stroke(Ink.deep, 11) { $0.move(to: CGPoint(x: 100 + s * 38, y: 158)); $0.addLine(to: CGPoint(x: 100 + s * 50, y: 177)) }
            let b = turned(s * 34, 100, 108)
            b.box(97, 30, 6, 16, 3, Ink.deep)
            b.fill(s < 0 ? Ink.rose : Ink.rose) { $0.addArc(center: CGPoint(x: 100, y: 42), radius: 23, startAngle: .degrees(180), endAngle: .degrees(360), clockwise: false); $0.closeSubpath() }
            b.stroke(Ink.pink, 5) { $0.addArc(center: CGPoint(x: 100, y: 42), radius: 15, startAngle: .degrees(205), endAngle: .degrees(250), clockwise: false) }
        }
        oval(106, 114, 62, 62, Ink.deep); oval(100, 110, 62, 62, Ink.plum); oval(100, 110, 49, 49, Ink.paper)
        for i in 0..<12 {
            let a = Double(i) * .pi / 6, r = i % 3 == 0 ? 36.0 : 39
            stroke(i % 3 == 0 ? Ink.mauve : Ink.line, i % 3 == 0 ? 5 : 3.5) { $0.move(to: CGPoint(x: 100 + sin(a) * r, y: 110 - cos(a) * r)); $0.addLine(to: CGPoint(x: 100 + sin(a) * 41, y: 110 - cos(a) * 41)) }
        }
        let step = floor(t / 0.9), f = min(1, Pen.loop(t, 0.9) / 0.45)
        let spring = 1 - exp(-6 * f) * cos(9 * f)
        let minute = (step + spring) * 30
        turned(300 + minute / 12, 100, 110).box(96, 84, 8, 30, 4, Ink.deep)
        turned(minute, 100, 110).box(97, 74, 6, 40, 3, Ink.rose)
        oval(100, 110, 7, 7, Ink.deep); oval(100, 110, 2.5, 2.5, Ink.cream)
        stroke(Ink.mauve, 6) { $0.addArc(center: CGPoint(x: 100, y: 110), radius: 55.5, startAngle: .degrees(195), endAngle: .degrees(238), clockwise: false) }
    }

    /// Çay: buhar kıvrılarak yükselir.
    func tea(_ t: Double) {
        for i in 0..<3 {
            let v = Pen.loop(t + Double(i) * 0.95, 2.85), x = 72.0 + Double(i) * 24, lift = v * 26
            faded(sin(v * .pi) * 0.95).stroke(Ink.rose, 7) { p in
                for k in 0...14 {
                    let y = Double(k) / 14
                    let pt = CGPoint(x: x + sin(y * 6 + t * 2.2 + Double(i)) * 6, y: 72 - lift - y * 34)
                    if k == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
                }
            }
        }
        oval(98, 172, 76, 12, Ink.mauveDeep); oval(98, 168, 76, 12, Ink.pink); oval(98, 167, 50, 7, Ink.rose)
        stroke(Ink.sand, 13) { $0.addArc(center: CGPoint(x: 146, y: 118), radius: 21, startAngle: .degrees(-80), endAngle: .degrees(110), clockwise: false) }
        func cup(_ q: inout Path, _ d: Double) {
            q.move(to: CGPoint(x: 42 + d, y: 88))
            q.addCurve(to: CGPoint(x: 76 + d, y: 166), control1: CGPoint(x: 42 + d, y: 134), control2: CGPoint(x: 54 + d, y: 166))
            q.addLine(to: CGPoint(x: 116 + d, y: 166))
            q.addCurve(to: CGPoint(x: 150 + d, y: 88), control1: CGPoint(x: 138 + d, y: 166), control2: CGPoint(x: 150 + d, y: 134))
            q.closeSubpath()
        }
        fill(Ink.sand) { cup(&$0, 4) }; fill(Ink.cream) { cup(&$0, 0) }
        oval(96, 88, 54, 13, Ink.sand); oval(96, 88, 47, 9.5, Ink.plum)
        oval(86 + sin(t * 1.5) * 5, 87, 20, 3, Ink.mauve)
        stroke(Color.white.opacity(0.8), 7) { $0.move(to: CGPoint(x: 56, y: 110)); $0.addQuadCurve(to: CGPoint(x: 66, y: 142), control: CGPoint(x: 57, y: 128)) }
        heart(100, 130, 14, Ink.rose)
    }

    /// Defterler: üstteki defterin sayfası çevrilir, ayraç sallanır.
    func book(_ t: Double) {
        func volume(_ x: Double, _ y: Double, _ w: Double, _ tilt: Double, _ front: Color, _ back: Color) {
            let p = turned(tilt, 100, y + 14)
            p.box(x + 8, y - 5, w, 30, 7, back); p.box(x, y, w, 30, 7, front)
            p.box(x + 24, y + 7, w - 18, 17, 6, Ink.paper)
            for k in 0..<2 { p.stroke(Ink.line, 2) { $0.move(to: CGPoint(x: x + 34, y: y + 12.5 + Double(k) * 6)); $0.addLine(to: CGPoint(x: x + w - 12 - Double(k) * 18, y: y + 12.5 + Double(k) * 6)) } }
            p.box(x + 8, y + 5, 4, 20, 2, Ink.sand); p.box(x + 15, y + 5, 4, 20, 2, Ink.sand)
        }
        volume(28, 150, 134, -2, Ink.plum, Ink.deep)
        volume(38, 122, 124, 2, Ink.rose, Ink.mauveDeep)
        let ribbon = turned(sin(t * 2.1) * 9, 138, 136)
        ribbon.fill(Ink.sand) { $0.move(to: CGPoint(x: 130, y: 134)); $0.addLine(to: CGPoint(x: 146, y: 134)); $0.addLine(to: CGPoint(x: 146, y: 172)); $0.addLine(to: CGPoint(x: 138, y: 164)); $0.addLine(to: CGPoint(x: 130, y: 172)); $0.closeSubpath() }
        volume(26, 94, 138, -3, Ink.mauve, Ink.mauveDeep)
        func page(_ angle: Double, _ color: Color) {
            // 0 = sağda yatıyor, 180 = solda yatıyor.
            let a = angle * .pi / 180, len = 70.0
            let end = CGPoint(x: 96 + cos(a) * len, y: 88 - sin(a) * 58 - 6 * abs(cos(a)))
            let bend = CGPoint(x: 96 + cos(a) * 30 - sin(a) * 10 * cos(a), y: 74 - sin(a) * 34 - 8 * abs(cos(a)))
            let q = Path { p in
                p.move(to: CGPoint(x: 96, y: 98)); p.addQuadCurve(to: CGPoint(x: end.x, y: end.y + 12), control: CGPoint(x: bend.x, y: bend.y + 14))
                p.addLine(to: CGPoint(x: end.x + 2, y: end.y - 10)); p.addQuadCurve(to: CGPoint(x: 98, y: 76), control: CGPoint(x: bend.x + 2, y: bend.y - 10)); p.closeSubpath()
            }
            c.fill(q, with: .color(color)); c.stroke(q, with: .color(Ink.line), style: StrokeStyle(lineWidth: 1.6, lineJoin: .round))
        }
        page(178, Ink.paper); page(2, Ink.paper)
        for k in 0..<2 {
            let y = 79.0 + Double(k) * 6
            stroke(Ink.mauve.opacity(0.55), 2.2) { $0.move(to: CGPoint(x: 42 + Double(k) * 3, y: y)); $0.addQuadCurve(to: CGPoint(x: 78, y: y + 1), control: CGPoint(x: 60, y: y - 7)) }
        }
        let v = Pen.loop(t, 3.2), k = Pen.part(v, 0.25, 0.72)
        if k > 0, k < 1 { page(4 + k * 172, k > 0.5 ? Ink.cream : Ink.paper) }
    }

    /// Saksıda çiçek: dallar ayrı ayrı salınır.
    func plant(_ t: Double) {
        let stems: [(Double, Double, Bool)] = [(-46, 74, false), (44, 78, false), (-24, 96, true), (24, 92, true), (0, 108, true)]
        for (i, s) in stems.enumerated() {
            let p = turned(s.0 * 0.8 + sin(t * 1.7 + Double(i) * 1.1) * 4.5, 100, 126)
            let top = 126 - s.1
            p.stroke(Ink.mauveDeep, 5) { $0.move(to: CGPoint(x: 100, y: 128)); $0.addQuadCurve(to: CGPoint(x: 100, y: top + 8), control: CGPoint(x: 100 + s.0 * 0.12, y: (126 + top) / 2)) }
            for side in [-1.0, 1] {
                p.fill(side < 0 ? Ink.mauve : Ink.plum) {
                    let y = s.2 ? top + 48 : top + 26
                    $0.move(to: CGPoint(x: 100, y: y + 14))
                    $0.addQuadCurve(to: CGPoint(x: 100 + side * 26, y: y - 18), control: CGPoint(x: 100 + side * 30, y: y + 10))
                    $0.addQuadCurve(to: CGPoint(x: 100, y: y + 14), control: CGPoint(x: 100 + side * 2, y: y - 14))
                }
            }
            if s.2 {
                let open = 1 + 0.07 * sin(t * 2 + Double(i) * 1.7)
                let f = p.turned(sin(t * 0.9 + Double(i)) * 14, 100, top + 6, scale: open)
                for k in 0..<5 { let a = Double(k) * 2 * .pi / 5; f.oval(100 + sin(a) * 10, top + 6 - cos(a) * 10, 9.5, 9.5, i == 4 ? Ink.pink : Ink.rose) }
                f.oval(100, top + 6, 6.5, 6.5, Ink.sand)
            }
        }
        func pot(_ q: inout Path, _ d: Double) {
            q.move(to: CGPoint(x: 62 + d, y: 134)); q.addLine(to: CGPoint(x: 72 + d, y: 174)); q.addQuadCurve(to: CGPoint(x: 82 + d, y: 182), control: CGPoint(x: 74 + d, y: 182))
            q.addLine(to: CGPoint(x: 118 + d, y: 182)); q.addQuadCurve(to: CGPoint(x: 128 + d, y: 174), control: CGPoint(x: 126 + d, y: 182)); q.addLine(to: CGPoint(x: 138 + d, y: 134)); q.closeSubpath()
        }
        fill(Ink.mauveDeep) { pot(&$0, 5) }; fill(Ink.sand) { pot(&$0, 0) }
        box(58, 122, 90, 20, 9, Ink.mauveDeep); box(54, 119, 90, 20, 9, Ink.cream)
        stroke(Ink.cream, 6) { $0.move(to: CGPoint(x: 77, y: 150)); $0.addLine(to: CGPoint(x: 81, y: 168)) }
    }
}

// MARK: Çizimi taşıyan yüzeyler

/// Solda yazı, sağda kartın üstünden hafifçe taşan çizim.
struct ArtCard<Extra: View>: View {
    var art: Art
    var tag: String
    var title: String
    var detail: String?
    var tint = Palette.artPink
    @ViewBuilder var extra: Extra
    var body: some View {
        VStack(spacing: 14) {
            HStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(tag).font(.footnote.weight(.semibold)).foregroundStyle(Palette.plum)
                        .padding(.horizontal, 11).padding(.vertical, 5).background(Capsule().fill(Palette.card.opacity(0.8)))
                    Text(title).font(.title3.weight(.semibold)).foregroundStyle(Palette.ink).padding(.top, 4).fixedSize(horizontal: false, vertical: true)
                    if let detail { Text(detail).font(.subheadline).foregroundStyle(Palette.soft).monospacedDigit() }
                }
                Spacer(minLength: 4)
                ArtView(art: art, size: 128).padding(.top, -18).padding(.trailing, -4)
            }
            extra
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(tint).shadow(color: Palette.shadow.opacity(0.08), radius: 12, y: 7))
        .padding(.top, 8)
    }
}
extension ArtCard where Extra == EmptyView {
    init(art: Art, tag: String, title: String, detail: String? = nil, tint: Color = Palette.artPink) {
        self.init(art: art, tag: tag, title: title, detail: detail, tint: tint) { EmptyView() }
    }
}

/// Kenarları kertikli bilet; ilk açılışta eğilerek kayar.
struct Ticket: View {
    var art: Art, number: String, title: String, stub: String, tint: Color, dark: Bool
    static let size = CGSize(width: 232, height: 286)
    var body: some View {
        let fg = dark ? Color(0xFFF4F8, 0xFFF4F8) : Palette.ink
        VStack(spacing: 0) {
            Text(number).font(.caption2.weight(.bold)).kerning(1.5).opacity(0.7).frame(maxWidth: .infinity, alignment: .leading)
            Text(title).font(.system(size: 32, weight: .bold)).kerning(-0.8)
            Spacer(minLength: 0)
            ArtView(art: art, size: 142)
            Spacer(minLength: 0)
            Text(stub).font(.footnote.weight(.semibold)).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.8).frame(height: 46)
        }
        .foregroundStyle(fg).padding(.horizontal, 18).padding(.top, 16).padding(.bottom, 6)
        .frame(width: Self.size.width, height: Self.size.height)
        .background { Shape().fill(tint).shadow(color: Palette.shadow.opacity(0.14), radius: 12, y: 8) }
        .overlay(alignment: .bottom) {
            Dash().stroke(fg.opacity(0.35), style: StrokeStyle(lineWidth: 1.4, dash: [5, 4])).frame(height: 1.4).padding(.horizontal, 14).padding(.bottom, 58)
        }
        .accessibilityElement(children: .combine)
    }
    private struct Dash: SwiftUI.Shape { func path(in r: CGRect) -> Path { Path { $0.move(to: CGPoint(x: 0, y: r.midY)); $0.addLine(to: CGPoint(x: r.maxX, y: r.midY)) } } }
    private struct Shape: SwiftUI.Shape {
        func path(in r: CGRect) -> Path {
            let y = r.maxY - 58
            let holes = Path { p in for x in [r.minX, r.maxX] { p.addEllipse(in: CGRect(x: x - 8, y: y - 8, width: 16, height: 16)) } }
            return Path(roundedRect: r, cornerRadius: 26, style: .continuous).subtracting(holes)
        }
    }
}

struct TicketCarousel: View {
    @State private var current: Int? = 0
    @Environment(\.accessibilityReduceMotion) private var reduce
    var body: some View {
        VStack(spacing: 14) {
            GeometryReader { g in
                ScrollView(.horizontal) {
                    HStack(spacing: 14) {
                        ticket(0, .monitor, T("Ölç", "Measure"), T("Ölçümlerin hakkında yorum yapmaz", "No comments on your readings"), Palette.artPink, false)
                        ticket(1, .bell, T("Hatırla", "Remember"), T("Hesap açman gerekmez", "No account needed"), Color(0x99627A, 0x7A465E), true)
                        ticket(2, .report, T("Paylaş", "Share"), T("Ölçümlerin telefonunda kalır", "Your readings stay on your phone"), Palette.artCream, false)
                    }
                    .scrollTargetLayout()
                    .padding(.vertical, 18)
                }
                .contentMargins(.horizontal, max(0, (g.size.width - Ticket.size.width) / 2), for: .scrollContent)
                .scrollTargetBehavior(.viewAligned).scrollPosition(id: $current).scrollIndicators(.hidden).scrollClipDisabled()
            }
            .frame(height: Ticket.size.height + 36)
            HStack(spacing: 6) { ForEach(0..<3) { i in Capsule().fill(i == current ? Palette.button : Palette.pill).frame(width: i == current ? 20 : 7, height: 7) } }
                .animation(.smooth(duration: 0.4), value: current).accessibilityHidden(true)
        }
        .task {
            // Bir kez kendiliğinden tanıtır, kullanıcı dokunduysa karışmaz.
            guard !reduce, !UIAccessibility.isVoiceOverRunning else { return }
            for i in 1...2 {
                try? await Task.sleep(for: .seconds(2.8))
                guard !Task.isCancelled, current == i - 1 else { return }
                withAnimation(.spring(duration: 0.9, bounce: 0.18)) { current = i }
            }
        }
    }
    private func ticket(_ i: Int, _ art: Art, _ title: String, _ stub: String, _ tint: Color, _ dark: Bool) -> some View {
        Ticket(art: art, number: "0\(i + 1)", title: title, stub: stub, tint: tint, dark: dark).id(i)
            .scrollTransition(.interactive, axis: .horizontal) { v, p in
                v.rotationEffect(.degrees(p.value * 7), anchor: .bottom).scaleEffect(1 - abs(p.value) * 0.07).offset(y: abs(p.value) * 8)
            }
    }
}

#if DEBUG
struct ArtGallery: View {
    var body: some View {
        LazyVGrid(columns: [GridItem(), GridItem()], spacing: 4) { ForEach(Art.allCases, id: \.self) { ArtView(art: $0, size: 180) } }
            .padding().background(Palette.artPink)
    }
}
#endif
