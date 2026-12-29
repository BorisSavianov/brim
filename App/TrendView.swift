import SwiftUI
import BrimCore

/// Charts behind the tanks. The selected day's column is left empty: the tanks are that column.
struct TrendView: View {
    let layout: Geometry
    let days: [DayStat]
    let selected: Int
    let today: Date
    @Binding var range: Int
    let open: (Date) -> Void

    @Environment(\.colorScheme) private var scheme

    static func scale(_ measure: Measure, days: [DayStat]) -> Int {
        let goal = days.last.map { measure.goal($0.goal) } ?? 1
        return max(goal * 5 / 4, days.map { measure.value($0.totals) }.max() ?? 0)
    }

    var body: some View {
        let theme = Theme.of(scheme)
        let summary = Summary(days: days, today: today)
        let low = layout.chart(.protein)
        ZStack(alignment: .topLeading) {
            Picker("Range", selection: $range.animation(.spring(response: 0.55, dampingFraction: 0.85))) {
                Text("7 days").tag(7)
                Text("30 days").tag(30)
            }
            .pickerStyle(.segmented)
            .place(CGRect(x: 16, y: 68, width: layout.width, height: 34))

            chart(.calories, title: "Calories", average: summary.averageKcal.map { "average \($0)" }, theme: theme)
            chart(.protein, title: "Protein", average: summary.averageProtein.map { "average \($0) g" }, theme: theme)

            ForEach(Array(days.enumerated()), id: \.element.id) { index, stat in
                let slot = layout.width / CGFloat(days.count)
                let x = 16 + slot * CGFloat(index)
                if range == 7 || index % 5 == 4 {
                    Text(stat.date, format: range == 7 ? .dateTime.weekday(.narrow) : .dateTime.day())
                        .font(.caption2.weight(index == selected ? .bold : .regular))
                        .foregroundStyle(index == selected ? theme.ink : theme.soft)
                        .fixedSize()
                        .position(x: x + slot / 2, y: low.maxY + 14)
                }
                // One tap target per column, spanning both charts.
                Button { open(stat.date) } label: { Color.clear.contentShape(Rectangle()) }
                    .place(CGRect(x: x, y: layout.chart(.calories).minY, width: slot,
                                  height: low.maxY + 22 - layout.chart(.calories).minY))
                    .accessibilityLabel("\(stat.date.formatted(date: .abbreviated, time: .omitted)), \(stat.totals.kcal) kcal, \(stat.totals.protein) grams protein")
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(summary.loggedDays == 0 ? "Averages appear after your first full day."
                     : "\(summary.onTarget) of \(summary.loggedDays) days on target")
                    .font(.headline)
                Text("Under the limit with protein reached. Tap a day to open it.")
                    .font(.caption)
                    .foregroundStyle(theme.soft)
            }
            .padding(.horizontal, 16)
            .frame(width: layout.width, height: 70, alignment: .leading)
            .background(theme.track, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .position(x: layout.size.width / 2, y: low.maxY + 64)
        }
    }

    @ViewBuilder
    private func chart(_ measure: Measure, title: String, average: String?, theme: Theme) -> some View {
        let area = layout.chart(measure)
        let scale = Self.scale(measure, days: days)
        let goal = days.last.map { measure.goal($0.goal) } ?? 0

        HStack {
            Text(title).font(.headline)
            Spacer()
            Text(average ?? "").font(.subheadline).foregroundStyle(theme.soft)
        }
        .place(CGRect(x: 16, y: area.minY - 30, width: layout.width, height: 24))

        ForEach(Array(days.enumerated()), id: \.element.id) { index, stat in
            if index != selected {
                let value = measure.value(stat.totals)
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(value > 0 ? AnyShapeStyle(measure.gradient(value: value, goal: measure.goal(stat.goal)))
                          : AnyShapeStyle(theme.track))
                    .opacity(value > 0 ? 0.6 : 1)
                    .place(layout.bar(measure, index: index, count: days.count, value: value, scale: scale))
            }
        }

        Path {
            let y = area.maxY - area.height * CGFloat(goal) / CGFloat(max(scale, 1))
            $0.move(to: CGPoint(x: area.minX, y: y))
            $0.addLine(to: CGPoint(x: area.maxX, y: y))
        }
        .stroke(theme.ink.opacity(0.5), style: StrokeStyle(lineWidth: 1.5, dash: [3, 5]))
    }
}
