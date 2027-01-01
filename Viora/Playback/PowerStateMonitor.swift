import Foundation
import IOKit.ps

/// Lightweight, stateless power-source check (no polling timers).
nonisolated enum PowerStateMonitor {
    /// Returns true when the Mac is running on battery power.
    static var isOnBattery: Bool {
        guard let snapshot = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let type = IOPSGetProvidingPowerSourceType(snapshot)?.takeRetainedValue() as String? else {
            return false
        }
        return type == kIOPSBatteryPowerValue
    }

    /// Returns true when the Mac is on battery power or macOS Low Power Mode is enabled.
    static var isConstrained: Bool {
        isOnBattery || ProcessInfo.processInfo.isLowPowerModeEnabled
    }
}
