import SwiftUI

extension Color {
    init(_ light: UInt, _ dark: UInt) {
        self.init(uiColor: UIColor { UIColor(hex: $0.userInterfaceStyle == .dark ? dark : light) })
    }
}
extension UIColor {
    convenience init(hex: UInt) {
        self.init(red: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: 1)
    }
}

/// Bütün renkler burada. Ölçüm değerine göre değişen renk yoktur.
enum Palette {
    static let plum = Color(0x6C2645, 0xCE9EB6)
    static let button = Color(0x6C2645, 0xC98BA6)
    static let onButton = Color(0xFFFFFF, 0x241C21)
    static let mauve = Color(0x99627A, 0xCE9EB6)
    static let pink = Color(0xECC0D3, 0x5A3B48)
    static let cream = Color(0xFEEBC8, 0x5A4A38)
    static let ground = Color(0xF6F3F5, 0x141013)
    static let zone = Color(0xFFFFFF, 0x1B161A)
    static let card = Color(0xFFFFFF, 0x2A222A)
    static let cardFade = Color(0xF9F6F8, 0x211A20)
    static let inset = Color(0xF5F1F4, 0x231C22)
    static let ink = Color(0x241C21, 0xF2EAEE)
    static let soft = Color(0x6E616A, 0xB7A8B0)
    static let pill = Color(0xE2D8DE, 0x43353F)
    static let shadow = Color(0x6C2645, 0x000000)
    static let artPink = Color(0xF6D9E5, 0x432C38)
    static let artCream = Color(0xFDEBCB, 0x463A2E)
    static let skyTop = Color(0xF1D3E0, 0x3B2430)
    static let skyMid = Color(0xFBEEDD, 0x2A2120)
}

/// Bütün ekranların arkasında sabit kalan zemin.
struct Backdrop: View {
    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .top) {
                Palette.ground
                LinearGradient(stops: [.init(color: Palette.skyTop, location: 0), .init(color: Palette.skyMid, location: 0.5), .init(color: Palette.ground, location: 1)],
                               startPoint: .top, endPoint: .bottom)
                    .frame(height: g.size.height * 0.46)
            }
        }
        .ignoresSafeArea()
    }
}

// MARK: Hareket

/// Videodaki geliş: her parça aşağıdan yükselir, alttakiler daha uzaktan gelir, aralar kapanarak yerine oturur.
struct Rise: ViewModifier {
    var index: Int
    @State private var placed = false
    @State private var visible = false
    @Environment(\.accessibilityReduceMotion) private var reduce

    func body(content: Content) -> some View {
        content
            .opacity(visible ? 1 : 0)
            .offset(y: placed || reduce ? 0 : 120 + CGFloat(min(index, 9)) * 24)
            .onAppear {
                withAnimation(.timingCurve(0.16, 1, 0.3, 1, duration: 1.15).delay(0.1)) { placed = true }
                withAnimation(.easeOut(duration: 0.5).delay(0.14 + Double(min(index, 9)) * 0.035)) { visible = true }
            }
    }
}
extension View {
    func rise(_ index: Int) -> some View { modifier(Rise(index: index)) }

    /// Yumuşak kabartma yüzey: solu beyaz, sağa doğru zemine karışır.
    func surface(_ radius: CGFloat = 20) -> some View {
        background {
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(LinearGradient(colors: [Palette.card, Palette.cardFade], startPoint: .leading, endPoint: .trailing))
                .shadow(color: Palette.shadow.opacity(0.07), radius: 9, y: 5)
        }
    }
}

struct Press: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .contentShape(.rect)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.75 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}
