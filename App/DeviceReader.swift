import Foundation
import BatteryCore
#if os(iOS)
import UIKit
#elseif os(macOS)
import IOKit.ps
#endif

@MainActor enum DeviceReader {
    static func read(id: UUID) -> BatteryReading? {
        #if os(iOS)
        let d = UIDevice.current; d.isBatteryMonitoringEnabled = true
        let level = d.batteryLevel
        guard level.isFinite, level >= 0, level <= 1 else { return nil }
        let kind: DeviceKind = d.userInterfaceIdiom == .pad ? .tablet : .phone
        let charging: Bool? = d.batteryState == .unknown ? nil : (d.batteryState == .charging || d.batteryState == .full)
        return BatteryReading(id: id, name: d.model, kind: kind, percent: Int((level * 100).rounded()), charging: charging)
        #elseif os(macOS)
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(), let sources = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] else { return nil }
        for source in sources {
            guard let desc = IOPSGetPowerSourceDescription(info, source)?.takeUnretainedValue() as? [String: Any], desc[kIOPSTypeKey as String] as? String == kIOPSInternalBatteryType as String,
                  let current = desc[kIOPSCurrentCapacityKey as String] as? NSNumber, let maximum = desc[kIOPSMaxCapacityKey as String] as? NSNumber, maximum.doubleValue > 0 else { continue }
            let pct = 100 * current.doubleValue / maximum.doubleValue
            guard pct.isFinite, pct >= 0, pct <= 100 else { continue }
            return BatteryReading(id: id, name: Host.current().localizedName ?? "Mac", kind: .mac, percent: Int(pct.rounded()), charging: (desc[kIOPSIsChargingKey as String] as? NSNumber)?.boolValue)
        }
        return nil
        #endif
    }
}
