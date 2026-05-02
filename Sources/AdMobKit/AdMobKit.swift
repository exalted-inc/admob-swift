#if os(iOS)
import Foundation
import GoogleMobileAds
import UIKit
import UserMessagingPlatform

@MainActor
public final class AdMobKit: NSObject {
    public static let shared = AdMobKit()

    public private(set) var configuration: AdMobKitConfiguration?
    public private(set) var isStarted = false
    public private(set) var lastInterstitialError: [String: any Error] = [:]
    public private(set) var lastRewardedError: [String: any Error] = [:]

    private var interstitialAds: [String: InterstitialAd] = [:]
    private var rewardedAds: [String: RewardedAd] = [:]
    private var interstitialStates: [String: AdCacheState] = [:]
    private var rewardedStates: [String: AdCacheState] = [:]
    private var interstitialDelegates: [String: FullScreenDelegateBox] = [:]
    private var rewardedDelegates: [String: FullScreenDelegateBox] = [:]
    private var lastRewardedSSVCustomData: [String: String] = [:]
    private var lastLoadedInterstitialAdUnitID: String?
    private var lastLoadedRewardedAdUnitID: String?

    private override init() {
        super.init()
    }

    public func configure(_ configuration: AdMobKitConfiguration) {
        self.configuration = configuration

        let requestConfiguration = MobileAds.shared.requestConfiguration
        requestConfiguration.testDeviceIdentifiers = configuration.testDeviceIdentifiers
        requestConfiguration.ageRestrictedTreatment = configuration.googleAgeRestrictedTreatment
        requestConfiguration.maxAdContentRating = configuration.maxAdContentRating?.googleValue
    }

    public func gatherConsent(from viewController: UIViewController? = nil) async throws {
        guard configuration != nil else {
            throw AdMobKitError.notConfigured
        }

        let parameters = RequestParameters()
        try await ConsentInformation.shared.requestConsentInfoUpdate(with: parameters)
        try await ConsentForm.loadAndPresentIfRequired(from: viewController)
    }

    public var canRequestAds: Bool {
        ConsentInformation.shared.canRequestAds
    }

    public var isPrivacyOptionsRequired: Bool {
        ConsentInformation.shared.privacyOptionsRequirementStatus == .required
    }

    public func presentPrivacyOptions(from viewController: UIViewController? = nil) async throws {
        try await ConsentForm.presentPrivacyOptionsForm(from: viewController)
    }

    public func start() async throws {
        guard configuration != nil else {
            throw AdMobKitError.notConfigured
        }
        guard ConsentInformation.shared.canRequestAds else {
            throw AdMobKitError.consentRequired
        }

        await withCheckedContinuation { continuation in
            MobileAds.shared.start { _ in
                continuation.resume()
            }
        }
        isStarted = true
    }

    @discardableResult
    public func loadInterstitial(adUnitID: String) async throws -> Bool {
        try validateReadyForAdRequest(adUnitID: adUnitID)
        if interstitialStates[adUnitID]?.isLoading == true {
            throw AdMobKitError.duplicateLoadInProgress(adUnitID: adUnitID)
        }

        interstitialStates[adUnitID] = .loading
        do {
            let ad = try await InterstitialAd.load(with: adUnitID, request: Request())
            let delegate = FullScreenDelegateBox(
                onDismiss: { [weak self] in
                    Task { @MainActor in
                        self?.consumeInterstitialAndPreloadNext(adUnitID: adUnitID)
                    }
                },
                onFailToPresent: { [weak self] error in
                    Task { @MainActor in
                        self?.clearInterstitial(adUnitID: adUnitID, error: error)
                    }
                }
            )
            ad.fullScreenContentDelegate = delegate
            interstitialAds[adUnitID] = ad
            interstitialDelegates[adUnitID] = delegate
            interstitialStates[adUnitID] = .ready(loadedAt: Date())
            lastInterstitialError[adUnitID] = nil
            lastLoadedInterstitialAdUnitID = adUnitID
            return true
        } catch {
            interstitialStates[adUnitID] = .failed(message: error.localizedDescription)
            lastInterstitialError[adUnitID] = error
            throw error
        }
    }

    public func showInterstitial(adUnitID: String, from viewController: UIViewController) async throws {
        try validateStarted()
        guard let ad = validInterstitial(adUnitID: adUnitID) else {
            throw AdMobKitError.adNotReady(adUnitID: adUnitID)
        }
        interstitialStates[adUnitID] = .presenting
        ad.present(from: viewController)
    }

    public func showInterstitial(from viewController: UIViewController) async throws {
        guard let adUnitID = lastLoadedInterstitialAdUnitID else {
            throw AdMobKitError.adNotReady(adUnitID: "")
        }
        try await showInterstitial(adUnitID: adUnitID, from: viewController)
    }

    @discardableResult
    public func loadRewarded(adUnitID: String, ssvCustomData: String? = nil) async throws -> Bool {
        try validateReadyForAdRequest(adUnitID: adUnitID)
        if rewardedStates[adUnitID]?.isLoading == true {
            throw AdMobKitError.duplicateLoadInProgress(adUnitID: adUnitID)
        }

        rewardedStates[adUnitID] = .loading
        do {
            let ad = try await RewardedAd.load(with: adUnitID, request: Request())
            if let ssvCustomData {
                let options = ServerSideVerificationOptions()
                options.customRewardText = ssvCustomData
                ad.serverSideVerificationOptions = options
                lastRewardedSSVCustomData[adUnitID] = ssvCustomData
            } else {
                lastRewardedSSVCustomData[adUnitID] = nil
            }

            let delegate = FullScreenDelegateBox(
                onDismiss: { [weak self] in
                    Task { @MainActor in
                        self?.consumeRewardedAndPreloadNext(adUnitID: adUnitID)
                    }
                },
                onFailToPresent: { [weak self] error in
                    Task { @MainActor in
                        self?.clearRewarded(adUnitID: adUnitID, error: error)
                    }
                }
            )
            ad.fullScreenContentDelegate = delegate
            rewardedAds[adUnitID] = ad
            rewardedDelegates[adUnitID] = delegate
            rewardedStates[adUnitID] = .ready(loadedAt: Date())
            lastRewardedError[adUnitID] = nil
            lastLoadedRewardedAdUnitID = adUnitID
            return true
        } catch {
            rewardedStates[adUnitID] = .failed(message: error.localizedDescription)
            lastRewardedError[adUnitID] = error
            throw error
        }
    }

    public func showRewarded(
        adUnitID: String,
        from viewController: UIViewController?,
        onReward: @escaping @MainActor (AdMobKitReward) -> Void
    ) async throws {
        try validateStarted()
        guard let ad = validRewarded(adUnitID: adUnitID) else {
            throw AdMobKitError.adNotReady(adUnitID: adUnitID)
        }

        rewardedStates[adUnitID] = .presenting
        ad.present(from: viewController) {
            let reward = AdMobKitReward(
                type: ad.adReward.type,
                amount: Decimal(ad.adReward.amount.doubleValue)
            )
            Task { @MainActor in
                onReward(reward)
            }
        }
    }

    public func showRewarded(
        from viewController: UIViewController?,
        onReward: @escaping @MainActor (AdMobKitReward) -> Void
    ) async throws {
        guard let adUnitID = lastLoadedRewardedAdUnitID else {
            throw AdMobKitError.adNotReady(adUnitID: "")
        }
        try await showRewarded(adUnitID: adUnitID, from: viewController, onReward: onReward)
    }

    public func makeBannerView(
        adUnitID: String,
        rootViewController: UIViewController?,
        width: CGFloat,
        delegate: (any BannerViewDelegate)? = nil
    ) throws -> BannerView {
        try validateReadyForAdRequest(adUnitID: adUnitID)

        let bannerView = BannerView()
        bannerView.adUnitID = adUnitID
        bannerView.rootViewController = rootViewController
        bannerView.adSize = largeAnchoredAdaptiveBanner(width: width)
        bannerView.delegate = delegate
        bannerView.load(Request())
        return bannerView
    }

    public func interstitialState(adUnitID: String) -> String {
        String(describing: interstitialStates[adUnitID] ?? .idle)
    }

    public func rewardedState(adUnitID: String) -> String {
        String(describing: rewardedStates[adUnitID] ?? .idle)
    }

    private func validateReadyForAdRequest(adUnitID: String) throws {
        guard !adUnitID.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw AdMobKitError.invalidAdUnitID
        }
        try validateStarted()
        guard ConsentInformation.shared.canRequestAds else {
            throw AdMobKitError.consentRequired
        }
    }

    private func validateStarted() throws {
        guard configuration != nil else {
            throw AdMobKitError.notConfigured
        }
        guard isStarted else {
            throw AdMobKitError.sdkNotStarted
        }
    }

    private func validInterstitial(adUnitID: String) -> InterstitialAd? {
        guard let ad = interstitialAds[adUnitID] else {
            return nil
        }
        if interstitialStates[adUnitID]?.isExpired(now: Date()) == true {
            clearInterstitial(adUnitID: adUnitID, error: nil)
            return nil
        }
        return ad
    }

    private func validRewarded(adUnitID: String) -> RewardedAd? {
        guard let ad = rewardedAds[adUnitID] else {
            return nil
        }
        if rewardedStates[adUnitID]?.isExpired(now: Date()) == true {
            clearRewarded(adUnitID: adUnitID, error: nil)
            return nil
        }
        return ad
    }

    private func consumeInterstitialAndPreloadNext(adUnitID: String) {
        clearInterstitial(adUnitID: adUnitID, error: nil)
        Task { [weak self] in
            do {
                _ = try await self?.loadInterstitial(adUnitID: adUnitID)
            } catch {
                self?.lastInterstitialError[adUnitID] = error
            }
        }
    }

    private func consumeRewardedAndPreloadNext(adUnitID: String) {
        let ssvCustomData = lastRewardedSSVCustomData[adUnitID]
        clearRewarded(adUnitID: adUnitID, error: nil)
        Task { [weak self] in
            do {
                _ = try await self?.loadRewarded(adUnitID: adUnitID, ssvCustomData: ssvCustomData)
            } catch {
                self?.lastRewardedError[adUnitID] = error
            }
        }
    }

    private func clearInterstitial(adUnitID: String, error: (any Error)?) {
        interstitialAds[adUnitID] = nil
        interstitialDelegates[adUnitID] = nil
        interstitialStates[adUnitID] = error.map { .failed(message: $0.localizedDescription) } ?? .idle
        if let error {
            lastInterstitialError[adUnitID] = error
        }
    }

    private func clearRewarded(adUnitID: String, error: (any Error)?) {
        rewardedAds[adUnitID] = nil
        rewardedDelegates[adUnitID] = nil
        rewardedStates[adUnitID] = error.map { .failed(message: $0.localizedDescription) } ?? .idle
        if let error {
            lastRewardedError[adUnitID] = error
        }
    }
}

private final class FullScreenDelegateBox: NSObject, FullScreenContentDelegate {
    private let onDismiss: @MainActor () -> Void
    private let onFailToPresent: @MainActor (any Error) -> Void

    init(
        onDismiss: @escaping @MainActor () -> Void,
        onFailToPresent: @escaping @MainActor (any Error) -> Void
    ) {
        self.onDismiss = onDismiss
        self.onFailToPresent = onFailToPresent
    }

    func adDidDismissFullScreenContent(_ ad: any FullScreenPresentingAd) {
        onDismiss()
    }

    func ad(_ ad: any FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: any Error) {
        onFailToPresent(error)
    }
}
#endif
