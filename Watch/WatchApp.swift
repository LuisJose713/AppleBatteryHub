import SwiftUI
import WatchKit
import WatchConnectivity
import BatteryCore
@MainActor final class WatchStore: NSObject, ObservableObject {
    @Published var reading: BatteryReading?
    @Published var sent = false
    private let id: UUID
    override init() {
        let defaults = UserDefaults.standard
        if let s = defaults.string(forKey:"deviceID"), let uuid = UUID(uuidString:s) { id = uuid } else { let uuid = UUID(); id = uuid; defaults.set(uuid.uuidString,forKey:"deviceID") }
        super.init(); WKInterfaceDevice.current().isBatteryMonitoringEnabled = true
        if WCSession.isSupported() { WCSession.default.delegate = self; WCSession.default.activate() }
    }
    func refresh() {
        let d = WKInterfaceDevice.current(); let level = d.batteryLevel
        guard level.isFinite, level >= 0, level <= 1 else { reading = nil; return }
        reading = BatteryReading(id:id,name:"Apple Watch",kind:.watch,percent:Int((level*100).rounded()),charging:d.batteryState == .unknown ? nil : (d.batteryState == .charging || d.batteryState == .full))
        sent = false
        if let reading, WCSession.default.activationState == .activated, let data = try? JSONEncoder().encode(reading) { do { try WCSession.default.updateApplicationContext(["battery":data]); sent = true } catch {} }
    }
}
extension WatchStore: WCSessionDelegate {
    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) { Task { @MainActor in self.refresh() } }
}
@main struct WatchHubApp: App {
    @StateObject private var store = WatchStore()
    var body: some Scene { WindowGroup { VStack(spacing:8) { Image(systemName:"battery.75percent").font(.title); Text(store.reading.map { "\($0.percent)%" } ?? "—").font(.largeTitle.monospacedDigit()); Text(store.sent ? "En cola para iPhone" : "Sin envío confirmado").font(.caption2); Button("Actualizar") { store.refresh() } }.task { store.refresh() } } }
}
