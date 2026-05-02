#if os(iOS)
import GoogleMobileAds
import SwiftUI
import UIKit

public struct AdMobBannerView: UIViewRepresentable {
    public let adUnitID: String
    public let width: CGFloat
    public var rootViewController: UIViewController?

    public init(
        adUnitID: String,
        width: CGFloat,
        rootViewController: UIViewController? = nil
    ) {
        self.adUnitID = adUnitID
        self.width = width
        self.rootViewController = rootViewController
    }

    public func makeUIView(context: Context) -> BannerView {
        do {
            return try AdMobKit.shared.makeBannerView(
                adUnitID: adUnitID,
                rootViewController: rootViewController,
                width: width,
                delegate: context.coordinator
            )
        } catch {
            context.coordinator.lastError = error
            return BannerView()
        }
    }

    public func updateUIView(_ uiView: BannerView, context: Context) {
        guard uiView.adUnitID != adUnitID || uiView.adSize.size.width != width else {
            return
        }
        uiView.adUnitID = adUnitID
        uiView.rootViewController = rootViewController
        uiView.adSize = largeAnchoredAdaptiveBanner(width: width)
        uiView.load(Request())
    }

    public func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    public final class Coordinator: NSObject, BannerViewDelegate {
        public var lastError: (any Error)?

        public func bannerView(_ bannerView: BannerView, didFailToReceiveAdWithError error: any Error) {
            lastError = error
        }
    }
}
#endif
