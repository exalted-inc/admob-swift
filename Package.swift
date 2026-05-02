// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "AdMobKit",
    platforms: [
        .iOS(.v13)
    ],
    products: [
        .library(
            name: "AdMobKit",
            targets: ["AdMobKit"]
        )
    ],
    dependencies: [
        .package(
            url: "https://github.com/googleads/swift-package-manager-google-mobile-ads.git",
            from: "13.3.0"
        ),
        .package(
            url: "https://github.com/googleads/swift-package-manager-google-user-messaging-platform.git",
            from: "3.0.0"
        )
    ],
    targets: [
        .target(
            name: "AdMobKit",
            dependencies: [
                .product(name: "GoogleMobileAds", package: "swift-package-manager-google-mobile-ads"),
                .product(name: "GoogleUserMessagingPlatform", package: "swift-package-manager-google-user-messaging-platform")
            ],
            swiftSettings: [
                .enableUpcomingFeature("ExistentialAny")
            ]
        ),
        .testTarget(
            name: "AdMobKitTests",
            dependencies: ["AdMobKit"]
        )
    ]
)
