import Foundation

/// Owns navigation history stacks and back/forward state for `AppModel`.
@MainActor
@Observable
final class NavigationCoordinator {
    var backStack: [Route] = []
    var forwardStack: [Route] = []
    private(set) var historyRevision = 0
    @ObservationIgnored var applyingHistory = false

    /// Records `currentRoute` as a Back step before navigating away.
    func record(currentRoute here: Route) {
        guard !applyingHistory else { return }
        if backStack.last != here { backStack.append(here) }
        if backStack.count > 50 { backStack.removeFirst() }
        forwardStack.removeAll()
        historyRevision += 1
    }

    func canGoBack(currentRoute here: Route, hasShortsOverlay: Bool) -> Bool {
        _ = historyRevision
        return hasShortsOverlay || backStack.contains { $0 != here }
    }

    func canGoForward(hasShortsOverlay: Bool) -> Bool {
        !hasShortsOverlay && !forwardStack.isEmpty
    }

    /// Pops the next distinct Back route and pushes `here` onto `forwardStack`.
    func popBack(currentRoute here: Route) -> Route? {
        while let route = backStack.popLast() {
            guard route != here else { continue }
            forwardStack.append(here)
            historyRevision += 1
            return route
        }
        historyRevision += 1
        return nil
    }

    /// Pops the next Forward route and pushes `here` onto `backStack`.
    func popForward(currentRoute here: Route) -> Route? {
        guard let route = forwardStack.popLast() else { return nil }
        backStack.append(here)
        historyRevision += 1
        return route
    }

    func withApplyingHistory(_ body: () -> Void) {
        applyingHistory = true
        defer { applyingHistory = false }
        body()
    }
}
