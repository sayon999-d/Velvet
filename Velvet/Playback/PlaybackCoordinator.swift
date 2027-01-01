import Foundation

/// Coordinates playback policy helpers (battery-aware quality caps and seeking) for `AppModel`.
@MainActor
@Observable
final class PlaybackCoordinator {
    let queueManager = QueueManager()

    /// Returns whether the battery-aware 1080p30 cap should apply to an auto-selected stream.
    func shouldApplyBatteryCap(qualityChosenByUser: Bool, batterySaverEnabled: Bool) -> Bool {
        !qualityChosenByUser && batterySaverEnabled && PowerStateMonitor.isConstrained
    }

    /// Caps auto-selected quality to at most 1080p when on battery or Low Power Mode.
    func effectiveQuality(for quality: VideoQuality, qualityChosenByUser: Bool, batterySaverEnabled: Bool) -> VideoQuality {
        if shouldApplyBatteryCap(qualityChosenByUser: qualityChosenByUser, batterySaverEnabled: batterySaverEnabled),
           (quality.maxHeight ?? .max) > 1080 {
            return .p1080
        }
        return quality
    }

    /// Returns the maximum frame rate (30 fps) when constrained on battery, else nil.
    func maxFPS(qualityChosenByUser: Bool, batterySaverEnabled: Bool) -> Double? {
        shouldApplyBatteryCap(qualityChosenByUser: qualityChosenByUser, batterySaverEnabled: batterySaverEnabled) ? 30 : nil
    }

    /// Seeks the active player directly to `seconds` without reloading the stream.
    func seek(player: MPVPlayer, to seconds: Double) {
        player.seek(to: seconds)
    }
}
