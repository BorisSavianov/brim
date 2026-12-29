import SwiftUI
import WidgetKit
import BrimCore

struct Snapshot: TimelineEntry {
    var date: Date
    var totals: Totals
    var goal: Goal
    var dark: Bool

    init(date: Date, data: LogData) {
        self.date = date
        totals = data.totals(on: date)
        goal = data.goal(on: date)
        dark = Store.isDark(data.appearance, at: date)
    }
}

struct Provider: TimelineProvider {
    private var data: LogData { (try? Store.file.load()) ?? LogData() }

    func placeholder(in context: Context) -> Snapshot { Snapshot(date: .now, data: LogData()) }

    func getSnapshot(in context: Context, completion: @escaping (Snapshot) -> Void) {
        completion(Snapshot(date: .now, data: data))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<Snapshot>) -> Void) {
        let now = Date()
        let data = data
        // Redraw at midnight (totals reset) and at the next sunrise or sunset.
        let midnight = Calendar.current.startOfDay(for: now.addingTimeInterval(86_400))
        let sun = Sun.nextChange(after: now)
        let dates = [now, sun, Sun.nextChange(after: sun.addingTimeInterval(60)), midnight].sorted()
        completion(Timeline(entries: dates.map { Snapshot(date: $0, data: data) }, policy: .atEnd))
    }
}

struct MiniTank: View {
    let measure: Measure
    let snapshot: Snapshot
    let theme: Theme

    var body: some View {
        let value = measure.value(snapshot.totals)
        let goal = measure.goal(snapshot.goal)
        let liquid = Liquid(level: Measure.level(value: value, goal: goal), phase: measure == .calories ? 0 : 2,
                            amplitude: 3)
        ZStack {
            theme.track
            label(value: value, color: theme.ink)
            liquid.fill(measure.gradient(value: value, goal: goal))
            label(value: value, color: .white).mask(liquid)
        }
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityElement()
        .accessibilityLabel("\(value) \(measure.unit), \(measure.status(value: value, goal: goal))")
    }

    private func label(value: Int, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: "\(value)")
                .font(.system(size: 30, weight: .heavy, design: .rounded).width(.compressed))
                .minimumScaleFactor(0.6)
                .lineLimit(1)
            Text(measure == .calories ? "kcal" : "protein")
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .lineLimit(1)
            Spacer(minLength: 0)
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .foregroundStyle(color)
    }
}

struct BrimWidgetView: View {
    let snapshot: Snapshot
    @Environment(\.widgetFamily) private var family

    var body: some View {
        let theme = Theme.of(snapshot.dark ? .dark : .light)
        HStack(spacing: 6) {
            MiniTank(measure: .calories, snapshot: snapshot, theme: theme)
            MiniTank(measure: .protein, snapshot: snapshot, theme: theme)
            if family == .systemMedium { side(theme) }
        }
        .containerBackground(theme.background, for: .widget)
        .widgetURL(URL(string: "brim://log"))
    }

    private func side(_ theme: Theme) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach([Measure.calories, .protein], id: \.self) { measure in
                Text(measure.status(value: measure.value(snapshot.totals), goal: measure.goal(snapshot.goal)))
                    .font(.system(.footnote, design: .rounded, weight: .semibold))
                    .foregroundStyle(theme.ink)
            }
            Spacer()
            Label("Log", systemImage: "plus")
                .font(.system(.subheadline, design: .rounded, weight: .bold))
                .foregroundStyle(theme.background)
                .frame(maxWidth: .infinity)
                .frame(height: 36)
                .background(theme.ink, in: Capsule())
        }
        .padding(.leading, 6)
        .frame(width: 104)
    }
}

@main
struct BrimWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "BrimToday", provider: Provider()) { BrimWidgetView(snapshot: $0) }
            .configurationDisplayName("Today")
            .description("Calories and protein so far.")
            .supportedFamilies([.systemSmall, .systemMedium])
    }
}
