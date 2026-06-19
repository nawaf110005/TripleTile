import Foundation

/// The whole monetization surface (§ spec 8). Game code talks to this
/// protocol; the real ad network gets a single conforming type that wraps
/// AppLovin MAX or AdMob, so we never hardcode a single network.
///
/// Not `@MainActor`-isolated at the protocol level — async network calls do
/// their own threading and the views call into them via `Task`. Marking the
/// protocol main-actor would force the EnvironmentKey default to async too.
protocol AdService: AnyObject, Sendable {
    /// Whether a rewarded ad is loaded and ready to show right now.
    var isRewardedReady: Bool { get }

    /// Show a rewarded ad and call back true if the user finished it.
    func showRewarded() async -> Bool

    /// Show an interstitial — typically between levels with a frequency cap.
    func showInterstitial() async
}

/// In-app stub: pretends every rewarded ad is "available" and instantly
/// grants the reward. Lets gameplay run end-to-end without the SDK wired up.
/// Replace with `MAXAdService` (or similar) at integration time.
final class StubAdService: AdService {
    var isRewardedReady: Bool { true }

    func showRewarded() async -> Bool {
        try? await Task.sleep(for: .milliseconds(100))
        return true
    }

    func showInterstitial() async {
        try? await Task.sleep(for: .milliseconds(100))
    }
}
