import LocalAuthentication
import SwiftUI

@main
struct TanseliApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @State private var model = AppModel.shared
    init() { DemoMode.apply() }
    var body: some Scene {
        WindowGroup {
            RootView().environment(model).environment(Store.shared)
                .environment(\.locale, model.state.language.locale)
                .tint(Palette.plum)
        }
    }
}

struct RootView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.scenePhase) private var scene
    @State private var unlocked = false
    @State private var authenticating = false

    var body: some View {
        ZStack {
            Backdrop()
            if model.state.locks && !unlocked { lock } else { content }
            #if DEBUG
            if DemoMode.value("-screen") == "art" { ArtGallery() }
            #endif
            if model.state.locks && scene != .active && !authenticating { Backdrop() }
        }
        .id(model.state.language)
        .task { Store.shared.start(); if model.state.locks { await unlock() } }
        .onOpenURL { if $0.host() == "add" { model.startAdd() } }
        .onChange(of: scene) { _, new in
            if new == .background { unlocked = false }
            if new == .active { model.refresh(); if model.state.locks && !unlocked { Task { await unlock() } } }
        }
        .onChange(of: model.state.locks) { _, on in if on { unlocked = true } }
    }

    private var content: some View {
        ZStack(alignment: .bottom) {
            if model.state.onboarded {
                Group {
                    if let route = model.stack.last { screen(route).id(route) } else { screen(model.tab).id(model.tab) }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .transition(.asymmetric(insertion: .identity, removal: .opacity.animation(AppModel.leave)))
                TabBar()
                    .offset(y: model.stack.isEmpty ? 0 : 140)
                    .animation(.timingCurve(0.16, 1, 0.3, 1, duration: 0.8), value: model.stack.isEmpty)
                    .ignoresSafeArea(.keyboard)
                    .accessibilityHidden(!model.stack.isEmpty)
            } else { OnboardingView().transition(.opacity) }
        }
        .overlay(alignment: .leading) {
            // Alışıldık soldan kaydırarak geri dönme.
            if canSwipeBack {
                Color.clear.frame(width: 18).contentShape(.rect).ignoresSafeArea()
                    .gesture(DragGesture(minimumDistance: 20).onEnded { if $0.translation.width > 60 { model.pop() } })
            }
        }
        .overlay(alignment: .top) {
            if model.saveFailed {
                Text(T("Kaydedilemedi. Telefonunda yer açıp tekrar dene.", "Couldn’t save. Free up some space and try again."))
                    .font(.footnote.weight(.medium)).padding(12).surface(14).padding()
            }
        }
    }

    private var canSwipeBack: Bool {
        switch model.stack.last {
        case nil, .saved, .paywall: false
        default: true
        }
    }

    @ViewBuilder private func screen(_ tab: Tab) -> some View {
        switch tab {
        case .today: TodayView()
        case .history: HistoryView()
        case .report: ReportView()
        }
    }

    @ViewBuilder private func screen(_ route: Route) -> some View {
        switch route {
        case .add: AddReadingView()
        case .rest: RestView()
        case .timer: TimerView()
        case .saved(let id): SavedView(id: id)
        case .edit(let id): EditReadingView(id: id)
        case .paywall: PaywallView()
        case .settings: SettingsView()
        case .profile: ProfileView()
        case .phase: PhaseView()
        case .doctor: DoctorView()
        case .reminders: RemindersView()
        case .purchase: PurchaseView()
        }
    }

    private var lock: some View {
        VStack(spacing: 18) {
            Glow(symbol: "lock.fill", size: 90)
            Text(T("Tanseli kilitli", "Tanseli is locked")).font(.headline).foregroundStyle(Palette.ink)
            QuietButton(title: T("Kilidi aç", "Unlock")) { Task { await unlock() } }
        }
    }

    private func unlock() async {
        guard !authenticating else { return }
        authenticating = true
        unlocked = await Biometrics.check()
        authenticating = false
    }
}

enum Biometrics {
    static func check() async -> Bool {
        (try? await LAContext().evaluatePolicy(.deviceOwnerAuthentication, localizedReason: T("Ölçümlerini açmak için", "To open your readings"))) ?? false
    }
}
