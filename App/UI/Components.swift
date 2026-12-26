import SwiftUI

struct CircleButton: View {
    var symbol: String
    var label: String
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 17, weight: .semibold)).foregroundStyle(Palette.ink)
                .frame(width: 46, height: 46)
                .background(Circle().fill(Palette.card.opacity(0.85)).shadow(color: Palette.shadow.opacity(0.08), radius: 8, y: 4))
        }
        .buttonStyle(Press()).accessibilityLabel(label)
    }
}

struct Header: View {
    var title: String
    var leading: AnyView?
    var trailing: AnyView?
    var body: some View {
        ZStack {
            Text(title).font(.headline).foregroundStyle(Palette.ink).lineLimit(1).minimumScaleFactor(0.8)
                .padding(.horizontal, 100).accessibilityAddTraits(.isHeader)
            HStack { leading; Spacer(); trailing }
        }
        .frame(minHeight: 46)
    }
}

/// Üstte sabit başlık, altta zemine eriyen kaydırılabilir içerik.
struct Page<Content: View>: View {
    @Environment(AppModel.self) private var model
    var title: String
    var leading: AnyView?
    var trailing: AnyView?
    var pinned: AnyView?
    var footer: AnyView?
    var tabbed = false
    @ViewBuilder var content: Content

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 16) {
                Header(title: title, leading: leading ?? (tabbed ? nil : AnyView(back)), trailing: trailing).rise(0)
                pinned?.rise(1)
            }
            .padding(.horizontal, 16).padding(.top, 6).padding(.bottom, 8)
            ScrollView {
                VStack(spacing: 0) { content }
                    .padding(.top, 14)
                    .padding(.bottom, tabbed ? 150 : 50)
                    .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)
            .mask {
                VStack(spacing: 0) {
                    LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom).frame(height: 12)
                    Color.black
                    LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom).frame(height: tabbed ? 80 : 36)
                    Color.clear.frame(height: tabbed ? 78 : 0)
                }
                .ignoresSafeArea(edges: footer == nil ? .bottom : [])
            }
            if let footer { footer.padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 10).rise(6) }
        }
    }

    private var back: some View { CircleButton(symbol: "arrow.left", label: T("Geri", "Back")) { model.pop() } }
}

/// İkonun arkasında kendi renginde bulanık parıltı.
struct Glow: View {
    var symbol: String
    var tint = Palette.plum
    var glow = Palette.pink
    var size: CGFloat = 46
    var body: some View {
        ZStack {
            Circle().fill(glow.opacity(0.75)).frame(width: size * 0.86).blur(radius: size * 0.16)
            Image(systemName: symbol).font(.system(size: size * 0.42, weight: .semibold)).foregroundStyle(tint)
        }
        .frame(width: size, height: size).accessibilityHidden(true)
    }
}

/// Listedeki beyaz yuvarlak ikon.
struct Coin: View {
    var symbol: String
    var body: some View {
        Image(systemName: symbol).font(.system(size: 17, weight: .semibold)).foregroundStyle(Palette.mauve)
            .frame(width: 46, height: 46)
            .background(Circle().fill(Palette.card).shadow(color: Palette.shadow.opacity(0.08), radius: 7, y: 4))
            .accessibilityHidden(true)
    }
}

struct ArrowDot: View {
    var symbol = "arrow.right"
    var body: some View {
        Image(systemName: symbol).font(.system(size: 13, weight: .semibold)).foregroundStyle(Palette.ink)
            .frame(width: 38, height: 38)
            .background(Circle().fill(Palette.cardFade).shadow(color: Palette.shadow.opacity(0.09), radius: 6, y: 4))
            .accessibilityHidden(true)
    }
}

struct RowCard: View {
    var symbol: String
    var art: Art?
    var tint = Palette.plum
    var glow = Palette.pink
    var title: String
    var subtitle: String
    var arrow = "arrow.right"
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                if let art { ArtView(art: art, size: 44, still: true).padding(4).background(Circle().fill(glow.opacity(0.55))) } else { Glow(symbol: symbol, tint: tint, glow: glow) }
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.callout.weight(.semibold)).foregroundStyle(Palette.ink)
                    Text(subtitle).font(.subheadline).foregroundStyle(Palette.soft).lineLimit(1).monospacedDigit()
                }
                Spacer(minLength: 0)
                ArrowDot(symbol: arrow)
            }
            .padding(.horizontal, 14).padding(.vertical, 13).surface()
        }
        .buttonStyle(Press()).accessibilityElement(children: .combine)
    }
}

struct SectionTitle: View {
    var title: String
    var link: String?
    var action: () -> Void = {}
    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title).font(.callout.weight(.semibold)).foregroundStyle(Palette.ink).accessibilityAddTraits(.isHeader)
            Spacer()
            if let link { DottedLink(title: link, action: action) }
        }
    }
}

struct DottedLink: View {
    var title: String
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(title).font(.subheadline.weight(.medium)).foregroundStyle(Palette.plum)
                .padding(.bottom, 3)
                .overlay(alignment: .bottom) {
                    Line().stroke(Palette.plum, style: StrokeStyle(lineWidth: 1.4, lineCap: .round, dash: [0.1, 3.4])).frame(height: 1.4)
                }
                .padding(.vertical, 10)
        }
        .buttonStyle(Press()).padding(.vertical, -10)
    }
    private struct Line: Shape {
        func path(in r: CGRect) -> Path { Path { $0.move(to: CGPoint(x: 0, y: r.midY)); $0.addLine(to: CGPoint(x: r.maxX, y: r.midY)) } }
    }
}

/// Sayfanın tam genişlikte beyaza geçen ikinci bölümü.
struct WhiteZone<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        VStack(spacing: 18) { content }
            .padding(.horizontal, 16).padding(.top, 24).padding(.bottom, 24)
            .frame(maxWidth: .infinity)
            .background(alignment: .top) { Palette.zone.padding(.bottom, -1200) }
            .padding(.top, 26)
    }
}

/// Başlıklı gri kutu, içinde beyaz hücreler.
struct Tray<Content: View>: View {
    var title: String
    var link: String?
    var action: () -> Void = {}
    @ViewBuilder var content: Content
    var body: some View {
        VStack(spacing: 4) {
            SectionTitle(title: title, link: link, action: action).padding(.horizontal, 14).padding(.vertical, 12)
            content
        }
        .padding(4)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Palette.inset))
    }
}
struct Cell: ViewModifier {
    func body(content: Content) -> some View {
        content.padding(.horizontal, 12).frame(maxWidth: .infinity, minHeight: 50, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Palette.card))
    }
}
extension View { func cell() -> some View { modifier(Cell()) } }

struct Segments<V: Hashable>: View {
    var options: [(V, String)]
    @Binding var selection: V
    var body: some View {
        HStack(spacing: 10) {
            ForEach(options, id: \.0) { value, title in
                Button { withAnimation(.smooth(duration: 0.3)) { selection = value } } label: {
                    Text(title).font(.subheadline.weight(.medium)).lineLimit(1).minimumScaleFactor(0.8)
                        .foregroundStyle(selection == value ? Palette.plum : Palette.soft)
                        .frame(maxWidth: .infinity, minHeight: 46).surface(16)
                }
                .buttonStyle(Press()).accessibilityAddTraits(selection == value ? .isSelected : [])
            }
        }
    }
}

struct MainButton: View {
    var title: String
    var symbol: String?
    var enabled = true
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 9) {
                if let symbol { Image(systemName: symbol) }
                Text(title)
            }
            .font(.callout.weight(.semibold)).foregroundStyle(Palette.onButton)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Palette.button)
                .shadow(color: Palette.shadow.opacity(enabled ? 0.22 : 0), radius: 12, y: 7))
        }
        .buttonStyle(Press()).disabled(!enabled).opacity(enabled ? 1 : 0.4)
    }
}
struct QuietButton: View {
    var title: String
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(title).font(.subheadline.weight(.medium)).foregroundStyle(Palette.plum).frame(maxWidth: .infinity, minHeight: 44)
        }.buttonStyle(Press())
    }
}

/// Kenarlıksız ayar satırı.
struct FormRow<Trailing: View>: View {
    var title: String
    var subtitle: String?
    @ViewBuilder var trailing: Trailing
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.callout.weight(.medium)).foregroundStyle(Palette.ink)
                if let subtitle { Text(subtitle).font(.footnote).foregroundStyle(Palette.soft) }
            }
            Spacer(minLength: 8)
            trailing
        }
        .padding(.horizontal, 16).padding(.vertical, 8).frame(minHeight: 60).surface(18)
    }
}

struct Footnote: View {
    var text: String
    var body: some View {
        Text(text).font(.footnote).foregroundStyle(Palette.soft).frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 4)
    }
}

/// Yarım daire: günün planını ya da geri sayımı gösterir, tansiyon değerini değil.
struct HalfDial<Center: View>: View {
    var progress: Double
    @ViewBuilder var center: Center
    private let stroke: CGFloat = 24
    var body: some View {
        ZStack(alignment: .bottom) {
            Arc(to: 1).stroke(Palette.card.opacity(0.75), style: StrokeStyle(lineWidth: stroke))
                .shadow(color: Palette.shadow.opacity(0.08), radius: 8, y: 5)
            Arc(to: 1).trim(from: 0, to: max(0.0001, min(1, progress)))
                .stroke(Palette.button, style: StrokeStyle(lineWidth: stroke, lineCap: .round))
                .opacity(progress > 0 ? 1 : 0)
            center.padding(.horizontal, 44).padding(.bottom, 14)
        }
        .aspectRatio(1.88, contentMode: .fit)
        // Yuvarlak uç alt çizgiden taşmasın.
        .mask(alignment: .bottom) { Rectangle().padding(.top, -40).padding(.horizontal, -40) }
    }
    private struct Arc: Shape {
        var to: Double
        func path(in r: CGRect) -> Path {
            Path { $0.addArc(center: CGPoint(x: r.midX, y: r.maxY), radius: r.width / 2 - 12, startAngle: .degrees(180), endAngle: .degrees(360), clockwise: false) }
        }
    }
}

struct TabBar: View {
    @Environment(AppModel.self) private var model
    @Namespace private var ns
    @State private var labelled = Tab.today
    var body: some View {
        HStack(spacing: 4) {
            ForEach(Tab.allCases) { tab in
                let on = model.tab == tab
                Button { model.select(tab) } label: {
                    HStack(spacing: 7) {
                        Image(systemName: tab.symbol).font(.system(size: 17, weight: .semibold))
                        if on { Text(tab.title).font(.subheadline.weight(.semibold)).fixedSize().opacity(labelled == tab ? 1 : 0) }
                    }
                    .foregroundStyle(on ? Palette.ink : Palette.soft.opacity(0.7))
                    .padding(.horizontal, on ? 22 : 19).frame(height: 50)
                    .background { if on { Capsule().fill(Palette.pill).matchedGeometryEffect(id: "pill", in: ns) } }
                    .contentShape(.capsule)
                }
                .buttonStyle(.plain).accessibilityLabel(tab.title).accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .padding(4)
        .background(Capsule().fill(Palette.card).shadow(color: Palette.shadow.opacity(0.1), radius: 14, y: 6))
        .onAppear { labelled = model.tab }
        .onChange(of: model.tab) { _, new in withAnimation(.easeOut(duration: 0.35).delay(0.2)) { labelled = new } }
    }
}

struct DoctorTray: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL
    var body: some View {
        let d = model.state.doctor
        // Belirti metni uzman onayından sonra bu kutunun altına eklenecek.
        Tray(title: d.name.isEmpty ? T("Talimat", "Instructions") : d.name,
             link: d.callURL == nil ? nil : T("Ara", "Call"), action: { if let u = d.callURL { openURL(u) } }) {
            VStack(alignment: .leading, spacing: 8) {
                Text(d.instruction.isEmpty ? T("Doktorun ne söylediyse kendi cümlenle buraya yaz.", "Write what your doctor told you, in your own words.") : "“\(d.instruction)”")
                    .font(.callout).foregroundStyle(d.instruction.isEmpty ? Palette.soft : Palette.ink)
                Text(T("Senin yazdığın not", "Your own note")).font(.footnote).foregroundStyle(Palette.soft)
            }
            .padding(.vertical, 14).cell()
        }
    }
}
