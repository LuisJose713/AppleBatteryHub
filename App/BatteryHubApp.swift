import SwiftUI
import BatteryCore

@main struct BatteryHubApp: App {
    @StateObject private var store = HubStore()
    var body: some Scene {
        WindowGroup { HubView(store: store) }
        #if os(macOS)
        MenuBarExtra("Battery Hub", systemImage: "battery.75percent") {
            HubView(store: store).frame(width: 340)
        }.menuBarExtraStyle(.window)
        #endif
    }
}

struct HubView: View {
    @ObservedObject var store: HubStore
    @Environment(\.scenePhase) private var phase
    @ScaledMetric(relativeTo: .body) private var minimumCardWidth = 270.0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                header
                HStack {
                    Label("Dispositivos", systemImage: "square.grid.2x2")
                        .font(.headline)
                    Spacer()
                    Text("\(store.ledger.readings.count)").font(.subheadline.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                if store.ledger.readings.isEmpty {
                    ContentUnavailableView("Sin lecturas", systemImage: "battery.0percent",
                        description: Text("Abre Battery Hub en tus dispositivos para registrar su batería."))
                } else {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: minimumCardWidth), spacing: 12)], spacing: 12) {
                        ForEach(store.ledger.readings) { BatteryRow(reading: $0) }
                    }
                }
                VStack(alignment: .leading, spacing: 12) {
                    if !store.localAvailable {
                        Label("Batería local no disponible", systemImage: "info.circle")
                    }
                    Label("AirPods: lectura aún no disponible.", systemImage: "airpods")
                    Divider()
                    Toggle("Avisos de batería", isOn: Binding(get: { store.alerts }, set: { enabled in
                        if enabled { Task { await store.requestAlerts() } }
                        else { store.alerts = false }
                    }))
                    Text("Actualización con la app activa. Las lecturas antiguas se identifican; no son datos en tiempo real.")
                        .font(.caption).foregroundStyle(.secondary)
                }
                .font(.subheadline)
                .padding(16)
                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 20))
            }
            .padding(20)
            .frame(maxWidth: 1080)
            .frame(maxWidth: .infinity)
        }
        .task {
            while !Task.isCancelled {
                if phase == .active { store.refresh() }
                do { try await Task.sleep(for: .seconds(60)) } catch { break }
            }
        }
        .onChange(of: phase) { _, new in if new == .active { store.refresh() } }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Battery Hub").font(.largeTitle.bold())
                    Text("La energía de tu ecosistema").font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer(minLength: 8)
                Button { store.refresh() } label: {
                    Image(systemName: "arrow.clockwise").font(.headline).padding(8)
                }.buttonStyle(.bordered).accessibilityLabel("Actualizar baterías")
            }
            Label(store.cloudAvailable ? "iCloud disponible" : "Solo datos locales",
                  systemImage: store.cloudAvailable ? "icloud" : "icloud.slash")
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
        }
    }
}

struct BatteryRow: View {
    let reading: BatteryReading
    private var tint: Color {
        reading.isStale() ? .secondary : reading.percent <= 20 ? .red : .green
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: reading.kind.symbol)
                    .font(.title2).frame(width: 42, height: 42)
                    .background(.quaternary, in: RoundedRectangle(cornerRadius: 12))
                    .accessibilityHidden(true)
                Spacer()
                if reading.charging == true {
                    Label("Cargando", systemImage: "bolt.fill").font(.caption).foregroundStyle(.green)
                }
            }
            Text(reading.name).font(.headline).lineLimit(2)
            HStack(alignment: .firstTextBaseline) {
                Text("\(reading.percent)%").font(.system(.largeTitle, design: .rounded).weight(.semibold))
                    .monospacedDigit()
                Spacer()
                if reading.isStale() {
                    Label("Antigua", systemImage: "clock").font(.caption).foregroundStyle(.orange)
                }
            }
            ProgressView(value: Double(reading.percent), total: 100).tint(tint)
                .accessibilityHidden(true)
            HStack(spacing: 4) {
                Text("Actualizada")
                Text(reading.observedAt, style: .relative)
            }.font(.caption).foregroundStyle(.secondary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 20))
        .accessibilityElement(children: .combine)
    }
}
