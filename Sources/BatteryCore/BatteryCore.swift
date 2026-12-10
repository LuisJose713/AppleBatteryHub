import Foundation

public enum DeviceKind: String, Codable, CaseIterable, Sendable {
    case phone, tablet, mac, watch, airpods, caseAirpods
    public var symbol: String {
        switch self { case .phone: return "iphone"; case .tablet: return "ipad"; case .mac: return "laptopcomputer"; case .watch: return "applewatch"; case .airpods: return "airpods"; case .caseAirpods: return "airpods.chargingcase" }
    }
}
public struct BatteryReading: Codable, Identifiable, Equatable, Sendable {
    public let id: UUID
    public let name: String
    public let kind: DeviceKind
    public let percent: Int
    public let charging: Bool?
    public let observedAt: Date
    public init?(id: UUID, name: String, kind: DeviceKind, percent: Int, charging: Bool?, observedAt: Date = Date()) {
        guard (0...100).contains(percent), !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, name.count <= 100, observedAt.timeIntervalSince1970.isFinite else { return nil }
        self.id = id; self.name = name; self.kind = kind; self.percent = percent; self.charging = charging; self.observedAt = observedAt
    }
    public func isStale(at date: Date = Date()) -> Bool { date.timeIntervalSince(observedAt) > 1800 }
    public var valid: Bool { (0...100).contains(percent) && !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && name.count <= 100 && observedAt.timeIntervalSince1970.isFinite }
}
public struct BatteryLedger: Codable, Equatable, Sendable {
    public private(set) var readings: [BatteryReading] = []
    public init() {}
    @discardableResult public mutating func merge(_ reading: BatteryReading, now: Date = Date()) -> Bool {
        guard reading.valid, reading.observedAt <= now.addingTimeInterval(300) else { return false }
        if let i = readings.firstIndex(where: { $0.id == reading.id }) {
            guard reading.observedAt > readings[i].observedAt else { return false }
            readings[i] = reading
        } else { readings.append(reading) }
        readings.sort { $0.observedAt > $1.observedAt }
        readings = Array(readings.prefix(32)); return true
    }
    public static func decode(_ data: Data, now: Date = Date()) -> BatteryLedger {
        guard data.count <= 128_000, let raw = try? JSONDecoder().decode(Self.self, from: data) else { return Self() }
        var clean = Self(); for reading in raw.readings { clean.merge(reading, now: now) }; return clean
    }
}
public enum BatteryAlert: Equatable { case low, eighty, full
    public static func crossing(from old: BatteryReading?, to new: BatteryReading) -> BatteryAlert? {
        guard let old, old.id == new.id, old.observedAt < new.observedAt, !old.isStale(at: new.observedAt) else { return nil }
        if old.percent > 20 && new.percent <= 20 && new.charging != true { return .low }
        if new.charging == true && old.percent < 100 && new.percent == 100 { return .full }
        if new.charging == true && old.percent < 80 && new.percent >= 80 { return .eighty }
        return nil
    }
}
