import Foundation
import SwiftUI
import WidgetKit
import UserNotifications
import BatteryCore
#if os(iOS)
import WatchConnectivity
#endif

@MainActor final class HubStore: NSObject, ObservableObject {
    static let group = "group.com.luisjose.applebatteryhub"
    static let cacheKey = "ledger.v1"
    private let cloud = NSUbiquitousKeyValueStore.default
    private let defaults = UserDefaults.standard
    private let shared = UserDefaults(suiteName: HubStore.group)
    private let prefix = "reading.v1."
    private let id: UUID
    private var observer: NSObjectProtocol?
    @Published private(set) var ledger = BatteryLedger()
    @Published private(set) var localAvailable = false
    @Published private(set) var cloudAvailable = false
    @Published var preferences = WidgetPreferences() {
        didSet {
            if let data = try? JSONEncoder().encode(preferences) {
                shared?.set(data, forKey: WidgetPreferences.key)
                WidgetCenter.shared.reloadTimelines(ofKind: "BatteryHub")
            }
        }
    }
    @Published var alerts = false { didSet { defaults.set(alerts, forKey: "alerts") } }
    override init() {
        if let value = UserDefaults.standard.string(forKey: "deviceID"), let uuid = UUID(uuidString: value) { id = uuid }
        else { let uuid = UUID(); id = uuid; UserDefaults.standard.set(uuid.uuidString, forKey: "deviceID") }
        super.init()
        preferences = .decode(shared?.data(forKey: WidgetPreferences.key))
        alerts = defaults.bool(forKey: "alerts")
        if let data = shared?.data(forKey: Self.cacheKey) { ledger = BatteryLedger.decode(data) }
        observer = NotificationCenter.default.addObserver(forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification, object: cloud, queue: .main) { [weak self] _ in Task { @MainActor in self?.importCloud() } }
        #if os(iOS)
        if WCSession.isSupported() { WCSession.default.delegate = self; WCSession.default.activate() }
        #endif
        refresh()
    }
    func requestAlerts() async {
        alerts = (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert,.sound])) ?? false
    }
    func refresh() {
        cloudAvailable = FileManager.default.ubiquityIdentityToken != nil
        if cloudAvailable { _ = cloud.synchronize(); importCloud() }
        if let reading = DeviceReader.read(id: id) { localAvailable = true; accept(reading, publish: true) }
        else { localAvailable = false }
    }
    private func importCloud() {
        guard FileManager.default.ubiquityIdentityToken != nil else { return }
        var changed = false
        for (key,value) in cloud.dictionaryRepresentation where key.hasPrefix(prefix) {
            guard let data = value as? Data, data.count <= 8192, let reading = try? JSONDecoder().decode(BatteryReading.self, from: data), key == prefix + reading.id.uuidString else { continue }
            if reading.id == id { continue }
            if ledger.merge(reading) { changed = true }
        }
        if changed { persist() }
    }
    private func accept(_ reading: BatteryReading, publish: Bool) {
        let previous = ledger.readings.first { $0.id == reading.id }
        guard ledger.merge(reading) else { return }
        if publish && FileManager.default.ubiquityIdentityToken != nil, let data = try? JSONEncoder().encode(reading) { cloud.set(data, forKey: prefix + reading.id.uuidString); _ = cloud.synchronize() }
        if alerts, let event = BatteryAlert.crossing(from: previous, to: reading) {
            let content = UNMutableNotificationContent(); content.title = reading.name
            switch event { case .low: content.body = "Batería baja: \(reading.percent)%"; case .eighty: content.body = "Carga al 80% o más"; case .full: content.body = "Carga completa" }
            UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil))
        }
        persist()
    }
    private func persist() { if let data = try? JSONEncoder().encode(ledger) { shared?.set(data, forKey: Self.cacheKey); WidgetCenter.shared.reloadAllTimelines() } }
}
#if os(iOS)
extension HubStore: WCSessionDelegate {
    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {}
    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}
    nonisolated func sessionDidDeactivate(_ session: WCSession) { session.activate() }
    nonisolated func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        guard let data = applicationContext["battery"] as? Data, data.count <= 8192, let reading = try? JSONDecoder().decode(BatteryReading.self, from: data), reading.kind == .watch else { return }
        Task { @MainActor in self.accept(reading, publish: true) }
    }
}
#endif
