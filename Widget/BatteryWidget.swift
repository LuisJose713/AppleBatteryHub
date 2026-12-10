import SwiftUI
import WidgetKit
import BatteryCore

struct Entry: TimelineEntry {
    let date: Date
    let readings: [BatteryReading]
    let preferences: WidgetPreferences
}
struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> Entry {
        Entry(date: Date(), readings: [], preferences: .init())
    }
    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) { completion(read()) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        let entry = read()
        completion(Timeline(entries: [entry], policy: .after(entry.date.addingTimeInterval(900))))
    }
    private func read() -> Entry {
        let shared = UserDefaults(suiteName: "group.com.luisjose.applebatteryhub")
        let data = shared?.data(forKey: "ledger.v1") ?? Data()
        return Entry(date: Date(), readings: BatteryLedger.decode(data).readings,
                     preferences: .decode(shared?.data(forKey: WidgetPreferences.key)))
    }
}

struct WidgetView: View {
    let entry: Entry
    @Environment(\.widgetFamily) private var family
    private var capacity: Int {
        switch family {
        case .systemSmall, .systemMedium: return 4
        #if os(iOS)
        case .accessoryCircular, .accessoryInline: return 1
        case .accessoryRectangular: return 3
        case .systemExtraLarge: return 12
        #endif
        default: return 8
        }
    }
    private var readings: [BatteryReading] { entry.preferences.selected(entry.readings, limit: capacity) }
    private var columns: Int {
        switch family {
        case .systemSmall: return readings.count <= 1 ? 1 : 2
        case .systemMedium: return max(1, readings.count)
        #if os(iOS)
        case .systemExtraLarge: return min(6, max(1, readings.count))
        #endif
        default: return min(4, max(1, readings.count))
        }
    }
    private var foreground: Color {
        switch entry.preferences.background {
        case .system: return .primary
        case .dark: return .white
        case .light: return .black
        }
    }
    private var background: Color {
        switch entry.preferences.background {
        case .system: return .clear
        case .dark: return Color(red: 0.055, green: 0.075, blue: 0.12)
        case .light: return Color(red: 0.95, green: 0.96, blue: 0.98)
        }
    }
    @ViewBuilder var body: some View {
        #if os(iOS)
        switch family {
        case .accessoryInline:
            if let d = readings.first {
                Label("\(d.percent)%\(d.isStale(at: entry.date) ? " ·" : "")", systemImage: d.kind.symbol)
                    .accessibilityLabel("\(d.name), \(d.percent) por ciento\(d.isStale(at: entry.date) ? ", lectura antigua" : "")")
            } else { Label("—", systemImage: "battery.0percent") }
        case .accessoryCircular:
            if let d = readings.first {
                Gauge(value: Double(d.percent), in: 0...100) {
                    Image(systemName: d.isStale(at: entry.date) ? "clock" : d.kind.symbol)
                } currentValueLabel: { Text("\(d.percent)%").font(.caption2) }
                    .gaugeStyle(.accessoryCircular)
                    .accessibilityLabel("\(d.name), \(d.percent) por ciento\(d.isStale(at: entry.date) ? ", lectura antigua" : "")")
                    .containerBackground(.clear, for: .widget)
            } else {
                Image(systemName: "battery.0percent").containerBackground(.clear, for: .widget)
            }
        case .accessoryRectangular:
            HStack(spacing: 7) {
                if readings.isEmpty { Label("—", systemImage: "battery.0percent") }
                ForEach(readings) { d in
                    VStack(spacing: 2) {
                        Image(systemName: d.isStale(at: entry.date) ? "clock" : d.kind.symbol)
                        Text("\(d.percent)%").monospacedDigit()
                    }.font(.caption2)
                    .accessibilityLabel("\(d.name), \(d.percent) por ciento\(d.isStale(at: entry.date) ? ", lectura antigua" : "")")
                }
            }.containerBackground(.clear, for: .widget)
        default: desktopGrid
        }
        #else
        desktopGrid
        #endif
    }
    private var desktopGrid: some View {
        GeometryReader { geometry in
            let rows = max(1, (readings.count + columns - 1) / columns)
            let tileWidth = max(1, (geometry.size.width - CGFloat(columns - 1) * 6) / CGFloat(columns))
            let tileHeight = max(1, (geometry.size.height - CGFloat(rows - 1) * 6) / CGFloat(rows))
            if readings.isEmpty {
                VStack(spacing: 4) {
                    Image(systemName: "battery.0percent").font(.title2)
                    Text("—").font(.caption)
                }.frame(maxWidth: .infinity, maxHeight: .infinity)
                    .accessibilityLabel("Sin lecturas de los dispositivos seleccionados")
            } else {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: columns), spacing: 6) {
                    ForEach(readings) { reading in
                        DeviceTile(reading: reading, date: entry.date, preferences: entry.preferences,
                                   size: min(tileWidth, tileHeight))
                            .frame(height: tileHeight)
                    }
                }.frame(maxHeight: .infinity, alignment: .center)
            }
        }
        .foregroundStyle(foreground)
        .containerBackground(for: .widget) {
            if entry.preferences.background == .system { Rectangle().fill(.fill.tertiary) }
            else { background }
        }
    }
}

private struct DeviceTile: View {
    let reading: BatteryReading
    let date: Date
    let preferences: WidgetPreferences
    let size: CGFloat
    private var stale: Bool { reading.isStale(at: date) }
    private var accent: Color {
        if stale { return .gray }
        if reading.percent <= 20 { return .red }
        switch preferences.accent {
        case .green: return .green
        case .blue: return .blue
        case .purple: return .purple
        case .pink: return .pink
        case .orange: return .orange
        }
    }
    private var diameter: CGFloat { max(14, min(66, size * 0.62)) }
    private var symbol: some View {
        Image(systemName: reading.kind.symbol)
            .font(.system(size: max(10, diameter * 0.44), weight: .medium))
            .overlay(alignment: .topTrailing) {
                if stale || reading.charging == true {
                    Image(systemName: stale ? "clock.fill" : "bolt.fill")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(accent)
                        .offset(x: 5, y: -4)
                }
            }
    }
    var body: some View {
        VStack(spacing: 3) {
            if preferences.style == .circular {
                ZStack {
                    Circle().stroke(accent.opacity(0.18), lineWidth: max(2, diameter * 0.09))
                    Circle().trim(from: 0, to: CGFloat(reading.percent) / 100)
                        .stroke(accent, style: StrokeStyle(lineWidth: max(2, diameter * 0.09), lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    symbol
                }.frame(width: diameter, height: diameter)
            } else { symbol }
            Text("\(reading.percent)%")
                .font(.system(size: max(10, min(24, size * 0.24)), weight: .semibold, design: .rounded))
                .monospacedDigit().lineLimit(1).minimumScaleFactor(0.65)
            if preferences.style == .bar {
                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule().fill(accent.opacity(0.18))
                        Capsule().fill(accent).frame(width: proxy.size.width * CGFloat(reading.percent) / 100)
                    }
                }.frame(height: 3).padding(.horizontal, 4)
            }
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(reading.name), \(reading.percent) por ciento\(stale ? ", lectura antigua" : reading.charging == true ? ", cargando" : "")")
    }
}

@main struct BatteryWidget: Widget {
    private var families: [WidgetFamily] {
        #if os(iOS)
        return [.systemSmall, .systemMedium, .systemLarge, .systemExtraLarge, .accessoryInline, .accessoryCircular, .accessoryRectangular]
        #else
        return [.systemSmall, .systemMedium, .systemLarge]
        #endif
    }
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "BatteryHub", provider: Provider()) { WidgetView(entry: $0) }
            .configurationDisplayName("Battery Hub")
            .description("Iconos y porcentajes de tus baterías sincronizadas.")
            .supportedFamilies(families)
    }
}
