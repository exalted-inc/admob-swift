import Testing
@testable import AdMobKit

@Test
func configurationDefaultsRequireExplicitComplianceChoices() {
    let configuration = AdMobKitConfiguration()

    #expect(configuration.testDeviceIdentifiers.isEmpty)
    #expect(configuration.childDirectedTreatment == .unspecified)
    #expect(configuration.underAgeOfConsent == .unspecified)
    #expect(configuration.maxAdContentRating == nil)
}

@Test
func googleTestAdUnitsArePublishedForDevelopmentOnly() {
    #expect(AdMobKitTestAdUnitID.adaptiveBanner == "ca-app-pub-3940256099942544/2435281174")
    #expect(AdMobKitTestAdUnitID.interstitial == "ca-app-pub-3940256099942544/4411468910")
    #expect(AdMobKitTestAdUnitID.rewarded == "ca-app-pub-3940256099942544/1712485313")
}
