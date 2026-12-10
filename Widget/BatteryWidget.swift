import SwiftUI
import WidgetKit
import BatteryCore

struct Entry: TimelineEntry {
    let date: Date
    let readings: [BatteryReading]
}
struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> Entry { Entry(date: Date(), readings: []) }
    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) { completion(read()) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        completion(Timeline(entries: [read()], policy: .after(Date().addingTimeInterval(900))))
    }
    private func read() -> Entry {
        let data = UserDefaults(suiteName: "group.com.luisjose.applebatteryhub")?.data(forKey: "ledger.v1") ?? Data()
        return Entry(date: Date(), readings: BatteryLedger.decode(data).readings)
    }
}

struct WidgetView: View {
    let entry: Entry
    @Environment(\.widgetFamily) private var family
    private var columns: Int {
        switch family {
        case .systemSmall: return 1
        #if os(iOS)
        case .systemExtraLarge: return 3
        #endif
        default: return 2
        }
    }
    private var limit: Int {
        switch family {
        case .systemSmall: return 2
        case .systemMedium: return 4
        #if os(iOS)
        case .systemExtraLarge: return 12
        #endif
        default: return 6
        }
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("Battery Hub", systemImage: "bolt.circle.fill").font(.headline)
                Spacer(minLength: 2)
                if family != .systemSmall {
                    Text("\(entry.readings.count)").font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                }
            }
            if entry.readings.isEmpty {
                VStack(alignment: .leading, spacing: 5) {
                    Image(systemName: "battery.0percent").font(.title2).foregroundStyle(.secondary)
                    Text("Sin lecturas").font(.subheadline.weight(.medium))
                    Text("Abre la app para sincronizar.").font(.caption2).foregroundStyle(.secondary)
                }
                .frame(maxHeight: .infinity, alignment: .center)
            } else {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: columns), alignment: .leading, spacing: 8) {
                    ForEach(Array(entry.readings.prefix(limit))) { reading in
                        DeviceTile(reading: reading, date: entry.date)
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .containerBackground(.fill.tertiary, for: .widget)
    }
}

private struct DeviceTile: View {
    let reading: BatteryReading
    let date: Date
    private var stale: Bool { reading.isStale(at: date) }
    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 4) {
                Image(systemName: reading.kind.symbol).accessibilityHidden(true)
                Text(reading.name).lineLimit(1)
                Spacer(minLength: 0)
                if stale { Image(systemName: "clock").foregroundStyle(.orange).accessibilityLabel("Lectura antigua") }
                else if reading.charging == true { Image(systemName: "bolt.fill").foregroundStyle(.green).accessibilityLabel("Cargando") }
            }.font(.caption2)
            Text("\(reading.percent)%").font(.system(.headline, design: .rounded)).monospacedDigit()
            ProgressView(value: Double(reading.percent), total: 100)
                .tint(stale ? Color.secondary : reading.percent <= 20 ? Color.red : Color.green)
                .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
    }
}

@main struct BatteryWidget: Widget {
    private var families: [WidgetFamily] {
        #if os(iOS)
        return [.systemSmall, .systemMedium, .systemLarge, .systemExtraLarge]
        #else
        return [.systemSmall, .systemMedium, .systemLarge]
        #endif
    }
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "BatteryHub", provider: Provider()) { WidgetView(entry: $0) }
            .configurationDisplayName("Battery Hub")
            .description("Últimas baterías sincronizadas de tus dispositivos.")
            .supportedFamilies(families)
    }
}
