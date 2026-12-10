import SwiftUI
import WidgetKit
import BatteryCore
#if os(macOS)
import AppKit
#endif

@main struct BatteryHubApp: App {
    @StateObject private var store = HubStore()
    var body: some Scene {
        WindowGroup { SettingsView(store: store) }
        #if os(macOS)
        MenuBarExtra {
            MenuPanel(store: store).frame(width: 290)
        } label: {
            let readings = store.preferences.selected(store.ledger.readings, limit: 4)
            if readings.isEmpty { Image(systemName: "battery.75percent") }
            else {
                HStack(spacing: 7) {
                    ForEach(readings) { d in
                        HStack(spacing: 2) {
                            Image(systemName: d.kind.symbol)
                            Text("\(d.percent)%\(d.isStale() ? "·" : "")").monospacedDigit()
                        }
                    }
                }
            }
        }.menuBarExtraStyle(.window)
        #endif
    }
}
private struct SettingsView: View {
    @ObservedObject var store: HubStore
    @Environment(\.scenePhase) private var phase
    var body: some View {
        Form {
            Section("Widget") {
                Picker("Indicador", selection: $store.preferences.style) {
                    Text("Circular").tag(WidgetPreferences.Style.circular)
                    Text("Barras").tag(WidgetPreferences.Style.bar)
                    Text("Minimalista").tag(WidgetPreferences.Style.minimal)
                }
                Picker("Color", selection: $store.preferences.accent) {
                    Text("Verde").tag(WidgetPreferences.Accent.green)
                    Text("Azul").tag(WidgetPreferences.Accent.blue)
                    Text("Morado").tag(WidgetPreferences.Accent.purple)
                    Text("Rosa").tag(WidgetPreferences.Accent.pink)
                    Text("Naranja").tag(WidgetPreferences.Accent.orange)
                }
                Picker("Fondo", selection: $store.preferences.background) {
                    Text("Sistema").tag(WidgetPreferences.Background.system)
                    Text("Oscuro").tag(WidgetPreferences.Background.dark)
                    Text("Claro").tag(WidgetPreferences.Background.light)
                }
                Text("Los tamaños se eligen en el selector de widgets del sistema. Los ajustes se aplican a los widgets de este dispositivo.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section("Dispositivos visibles") {
                ForEach(DeviceKind.allCases, id: \.self) { kind in
                    Toggle(isOn: Binding(get: { store.preferences.visibleKinds.contains(kind) },
                                         set: { enabled in
                        if enabled { store.preferences.visibleKinds.insert(kind) }
                        else { store.preferences.visibleKinds.remove(kind) }
                    })) { Label(kind.title, systemImage: kind.symbol) }
                    .disabled(kind == .airpods || kind == .caseAirpods)
                }
                Text("AirPods y estuche: lectura pendiente.").font(.caption).foregroundStyle(.secondary)
            }
            Section("Sincronización") {
                Label(store.cloudAvailable ? "iCloud disponible" : "Solo datos locales",
                      systemImage: store.cloudAvailable ? "icloud" : "icloud.slash")
                Button("Actualizar lecturas") { store.refresh() }
                Toggle("Avisos de batería", isOn: Binding(get: { store.alerts }, set: { enabled in
                    if enabled { Task { await store.requestAlerts() } }
                    else { store.alerts = false }
                }))
                Text("Los widgets muestran las últimas lecturas disponibles; un reloj indica datos antiguos. iOS y macOS deciden cuándo se actualizan.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Battery Hub")
        .task {
            while !Task.isCancelled {
                if phase == .active { store.refresh() }
                do { try await Task.sleep(for: .seconds(60)) } catch { break }
            }
        }
        .onChange(of: phase) { _, new in if new == .active { store.refresh() } }
    }
}
private extension DeviceKind {
    var title: String {
        switch self {
        case .phone: return "iPhone"
        case .tablet: return "iPad"
        case .mac: return "Mac"
        case .watch: return "Apple Watch"
        case .airpods: return "AirPods"
        case .caseAirpods: return "Estuche"
        }
    }
}
#if os(macOS)
private struct MenuPanel: View {
    @ObservedObject var store: HubStore
    var body: some View {
        VStack(spacing: 10) {
            let readings = store.preferences.selected(store.ledger.readings, limit: 8)
            if readings.isEmpty { Text("—").accessibilityLabel("Sin lecturas") }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 48))], spacing: 10) {
                ForEach(readings) { d in
                    VStack(spacing: 4) {
                        Image(systemName: d.kind.symbol)
                        Text("\(d.percent)%").monospacedDigit().font(.headline)
                        if d.isStale() { Image(systemName: "clock").font(.caption2).foregroundStyle(.secondary) }
                        else if d.charging == true { Image(systemName: "bolt.fill").font(.caption2).foregroundStyle(.green) }
                    }.accessibilityLabel("\(d.name), \(d.percent) por ciento\(d.isStale() ? ", lectura antigua" : "")")
                }
            }
            HStack {
                Button { store.refresh() } label: { Image(systemName: "arrow.clockwise") }
                    .accessibilityLabel("Actualizar")
                Spacer()
                Button("Salir") { NSApplication.shared.terminate(nil) }
            }
        }.padding(12).task { store.refresh() }
    }
}
#endif
