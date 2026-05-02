import Foundation

enum AdCacheState: Equatable, Sendable {
    case idle
    case loading
    case ready(loadedAt: Date)
    case failed(message: String)
    case presenting

    var isLoading: Bool {
        if case .loading = self {
            return true
        }
        return false
    }

    func isExpired(now: Date, lifetime: TimeInterval = 3_600) -> Bool {
        guard case let .ready(loadedAt) = self else {
            return false
        }
        return now.timeIntervalSince(loadedAt) >= lifetime
    }
}
