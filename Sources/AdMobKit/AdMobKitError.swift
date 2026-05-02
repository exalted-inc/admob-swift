import Foundation

public enum AdMobKitError: LocalizedError, Sendable, Equatable {
    case notConfigured
    case consentRequired
    case sdkNotStarted
    case adNotReady(adUnitID: String)
    case duplicateLoadInProgress(adUnitID: String)
    case invalidAdUnitID

    public var errorDescription: String? {
        switch self {
        case .notConfigured:
            "AdMobKit must be configured before use."
        case .consentRequired:
            "Consent has not been gathered, or ads cannot be requested for the current consent state."
        case .sdkNotStarted:
            "The Google Mobile Ads SDK has not been started."
        case let .adNotReady(adUnitID):
            "The ad is not ready for ad unit \(adUnitID)."
        case let .duplicateLoadInProgress(adUnitID):
            "An ad load is already in progress for ad unit \(adUnitID)."
        case .invalidAdUnitID:
            "The ad unit ID cannot be empty."
        }
    }
}
