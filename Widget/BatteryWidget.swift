import SwiftUI
import WidgetKit
import BatteryCore
struct Entry: TimelineEntry { let date: Date; let readings: [BatteryReading] }
struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> Entry { Entry(date: Date(), readings: []) }
    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) { completion(read()) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) { let entry = read(); completion(Timeline(entries: [entry], policy: .after(Date().addingTimeInterval(900)))) }
    private func read() -> Entry { let data = UserDefaults(suiteName:"group.com.luisjose.applebatteryhub")?.data(forKey:"ledger.v1") ?? Data(); return Entry(date:Date(),readings:BatteryLedger.decode(data).readings) }
}
struct WidgetView: View {
    let entry: Entry
    @Environment(\.widgetFamily) var family
    var body: some View {
        VStack(alignment:.leading,spacing:8) {
            Text("Battery Hub").font(.headline)
            if entry.readings.isEmpty { Text("Abre la app para sincronizar").font(.caption).foregroundStyle(.secondary) }
            ForEach(Array(entry.readings.prefix(family == .systemSmall ? 2 : family == .systemMedium ? 3 : 6))) { d in
                HStack(spacing:6) { Image(systemName:d.kind.symbol); Text(d.name).lineLimit(1); Spacer(); if d.isStale(at:entry.date) { Image(systemName:"clock").foregroundStyle(.orange) }; Text("\(d.percent)%").monospacedDigit() }.font(.caption)
                ProgressView(value:Double(d.percent),total:100).tint(d.percent <= 20 ? .red : .green)
            }
            Spacer(minLength:0)
        }.containerBackground(for:.widget) { Color.clear }
    }
}
@main struct BatteryWidget: Widget {
    var body: some WidgetConfiguration { StaticConfiguration(kind:"BatteryHub",provider:Provider()) { WidgetView(entry:$0) }.configurationDisplayName("Battery Hub").description("Últimas baterías sincronizadas de tus dispositivos.").supportedFamilies([.systemSmall,.systemMedium,.systemLarge]) }
}
