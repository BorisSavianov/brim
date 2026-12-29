import SwiftUI
import BrimCore

/// One tank. The same view is the big tank on Today and the day's bar in Trend.
struct TankView: View, Animatable {
    var level: CGFloat
    let measure: Measure
    let value: Int
    let goal: Int
    let compact: Bool
    let splash: Date

    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var animatableData: CGFloat {
        get { level }
        set { level = newValue }
    }

    var body: some View {
        let theme = Theme.of(scheme)
        GeometryReader { geo in
            TimelineView(.animation(paused: reduceMotion)) { context in
                let time = context.date.timeIntervalSinceReferenceDate
                let age = max(0, context.date.timeIntervalSince(splash))
                let slosh = reduceMotion ? 0 : 4 + 14 * exp(-age * 1.6)
                let lean = reduceMotion || compact ? 0 : max(-28, min(28, -Tilt.shared.roll * geo.size.width * 0.5))
                let offset: CGFloat = measure == .calories ? 0 : 2
                let front = Liquid(level: level, phase: time * 2 + offset, amplitude: slosh, tilt: lean)

                ZStack {
                    theme.track
                    marks(size: geo.size, color: theme.ink)
                    Liquid(level: level, phase: -time * 1.3 + offset + 1.6, amplitude: slosh * 1.3, tilt: lean)
                        .fill(measure.gradient(value: value, goal: goal))
                        .opacity(0.45)
                    front.fill(measure.gradient(value: value, goal: goal))
                    // The same marks in white, cut to the liquid, so text stays readable at any level.
                    marks(size: geo.size, color: .white).mask(front)
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: compact ? 7 : 28, style: .continuous))
        .accessibilityElement()
        .accessibilityLabel("\(value) \(measure.unit), \(measure.status(value: value, goal: goal)), \(measure.goalLabel) \(goal)")
    }

    private func marks(size: CGSize, color: Color) -> some View {
        let labelHeight: CGFloat = 120
        let surface = size.height * (1 - level)
        let line = size.height * 0.2
        // The number rides inside the liquid, or floats just above it while the tank is too low to hold it,
        // and never sits on the goal line.
        let fits = surface + 18 + labelHeight + 8 <= size.height
        let labelTop = fits ? max(line + 14, surface + 18) : min(surface - labelHeight - 18, size.height - labelHeight - 12)
        return ZStack(alignment: .topLeading) {
            Path {
                $0.move(to: CGPoint(x: 14, y: line))
                $0.addLine(to: CGPoint(x: max(14, size.width - 14), y: line))
            }
            .stroke(color.opacity(0.55), style: StrokeStyle(lineWidth: 1.5, dash: [3, 5]))

            Text(verbatim: "\(measure.goalLabel) \(goal)")
                .font(.system(.footnote, design: .rounded, weight: .semibold))
                .offset(x: 16, y: line - 24)

            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: "\(value)")
                    .font(.system(size: 56, weight: .heavy, design: .rounded).width(.compressed))
                    .monospacedDigit()
                    .contentTransition(.numericText(value: Double(value)))
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                Text(measure.unit).font(.system(.headline, design: .rounded))
                Text(measure.status(value: value, goal: goal))
                    .font(.system(.subheadline, design: .rounded, weight: .medium))
                    .padding(.top, 3)
            }
            .padding(.horizontal, 16)
            .offset(y: labelTop)
        }
        .foregroundStyle(color)
        .frame(width: size.width, height: size.height, alignment: .topLeading)
        .opacity(compact ? 0 : 1)
    }
}
