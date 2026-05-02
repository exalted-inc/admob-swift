import Foundation

public struct AdMobKitReward: Sendable, Equatable {
    public let type: String
    public let amount: Decimal

    public init(type: String, amount: Decimal) {
        self.type = type
        self.amount = amount
    }
}
