import XCTest
@testable import BatteryCore

final class WidgetPreferencesTests: XCTestCase {
    func testDefaultsAndRoundTrip() throws {
        var p = WidgetPreferences()
        XCTAssertEqual(p.style, .circular)
        XCTAssertEqual(p.visibleKinds, Set(DeviceKind.allCases))
        p.style = .minimal
        p.accent = .purple
        p.background = .dark
        p.visibleKinds = [.phone, .mac]
        XCTAssertEqual(WidgetPreferences.decode(try JSONEncoder().encode(p)), p)
        XCTAssertEqual(WidgetPreferences.decode(Data("invalid".utf8)), WidgetPreferences())
    }
    func testSelectionAndLimit() {
        let now = Date()
        let phone = BatteryReading(id: UUID(), name: "Phone", kind: .phone, percent: 80, charging: nil, observedAt: now)!
        let mac = BatteryReading(id: UUID(), name: "Mac", kind: .mac, percent: 70, charging: nil, observedAt: now)!
        let watch = BatteryReading(id: UUID(), name: "Watch", kind: .watch, percent: 50, charging: nil, observedAt: now)!
        var p = WidgetPreferences()
        p.visibleKinds = [.mac, .phone]
        XCTAssertEqual(p.selected([watch, mac, phone], limit: 4), [phone, mac])
        XCTAssertEqual(p.selected([mac, phone], limit: 1), [phone])
        XCTAssertTrue(p.selected([phone], limit: 0).isEmpty)
        p.visibleKinds = []
        XCTAssertTrue(p.selected([phone], limit: 4).isEmpty)
    }
}
