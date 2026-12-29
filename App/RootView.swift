import SwiftUI
import BrimCore

/// Every position on screen, so the tanks can travel between Today and Trend.
struct Geometry {
    let size: CGSize
    private let side: CGFloat = 16

    var width: CGFloat { size.width - side * 2 }
    var button: CGRect { CGRect(x: side, y: size.height - 66, width: width, height: 58) }
    var tankHeight: CGFloat { min(440, size.height * 0.55) }

    func tank(_ measure: Measure) -> CGRect {
        let w = (width - 10) / 2
        return CGRect(x: side + (measure == .calories ? 0 : w + 10), y: 68, width: w, height: tankHeight)
    }

    var list: CGRect {
        let top = 68 + tankHeight + 8
        return CGRect(x: 0, y: top, width: size.width, height: max(0, button.minY - top - 6))
    }

    private var chartHeight: CGFloat { max(80, (size.height - 118 - 44 - 30 - 96 - 74) / 2) }

    func chart(_ measure: Measure) -> CGRect {
        let top: CGFloat = 138 + (measure == .calories ? 0 : chartHeight + 44)
        return CGRect(x: side, y: top, width: width, height: chartHeight)
    }

    func bar(_ measure: Measure, index: Int, count: Int, value: Int, scale: Int) -> CGRect {
        let area = chart(measure)
        let slot = area.width / CGFloat(count)
        let w = min(34, slot * 0.72)
        let h = max(value > 0 ? 8 : 3, area.height * CGFloat(value) / CGFloat(max(scale, 1)))
        return CGRect(x: area.minX + slot * CGFloat(index) + (slot - w) / 2, y: area.maxY - h, width: w, height: h)
    }
}

extension View {
    func place(_ rect: CGRect) -> some View {
        frame(width: rect.width, height: rect.height).position(x: rect.midX, y: rect.midY)
    }
}

struct RootView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.colorScheme) private var scheme

    @State private var day = Date()
    @State private var trend = false
    @State private var range = 7
    @State private var draft: Draft?
    @State private var settings = false
    @State private var added: Entry?

    private let travel = Animation.spring(response: 0.6, dampingFraction: 0.82)
    private let pour = Animation.spring(response: 0.95, dampingFraction: 0.62)
    private var calendar: Calendar { .current }
    private var isToday: Bool { calendar.isDate(day, inSameDayAs: model.now) }

    var body: some View {
        let theme = Theme.of(scheme)
        GeometryReader { geo in
            let layout = Geometry(size: geo.size)
            let days = model.data.days(range, endingAt: model.now)
            let selected = days.firstIndex { calendar.isDate($0.date, inSameDayAs: day) } ?? days.count - 1
            ZStack(alignment: .topLeading) {
                header(theme).place(CGRect(x: 16, y: 4, width: layout.width, height: 56))

                TrendView(layout: layout, days: days, selected: selected, today: model.now,
                          range: $range) { open($0) }
                    .opacity(trend ? 1 : 0)
                    .allowsHitTesting(trend)
                    .accessibilityHidden(!trend)

                tank(.calories, layout: layout, days: days, selected: selected)
                tank(.protein, layout: layout, days: days, selected: selected)

                EntryList(entries: model.data.entries(on: day), past: !isToday,
                          edit: { present(Draft(entry: $0)) },
                          delete: { id in withAnimation(pour) { model.delete(id) } })
                    .place(layout.list)
                    .opacity(trend ? 0 : 1)
                    .offset(y: trend ? 60 : 0)
                    .allowsHitTesting(!trend)
                    .accessibilityHidden(trend)

                if let added, draft == nil {
                    toast(added, theme: theme)
                        .position(x: geo.size.width / 2, y: layout.button.minY - 30)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }

                LogPanel(layout: layout, draft: $draft, dayTitle: isToday ? nil : title,
                         recents: model.data.recents(),
                         add: add, update: { e in withAnimation(pour) { model.update(e) } },
                         delete: { id in withAnimation(pour) { model.delete(id) } })
            }
        }
        .background(theme.background.ignoresSafeArea())
        .ignoresSafeArea(.keyboard)
        .foregroundStyle(theme.ink)
        .fontDesign(.rounded)
        .sensoryFeedback(.impact(weight: .medium), trigger: model.splash)
        .sensoryFeedback(.selection, trigger: trend)
        .sheet(isPresented: $settings) { SettingsView() }
        .alert("Brim", isPresented: Binding(get: { model.problem != nil }, set: { if !$0 { model.problem = nil } })) {
            Button("OK") {}
        } message: { Text(model.problem ?? "") }
        .task(id: added?.id) {
            guard added != nil else { return }
            try? await Task.sleep(for: .seconds(4))
            if !Task.isCancelled { withAnimation { added = nil } }
        }
        .onAppear {
            #if DEBUG
            let arguments = ProcessInfo.processInfo.arguments
            if arguments.contains("-trend") { trend = true }
            if arguments.contains("-log") { present(Draft()) }
            if arguments.contains("-demo") { return }
            #endif
            if model.data.goals.isEmpty, model.data.entries.isEmpty { settings = true }
        }
        .onChange(of: model.now) { old, new in
            // Past midnight, "today" moves on.
            if calendar.isDate(day, inSameDayAs: old), !calendar.isDate(old, inSameDayAs: new) { day = new }
        }
        .onOpenURL { url in
            guard url.host() == "log" else { return }
            settings = false
            day = Date()
            withAnimation(travel) { trend = false }
            present(Draft())
        }
    }

    private func tank(_ measure: Measure, layout: Geometry, days: [DayStat], selected: Int) -> some View {
        let shownDay = trend ? days[selected].date : day
        let value = measure.value(model.data.totals(on: shownDay))
        let goal = measure.goal(model.data.goal(on: shownDay))
        let rect = trend
            ? layout.bar(measure, index: selected, count: days.count, value: value,
                         scale: TrendView.scale(measure, days: days))
            : layout.tank(measure)
        return TankView(level: trend ? (value > 0 ? 1 : 0) : Measure.level(value: value, goal: goal),
                        measure: measure, value: value, goal: goal, compact: trend, splash: model.splash)
            .place(rect)
            .allowsHitTesting(!trend)
            .gesture(DragGesture(minimumDistance: 30).onEnded { drag in
                guard abs(drag.translation.width) > abs(drag.translation.height) else { return }
                step(drag.translation.width > 0 ? -1 : 1)
            })
    }

    private var title: String {
        if isToday { return "Today" }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: model.now),
           calendar.isDate(day, inSameDayAs: yesterday) { return "Yesterday" }
        return day.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
    }

    private func header(_ theme: Theme) -> some View {
        HStack(spacing: 8) {
            Text(trend ? "Trend" : title)
                .font(.system(size: 32, weight: .bold, design: .rounded))
                .contentTransition(.numericText())
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            if !trend {
                HStack(spacing: 0) {
                    arrow("chevron.left", "Previous day") { step(-1) }
                    if !isToday { arrow("chevron.right", "Next day") { step(1) } }
                }
                .foregroundStyle(theme.soft)
            }
            Spacer(minLength: 0)
            Button {
                if !trend, model.data.days(range, endingAt: model.now)
                    .contains(where: { calendar.isDate($0.date, inSameDayAs: day) }) == false {
                    day = model.now
                }
                added = nil
                withAnimation(travel) { trend.toggle() }
            } label: {
                Label(trend ? "Done" : "Trend", systemImage: trend ? "drop.fill" : "chart.bar.fill")
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 14).frame(height: 38)
                    .background(theme.track, in: Capsule())
            }
            Button { settings = true } label: {
                Image(systemName: "gearshape.fill")
                    .frame(width: 38, height: 38)
                    .background(theme.track, in: Circle())
            }
            .accessibilityLabel("Settings")
        }
        .buttonStyle(.plain)
    }

    private func arrow(_ icon: String, _ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { Image(systemName: icon).font(.headline).frame(width: 30, height: 38) }
            .accessibilityLabel(label)
    }

    private func step(_ days: Int) {
        guard let next = calendar.date(byAdding: .day, value: days, to: day),
              days < 0 || dayKey(next, calendar) <= dayKey(model.now, calendar) else { return }
        added = nil
        withAnimation(pour) { day = next }
    }

    /// Move the tanks onto the tapped column first, then let them grow out of it.
    private func open(_ date: Date) {
        day = date
        DispatchQueue.main.async { withAnimation(travel) { trend = false } }
    }

    private func present(_ new: Draft) {
        withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) { draft = new }
    }

    private func add(kcal: Int, protein: Int, name: String) {
        let clock = calendar.dateComponents([.hour, .minute, .second], from: Date())
        let date = isToday ? Date() : calendar.date(bySettingHour: clock.hour!, minute: clock.minute!,
                                                    second: clock.second!, of: day) ?? day
        let entry = Entry(date: date, kcal: kcal, protein: protein, name: name)
        // Let the sheet fold away before the tanks fill.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            withAnimation(pour) {
                model.add(entry)
                trend = false
                added = entry
            }
        }
    }

    private func toast(_ entry: Entry, theme: Theme) -> some View {
        HStack(spacing: 14) {
            Text(verbatim: "Added \(entry.kcal) kcal, \(entry.protein) g")
            Button("Undo") {
                withAnimation(pour) {
                    model.delete(entry.id)
                    added = nil
                }
            }
            .fontWeight(.bold)
        }
        .font(.subheadline)
        .padding(.horizontal, 18).frame(height: 44)
        .foregroundStyle(theme.background)
        .background(theme.ink, in: Capsule())
    }
}
