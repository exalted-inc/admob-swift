#if os(iOS)
import Foundation
import UIKit

@MainActor
public final class InterstitialAdModel: ObservableObject {
    @Published public private(set) var isLoading = false
    @Published public private(set) var lastError: (any Error)?

    private let adUnitID: String
    private let kit: AdMobKit

    public init(adUnitID: String, kit: AdMobKit = .shared) {
        self.adUnitID = adUnitID
        self.kit = kit
    }

    public func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            _ = try await kit.loadInterstitial(adUnitID: adUnitID)
            lastError = nil
        } catch {
            lastError = error
        }
    }

    public func show(from viewController: UIViewController) async {
        do {
            try await kit.showInterstitial(adUnitID: adUnitID, from: viewController)
            lastError = nil
        } catch {
            lastError = error
        }
    }
}

@MainActor
public final class RewardedAdModel: ObservableObject {
    @Published public private(set) var isLoading = false
    @Published public private(set) var lastError: (any Error)?
    @Published public private(set) var lastReward: AdMobKitReward?

    private let adUnitID: String
    private let ssvCustomData: String?
    private let kit: AdMobKit

    public init(adUnitID: String, ssvCustomData: String? = nil, kit: AdMobKit = .shared) {
        self.adUnitID = adUnitID
        self.ssvCustomData = ssvCustomData
        self.kit = kit
    }

    public func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            _ = try await kit.loadRewarded(adUnitID: adUnitID, ssvCustomData: ssvCustomData)
            lastError = nil
        } catch {
            lastError = error
        }
    }

    public func show(from viewController: UIViewController? = nil) async {
        do {
            try await kit.showRewarded(adUnitID: adUnitID, from: viewController) { [weak self] reward in
                self?.lastReward = reward
            }
            lastError = nil
        } catch {
            lastError = error
        }
    }
}
#endif
