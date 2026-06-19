import Foundation

/// The IAP surface. One product for now (`removeAds`); add more by extending
/// the enum + adding cases to `purchase(_:)`.
@MainActor
protocol IAPService: AnyObject {
    var removeAdsPurchased: Bool { get }
    func purchase(_ product: IAPProduct) async -> Bool
    func restore() async -> Bool
}

enum IAPProduct: String, CaseIterable {
    case removeAds = "com.tripletile.removeads"
}

/// In-app stub backed by UserDefaults so testing the "remove ads" code path
/// works end-to-end without StoreKit. Replace with a StoreKit 2 wrapper.
@MainActor
final class StubIAPService: IAPService {
    private let defaults: UserDefaults
    private static let removeAdsKey = "tripletile.removeAdsPurchased"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var removeAdsPurchased: Bool {
        get { defaults.bool(forKey: Self.removeAdsKey) }
    }

    func purchase(_ product: IAPProduct) async -> Bool {
        try? await Task.sleep(for: .milliseconds(150))
        defaults.set(true, forKey: Self.removeAdsKey)
        return true
    }

    func restore() async -> Bool {
        defaults.bool(forKey: Self.removeAdsKey)
    }
}
