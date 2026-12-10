import Foundation

public struct WidgetPreferences: Codable, Equatable, Sendable {
    public enum Style: String, Codable, CaseIterable, Sendable { case circular, bar, minimal }
    public enum Accent: String, Codable, CaseIterable, Sendable { case green, blue, purple, pink, orange }
    public enum Background: String, Codable, CaseIterable, Sendable { case system, dark, light }
    public static let key = "widget.preferences.v1"
    public var style: Style = .circular
    public var accent: Accent = .green
    public var background: Background = .system
    public var visibleKinds: Set<DeviceKind> = Set(DeviceKind.allCases)
    public init() {}
    public static func decode(_ data: Data?) -> Self {
        guard let data, data.count <= 8192, let value = try? JSONDecoder().decode(Self.self, from: data) else { return Self() }
        return value
    }
    public func selected(_ readings: [BatteryReading], limit: Int) -> [BatteryReading] {
        let order = DeviceKind.allCases
        return Array(readings.filter { visibleKinds.contains($0.kind) }.sorted {
            let a = order.firstIndex(of: $0.kind) ?? 0
            let b = order.firstIndex(of: $1.kind) ?? 0
            if a != b { return a < b }
            return $0.id.uuidString < $1.id.uuidString
        }.prefix(max(0, limit)))
    }
}
