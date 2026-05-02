import Foundation

#if canImport(GoogleMobileAds)
import GoogleMobileAds
#endif

public struct AdMobKitConfiguration: Sendable, Equatable {
    public enum ChildDirectedTreatment: Sendable, Equatable {
        case unspecified
        case enabled
        case disabled
    }

    public enum UnderAgeOfConsent: Sendable, Equatable {
        case unspecified
        case enabled
        case disabled
    }

    public enum MaxAdContentRating: String, Sendable, Equatable {
        case general = "G"
        case parentalGuidance = "PG"
        case teen = "T"
        case matureAudience = "MA"
    }

    public var testDeviceIdentifiers: [String]
    public var childDirectedTreatment: ChildDirectedTreatment
    public var underAgeOfConsent: UnderAgeOfConsent
    public var maxAdContentRating: MaxAdContentRating?

    public init(
        testDeviceIdentifiers: [String] = [],
        childDirectedTreatment: ChildDirectedTreatment = .unspecified,
        underAgeOfConsent: UnderAgeOfConsent = .unspecified,
        maxAdContentRating: MaxAdContentRating? = nil
    ) {
        self.testDeviceIdentifiers = testDeviceIdentifiers
        self.childDirectedTreatment = childDirectedTreatment
        self.underAgeOfConsent = underAgeOfConsent
        self.maxAdContentRating = maxAdContentRating
    }
}

public enum AdMobKitTestAdUnitID {
    public static let adaptiveBanner = "ca-app-pub-3940256099942544/2435281174"
    public static let fixedSizeBanner = "ca-app-pub-3940256099942544/2934735716"
    public static let interstitial = "ca-app-pub-3940256099942544/4411468910"
    public static let rewarded = "ca-app-pub-3940256099942544/1712485313"
}

#if canImport(GoogleMobileAds)
extension AdMobKitConfiguration.ChildDirectedTreatment {
    var googleValue: NSNumber? {
        switch self {
        case .unspecified:
            nil
        case .enabled:
            true
        case .disabled:
            false
        }
    }
}

extension AdMobKitConfiguration.UnderAgeOfConsent {
    var googleValue: NSNumber? {
        switch self {
        case .unspecified:
            nil
        case .enabled:
            true
        case .disabled:
            false
        }
    }
}

extension AdMobKitConfiguration {
    var googleAgeRestrictedTreatment: AgeRestrictedTreatment {
        if childDirectedTreatment == .enabled {
            return .child
        }
        if underAgeOfConsent == .enabled {
            return .teen
        }
        return .unspecified
    }
}

extension AdMobKitConfiguration.MaxAdContentRating {
    var googleValue: GADMaxAdContentRating {
        switch self {
        case .general:
            .general
        case .parentalGuidance:
            .parentalGuidance
        case .teen:
            .teen
        case .matureAudience:
            .matureAudience
        }
    }
}
#endif
