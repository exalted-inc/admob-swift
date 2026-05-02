import Foundation
import Testing
@testable import AdMobKit

@Test
func loadingStateReportsDuplicateLoadRisk() {
    #expect(AdCacheState.loading.isLoading)
    #expect(!AdCacheState.idle.isLoading)
}

@Test
func readyStateExpiresAfterOneHour() {
    let loadedAt = Date(timeIntervalSince1970: 1_000)
    let state = AdCacheState.ready(loadedAt: loadedAt)

    #expect(!state.isExpired(now: loadedAt.addingTimeInterval(3_599)))
    #expect(state.isExpired(now: loadedAt.addingTimeInterval(3_600)))
}

@Test
func nonReadyStatesDoNotExpire() {
    let now = Date()

    #expect(!AdCacheState.idle.isExpired(now: now))
    #expect(!AdCacheState.loading.isExpired(now: now))
    #expect(!AdCacheState.failed(message: "No fill").isExpired(now: now))
    #expect(!AdCacheState.presenting.isExpired(now: now))
}
