# AdMobKit

`AdMobKit` is a small Swift Package wrapper around Google AdMob for iOS apps. It centralizes SDK startup, UMP consent, ATT/IDFA messaging support, banners, interstitials, rewarded ads, graceful failures, and automatic preload of the next full-screen ad after one is consumed.

## Requirements

- iOS 13+
- Xcode 16+
- Swift 6+
- An AdMob app ID and ad unit IDs

## Installation

Add this package in Xcode:

```text
https://github.com/exalted-inc/admob-swift
```

`AdMobKit` depends on Google's official Swift Package Manager packages:

- `GoogleMobileAds`
- `GoogleUserMessagingPlatform`

Mediation adapters are not available through Google's Mobile Ads SPM package, so mediation setup is out of scope for v1.

## Host App Setup

Add your AdMob application ID and SKAdNetwork identifiers to your app target's `Info.plist`. Use Google's current SKAdNetwork list from the AdMob iOS setup guide.

```xml
<key>GADApplicationIdentifier</key>
<string>ca-app-pub-xxxxxxxxxxxxxxxx~yyyyyyyyyy</string>
```

For ATT/IDFA support, add `NSUserTrackingUsageDescription`:

```xml
<key>NSUserTrackingUsageDescription</key>
<string>This identifier will be used to deliver personalized ads to you.</string>
```

Create your GDPR, US state privacy, and IDFA messages in AdMob under Privacy & messaging. UMP only presents messages that are configured in AdMob.

## Basic Usage

```swift
import AdMobKit

@MainActor
func setupAds(from viewController: UIViewController) async {
    AdMobKit.shared.configure(
        AdMobKitConfiguration(
            testDeviceIdentifiers: [],
            childDirectedTreatment: .unspecified,
            underAgeOfConsent: .unspecified,
            maxAdContentRating: .teen
        )
    )

    do {
        try await AdMobKit.shared.gatherConsent(from: viewController)
        try await AdMobKit.shared.start()
        try await AdMobKit.shared.loadInterstitial(adUnitID: "YOUR_INTERSTITIAL_ID")
        try await AdMobKit.shared.loadRewarded(adUnitID: "YOUR_REWARDED_ID")
    } catch {
        // Continue gracefully without ads.
    }
}
```

## Interstitial

```swift
try await AdMobKit.shared.showInterstitial(
    adUnitID: "YOUR_INTERSTITIAL_ID",
    from: viewController
)
```

After the ad is dismissed, `AdMobKit` clears the consumed ad and automatically starts loading the next one for that ad unit. If that preload fails, it records the error and stops; it does not retry until your app explicitly calls `loadInterstitial` again.

## Rewarded

Rewarded ads must be an explicit opt-in experience. Show your own prompt or button before calling `showRewarded`.

```swift
try await AdMobKit.shared.showRewarded(
    adUnitID: "YOUR_REWARDED_ID",
    from: viewController
) { reward in
    // Grant the reward here.
}
```

Rewarded server-side verification custom data is supported:

```swift
try await AdMobKit.shared.loadRewarded(
    adUnitID: "YOUR_REWARDED_ID",
    ssvCustomData: "user-id-or-session-id"
)
```

## Banner

UIKit:

```swift
let banner = try AdMobKit.shared.makeBannerView(
    adUnitID: "YOUR_BANNER_ID",
    rootViewController: viewController,
    width: view.bounds.width
)
```

SwiftUI:

```swift
AdMobBannerView(
    adUnitID: "YOUR_BANNER_ID",
    width: 320,
    rootViewController: nil
)
```

## Test Ad Unit IDs

Use Google's test ad units while developing:

```swift
AdMobKitTestAdUnitID.adaptiveBanner
AdMobKitTestAdUnitID.interstitial
AdMobKitTestAdUnitID.rewarded
```

Replace all test IDs before publishing. Never click live ads during development.

## Compliance Checklist

- Request UMP consent information on every app launch.
- Only request ads after `gatherConsent` and `start` succeed.
- Configure COPPA and under-age-of-consent flags explicitly for your app.
- Provide a privacy options entry point when `isPrivacyOptionsRequired` is true.
- Use rewarded ads only after clear user opt-in.
- Show interstitial ads only at natural breaks in the app experience.
- Keep production ad unit IDs out of sample/debug builds where possible.

## References

- [AdMob iOS setup](https://developers.google.com/admob/ios/quick-start)
- [UMP consent setup](https://developers.google.com/admob/ios/privacy)
- [ATT/IDFA support](https://developers.google.com/admob/ios/privacy/idfa)
- [Enable test ads](https://developers.google.com/admob/ios/test-ads)
- [Interstitial ads](https://developers.google.com/admob/ios/interstitial)
- [Rewarded ads](https://developers.google.com/admob/ios/rewarded)
