import AdMobKit
import SwiftUI
import UIKit

@main
struct AdMobKitExampleApp: App {
    var body: some Scene {
        WindowGroup {
            ExampleContentView()
        }
    }
}

struct ExampleContentView: View {
    @StateObject private var interstitial = InterstitialAdModel(adUnitID: AdMobKitTestAdUnitID.interstitial)
    @StateObject private var rewarded = RewardedAdModel(adUnitID: AdMobKitTestAdUnitID.rewarded)
    @State private var setupError: String?
    @State private var rewardText = "No reward yet"

    var body: some View {
        VStack(spacing: 20) {
            Text("AdMobKit Example")
                .font(.title)

            AdMobBannerView(adUnitID: AdMobKitTestAdUnitID.adaptiveBanner, width: 320)
                .frame(width: 320, height: 50)

            Button("Show Interstitial") {
                Task {
                    guard let viewController = UIApplication.shared.adMobKitRootViewController else {
                        return
                    }
                    await interstitial.show(from: viewController)
                }
            }

            Button("Watch Rewarded Ad") {
                Task {
                    await rewarded.show(from: UIApplication.shared.adMobKitRootViewController)
                    if let reward = rewarded.lastReward {
                        rewardText = "Reward: \(reward.amount) \(reward.type)"
                    }
                }
            }

            Text(rewardText)

            if let setupError {
                Text(setupError)
                    .foregroundStyle(.red)
            }
        }
        .padding()
        .task {
            await setup()
        }
    }

    @MainActor
    private func setup() async {
        AdMobKit.shared.configure(AdMobKitConfiguration())
        do {
            try await AdMobKit.shared.gatherConsent(from: UIApplication.shared.adMobKitRootViewController)
            try await AdMobKit.shared.start()
            await interstitial.load()
            await rewarded.load()
        } catch {
            setupError = error.localizedDescription
        }
    }
}

private extension UIApplication {
    var adMobKitRootViewController: UIViewController? {
        connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first { $0.isKeyWindow }?
            .rootViewController
    }
}
