import Foundation
import StoreKit
import Observation

/// StoreKit 2 を用いた Pro プラン（広告非表示・無制限）管理サービス
@MainActor
@Observable
final class StoreService {
    static let shared = StoreService()

    /// 買い切り Pro プランのプロダクト ID
    static let proLifetimeProductID = "com.naritamasayuki.townscore.pro.lifetime"
    private static let cachedProKey = "townscore.pro_unlocked_cache"

    private(set) var proProduct: Product?
    private(set) var isProUnlocked: Bool
    private(set) var isLoadingProduct = false
    private(set) var isPurchasing = false
    var errorMessage: String?

    private var updatesTask: Task<Void, Never>?

    private init() {
        self.isProUnlocked = UserDefaults.standard.bool(forKey: Self.cachedProKey)
    }

    /// 起動時にトランザクション監視と現在の購入状態同期を開始
    func start() {
        if updatesTask == nil {
            updatesTask = Task { [weak self] in
                await self?.observeTransactionUpdates()
            }
        }
        Task { [weak self] in
            await self?.refreshEntitlements()
            await self?.loadProducts()
        }
    }

    /// StoreKit からプロダクト情報を取得
    func loadProducts() async {
        guard !isLoadingProduct else { return }
        isLoadingProduct = true
        defer { isLoadingProduct = false }

        do {
            let products = try await Product.products(for: [Self.proLifetimeProductID])
            proProduct = products.first(where: { $0.id == Self.proLifetimeProductID })
        } catch {
            AppLogger.ads.error("StoreKit プロダクト取得に失敗しました: \(error.localizedDescription, privacy: .public)")
        }
    }

    /// Pro プランを購入
    @discardableResult
    func purchasePro() async -> Bool {
        if proProduct == nil {
            await loadProducts()
        }
        guard let product = proProduct else {
            errorMessage = String(localized: "pro.error.product_unavailable")
            return false
        }

        isPurchasing = true
        defer { isPurchasing = false }

        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                let transaction = try Self.checkVerified(verification)
                await transaction.finish()
                await refreshEntitlements()
                return isProUnlocked
            case .userCancelled:
                return false
            case .pending:
                errorMessage = String(localized: "pro.error.pending")
                return false
            @unknown default:
                return false
            }
        } catch {
            AppLogger.ads.error("Pro プラン購入エラー: \(error.localizedDescription, privacy: .public)")
            errorMessage = String(localized: "pro.error.purchase_failed")
            return false
        }
    }

    /// App Store と同期して購入を復元
    func restorePurchases() async {
        isPurchasing = true
        defer { isPurchasing = false }

        do {
            try await AppStore.sync()
            await refreshEntitlements()
            if !isProUnlocked {
                errorMessage = String(localized: "pro.error.no_purchases_to_restore")
            }
        } catch {
            AppLogger.ads.error("購入の復元に失敗しました: \(error.localizedDescription, privacy: .public)")
            errorMessage = String(localized: "pro.error.restore_failed")
        }
    }

    /// 現在の Entitlements を再確認
    func refreshEntitlements() async {
        var unlocked = false
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result else { continue }
            if transaction.productID == Self.proLifetimeProductID,
               transaction.revocationDate == nil {
                unlocked = true
            }
        }
        setProUnlocked(unlocked)
    }

    /// テスト用または状態更新用ヘルパー
    func setProUnlocked(_ unlocked: Bool) {
        isProUnlocked = unlocked
        UserDefaults.standard.set(unlocked, forKey: Self.cachedProKey)
    }

    private func observeTransactionUpdates() async {
        for await result in Transaction.updates {
            guard case .verified(let transaction) = result else { continue }
            await transaction.finish()
            await refreshEntitlements()
        }
    }

    private static func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .verified(let safe):
            return safe
        case .unverified(_, let error):
            throw error
        }
    }
}
