import XCTest
@testable import BatteryCore
final class BatteryCoreTests: XCTestCase {
    let id = UUID(); let now = Date(timeIntervalSince1970: 10000)
    func reading(_ p: Int, _ delta: Double = 0, charging: Bool? = false, id: UUID? = nil) -> BatteryReading { BatteryReading(id: id ?? self.id, name: "Mac", kind: .mac, percent: p, charging: charging, observedAt: now.addingTimeInterval(delta))! }
    func testBounds() { XCTAssertNil(BatteryReading(id: id, name: "Mac", kind: .mac, percent: 101, charging: nil)); XCTAssertNil(BatteryReading(id: id, name: "", kind: .mac, percent: 1, charging: nil)); XCTAssertEqual(reading(0).percent, 0) }
    func testMergeNewest() { var l = BatteryLedger(); XCTAssertTrue(l.merge(reading(40), now: now)); XCTAssertFalse(l.merge(reading(50,-1), now: now)); XCTAssertTrue(l.merge(reading(30,1), now: now)); XCTAssertEqual(l.readings.first?.percent,30) }
    func testFuture() { var l = BatteryLedger(); XCTAssertFalse(l.merge(reading(40,301), now: now)) }
    func testStale() { XCTAssertFalse(reading(70).isStale(at: now.addingTimeInterval(1800))); XCTAssertTrue(reading(70).isStale(at: now.addingTimeInterval(1801))) }
    func testRoundTrip() throws { var l = BatteryLedger(); l.merge(reading(70), now: now); XCTAssertEqual(BatteryLedger.decode(try JSONEncoder().encode(l), now: now), l); XCTAssertTrue(BatteryLedger.decode(Data("bad".utf8)).readings.isEmpty) }
    func testAlerts() { XCTAssertEqual(BatteryAlert.crossing(from: reading(21), to: reading(20,1)), .low); XCTAssertEqual(BatteryAlert.crossing(from: reading(79), to: reading(80,1,charging:true)), .eighty); XCTAssertEqual(BatteryAlert.crossing(from: reading(99), to: reading(100,1,charging:true)), .full); XCTAssertNil(BatteryAlert.crossing(from: reading(20), to: reading(19,1))); XCTAssertNil(BatteryAlert.crossing(from: nil, to: reading(20))) }
    func testCap() { var l = BatteryLedger(); for i in 0..<40 { l.merge(reading(i,Double(i),id:UUID()),now:now) }; XCTAssertEqual(l.readings.count,32) }
}
