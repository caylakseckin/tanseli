import Observation
import StoreKit

@MainActor @Observable
final class Store {
    static let shared = Store()
    static let productID = "app.tanseli.fullaccess"
    enum Message { case pending, failed, nothingToRestore }

    private(set) var product: Product?
    private(set) var loading = false
    private(set) var busy = false
    var message: Message?
    @ObservationIgnored private var updates: Task<Void, Never>?

    func start() {
        guard updates == nil else { return }
        updates = Task {
            for await result in Transaction.updates {
                if case .verified(let t) = result { await t.finish() }
                await refresh()
            }
        }
        Task { await refresh(); await load() }
    }

    func load() async {
        loading = true
        defer { loading = false }
        product = try? await Product.products(for: [Self.productID]).first
    }

    @discardableResult
    func refresh() async -> Bool {
        var owned = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let t) = result, t.productID == Self.productID, t.revocationDate == nil { owned = true }
        }
        if AppModel.shared.state.fullAccess != owned, !DemoMode.active { AppModel.shared.update { $0.fullAccess = owned } }
        return owned
    }

    func buy() async {
        guard let product else { return await load() }
        busy = true; message = nil
        defer { busy = false }
        do {
            switch try await product.purchase() {
            case .success(.verified(let t)): await t.finish(); await refresh()
            case .success(.unverified): message = .failed
            case .pending: message = .pending
            default: break
            }
        } catch { message = .failed }
    }

    func restore() async {
        busy = true; message = nil
        defer { busy = false }
        do { try await AppStore.sync() } catch { return }
        if await !refresh() { message = .nothingToRestore }
    }
}
