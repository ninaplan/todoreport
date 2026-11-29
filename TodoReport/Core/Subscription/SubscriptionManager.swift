import Foundation
import StoreKit
import UIKit

// MARK: - Sandbox 테스트 방법
// 1. 기기: Settings > App Store > SANDBOX ACCOUNT 에서 developer.apple.com 테스트 계정으로 로그인
//    (앱스토어 계정과 별도. 실제 결제 없이 구매 처리됨)
// 2. 시뮬레이터: TodoReport.storekit 파일을 Scheme > Edit Scheme > Options > StoreKit Configuration 에서 선택
// 3. 구독 갱신 주기 자동 단축: 1개월 → 약 5분, 1년 → 약 30분
// 4. 구매 확인창 > "Confirm" 탭 시 실제 결제 없이 처리됨
// 5. 구매 복원 테스트: Settings > App Store > Sandbox > 동일 테스트 계정으로 재로그인 후 복원
//
// App Store Connect 실연동:
// - 상품 ID: kr.nock.todoreport.pro.monthly / kr.nock.todoreport.pro.yearly (동일 그룹)
// - Paid Applications Agreement 체결, 가격·현지화 등록 후 심사 제출

enum SubscriptionError: LocalizedError {
    case productNotFound

    var errorDescription: String? {
        switch self {
        case .productNotFound:
            return String(localized: "상품 정보를 불러올 수 없어요. 잠시 후 다시 시도해 주세요.")
        }
    }
}

@MainActor
@Observable
final class SubscriptionManager {
    static let shared = SubscriptionManager()

    static let monthlyProductId = "kr.nock.todoreport.pro.monthly"
    static let yearlyProductId  = "kr.nock.todoreport.pro.yearly"
    private static let expectedProductIds: Set<String> = [monthlyProductId, yearlyProductId]

    private(set) var products: [Product] = []
    private(set) var purchasedProductIDs: Set<String> = []
    var expirationDate: Date?
    private(set) var isLoadingProducts: Bool = false
    private(set) var isLoadFailed: Bool = false
    private(set) var productLoadFailureDetail: String?

    private var updateListenerTask: Task<Void, Never>?

    /// 앱을 켠 뒤 구독 기록(`Transaction.currentEntitlements`)을 한 번이라도 다 읽었는지
    private(set) var hasCheckedEntitlements = false
    /// 지난 실행에서 마지막으로 확인한 구독 상태 (nil = 기억 없음, 이 기능이 생긴 뒤 처음 실행)
    private let lastKnownPro: Bool?
    private static let lastKnownProKey = "subscriptionLastKnownPro"

    private init() {
        lastKnownPro = UserDefaults.standard.object(forKey: Self.lastKnownProKey) as? Bool
        startTransactionListener()
    }

    // MARK: - isPro

    var isPro: Bool {
        #if DEBUG
        if debugForceFree { return false }
        #endif
        return !purchasedProductIDs.isEmpty
    }

    #if DEBUG
    /// 개발용: 켜면 구독 중이어도 무료처럼 보이고 동작 (출시 빌드에는 없음). 앱을 다시 켜도 유지
    private(set) var debugForceFree = UserDefaults.standard.bool(forKey: "debugForceFree")

    func setDebugForceFree(_ on: Bool) {
        debugForceFree = on
        UserDefaults.standard.set(on, forKey: "debugForceFree")
    }
    #endif

    /// 화면에 Pro 화면/잠금 카드 중 무엇을 보일지.
    /// 앱 시작 직후엔 구독 기록을 읽는 동안 `isPro`가 잠깐 false라, Pro 사용자에게 잠금 카드가 깜빡였다.
    /// 확인 전에는 지난번 상태를 보여 주고, 기억도 없으면 `.checking`(아무것도 안 그림).
    /// 화면 표시 전용 — 기능 사용 여부 판단은 계속 `isPro`로 한다
    enum ProDisplayState {
        case pro
        case free
        case checking
    }

    var proDisplayState: ProDisplayState {
        #if DEBUG
        if debugForceFree { return .free }
        #endif
        if hasCheckedEntitlements { return isPro ? .pro : .free }
        guard let lastKnownPro else { return .checking }
        return lastKnownPro ? .pro : .free
    }

    var activePlanDisplayName: String {
        guard isPro else { return String(localized: "무료") }
        if purchasedProductIDs.contains(Self.yearlyProductId) { return String(localized: "Pro (연간)") }
        if purchasedProductIDs.contains(Self.monthlyProductId) { return String(localized: "Pro (월간)") }
        return "Pro"
    }

    var expirationDateText: String? {
        guard let expirationDate else { return nil }
        return AppDateFormat.expirationDate(expirationDate)
    }

    var monthlyProduct: Product? { product(for: Self.monthlyProductId) }
    var yearlyProduct: Product? { product(for: Self.yearlyProductId) }

    var yearlyIntroOfferText: String? {
        guard let offer = yearlyProduct?.subscription?.introductoryOffer else { return nil }
        guard offer.paymentMode == .freeTrial else { return nil }
        let unit = offer.period.unit
        let count = offer.period.value
        return Self.freeTrialText(count: count, unit: unit)
    }

    /// 「7일 무료」 (단위마다 따로 번역)
    private static func freeTrialText(count: Int, unit: Product.SubscriptionPeriod.Unit) -> String {
        switch unit {
        case .day: return String(localized: "\(count)일 무료")
        case .week: return String(localized: "\(count)주 무료")
        case .month: return String(localized: "\(count)개월 무료")
        case .year: return String(localized: "\(count)년 무료")
        @unknown default: return String(localized: "\(count)일 무료")
        }
    }

    var monthlyIntroOfferText: String? {
        guard let offer = monthlyProduct?.subscription?.introductoryOffer else { return nil }
        guard offer.paymentMode == .freeTrial else { return nil }
        let unit = offer.period.unit
        let count = offer.period.value
        return Self.freeTrialText(count: count, unit: unit)
    }

    func product(for id: String) -> Product? {
        products.first { $0.id == id }
    }

    var hasAllProducts: Bool {
        Self.expectedProductIds.isSubset(of: Set(products.map(\.id)))
    }

    // MARK: - Transaction Listener

    func startTransactionListener() {
        updateListenerTask?.cancel()
        updateListenerTask = Task { [weak self] in
            for await result in Transaction.updates {
                guard case .verified(let tx) = result else { continue }
                await tx.finish()
                await self?.updatePurchasedProducts()
            }
        }
    }

    // MARK: - Products

    func loadProducts(force: Bool = false) async {
        if !force, hasAllProducts, !isLoadFailed { return }
        isLoadingProducts = true
        isLoadFailed = false
        productLoadFailureDetail = nil
        defer { isLoadingProducts = false }
        do {
            let loaded = try await Product.products(for: Array(Self.expectedProductIds))
                .sorted { $0.price < $1.price }
            products = loaded
            AppLogger.shared.error(
                "SubscriptionManager",
                "introOffer 확인 - monthly: \(loaded.first(where: { $0.id == Self.monthlyProductId })?.subscription?.introductoryOffer != nil), yearly: \(loaded.first(where: { $0.id == Self.yearlyProductId })?.subscription?.introductoryOffer != nil)"
            )
            let receivedIds = Set(loaded.map(\.id))
            let missingIds = Self.expectedProductIds.subtracting(receivedIds)
            isLoadFailed = loaded.isEmpty || !missingIds.isEmpty
            if isLoadFailed {
                if loaded.isEmpty {
                    productLoadFailureDetail = """
                    App Store Connect에서 구독 상품을 찾지 못했습니다.
                    • 앱 번들 ID: \(Bundle.main.bundleIdentifier ?? "unknown")
                    • 요청 ID: \(Self.monthlyProductId), \(Self.yearlyProductId)
                    • Scheme > Run > Options > StoreKit Configuration이 None이면 ASC 등록 상품을 사용합니다.
                    """
                } else {
                    productLoadFailureDetail = "누락된 상품 ID: \(missingIds.sorted().joined(separator: ", "))"
                }
                AppLogger.shared.error(
                    "SubscriptionManager",
                    "loadProducts 불완전: 요청 \(Self.expectedProductIds), 수신 \(loaded.map(\.id))"
                )
            }
        } catch {
            isLoadFailed = true
            productLoadFailureDetail = error.localizedDescription
            AppLogger.shared.error("SubscriptionManager", "loadProducts 실패: \(error)")
        }
    }

    func reloadProducts() async {
        products = []
        isLoadFailed = false
        productLoadFailureDetail = nil
        await loadProducts(force: true)
    }

    // MARK: - Purchase

    func purchase(_ product: Product) async throws {
        let result = try await product.purchase()
        switch result {
        case .success(let verification):
            guard case .verified(let tx) = verification else { return }
            await tx.finish()
            await updatePurchasedProducts()
        case .pending, .userCancelled:
            break
        @unknown default:
            break
        }
    }

    func purchase(productId: String) async throws {
        guard let product = product(for: productId) else {
            throw SubscriptionError.productNotFound
        }
        try await purchase(product)
    }

    // MARK: - Restore

    func restorePurchases() async throws {
        try await AppStore.sync()
        await updatePurchasedProducts()
    }

    // MARK: - Manage Subscriptions

    func showManageSubscriptions() async {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        guard let scene = scenes.first(where: { $0.activationState == .foregroundActive }) ?? scenes.first else {
            return
        }
        do {
            try await AppStore.showManageSubscriptions(in: scene)
        } catch {
            AppLogger.shared.error("SubscriptionManager", "showManageSubscriptions 실패: \(error)")
        }
    }

    // MARK: - Entitlement Refresh

    func updatePurchasedProducts() async {
        var ids: Set<String> = []
        var latestExpiration: Date?
        for await result in Transaction.currentEntitlements {
            guard case .verified(let tx) = result else { continue }
            if tx.revocationDate == nil {
                ids.insert(tx.productID)
                if let exp = tx.expirationDate {
                    if latestExpiration == nil || exp > latestExpiration! {
                        latestExpiration = exp
                    }
                }
            }
        }
        expirationDate = latestExpiration
        purchasedProductIDs = ids
        hasCheckedEntitlements = true
        UserDefaults.standard.set(!ids.isEmpty, forKey: Self.lastKnownProKey)
    }
}
