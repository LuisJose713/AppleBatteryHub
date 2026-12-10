import SwiftUI
import BatteryCore

@main struct BatteryHubApp: App {
    @StateObject private var store = HubStore()
    var body: some Scene {
        WindowGroup { HubView(store: store) }
        #if os(macOS)
        MenuBarExtra("Battery Hub", systemImage: "battery.75percent") { HubView(store: store).frame(width: 340) }.menuBarExtraStyle(.window)
        #endif
    }
}
struct HubView: View {
    @ObservedObject var store: HubStore
    @Environment(\.scenePhase) private var phase
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack { VStack(alignment:.leading) { Text("Battery Hub").font(.largeTitle.bold()); Text("Tu ecosistema, en un lugar").foregroundStyle(.secondary) }; Spacer(); Button { store.refresh() } label: { Image(systemName:"arrow.clockwise") }.accessibilityLabel("Actualizar") }
                HStack { Label(store.cloudAvailable ? "iCloud disponible" : "Solo datos locales", systemImage: store.cloudAvailable ? "icloud" : "icloud.slash"); Spacer() }.font(.caption).foregroundStyle(.secondary)
                if store.ledger.readings.isEmpty { ContentUnavailableView("Sin lecturas", systemImage: "battery.0percent", description: Text("Abre Battery Hub en tus dispositivos para registrar su batería.")) }
                ForEach(store.ledger.readings) { reading in BatteryRow(reading: reading) }
                if !store.localAvailable { Text("La batería de este dispositivo no está disponible.").font(.caption).foregroundStyle(.secondary) }
                Label("AirPods: lectura no disponible en esta versión.", systemImage:"airpods").font(.footnote).foregroundStyle(.secondary)
                Toggle("Avisos de batería", isOn: Binding(get: { store.alerts }, set: { enabled in if enabled { Task { await store.requestAlerts() } } else { store.alerts = false } }))
                Text("Los datos se actualizan cuando la app está activa. Las lecturas antiguas se identifican; no son tiempo real.").font(.caption).foregroundStyle(.secondary)
            }.padding(24)
        }.task { while !Task.isCancelled { if phase == .active { store.refresh() }; do { try await Task.sleep(for: .seconds(60)) } catch { break } } }.onChange(of: phase) { _, new in if new == .active { store.refresh() } }
    }
}
struct BatteryRow: View {
    let reading: BatteryReading
    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: reading.kind.symbol).font(.title2).frame(width: 40)
            VStack(alignment:.leading,spacing:8) {
                HStack { Text(reading.name).font(.headline).lineLimit(1); Spacer(); if reading.charging == true { Image(systemName:"bolt.fill").foregroundStyle(.green) }; Text("\(reading.percent)%").monospacedDigit().font(.headline) }
                ProgressView(value: Double(reading.percent), total: 100).tint(reading.percent <= 20 ? .red : .green)
                HStack { if reading.isStale() { Text("Lectura antigua").foregroundStyle(.orange) }; Text(reading.observedAt, style:.relative).foregroundStyle(.secondary) }.font(.caption)
            }
        }.padding(15).background(Color.secondary.opacity(0.10), in: RoundedRectangle(cornerRadius: 16))
    }
}
