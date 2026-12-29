import SwiftUI
import WidgetKit
import CoreMotion
import BrimCore

@Observable @MainActor
final class AppModel {
    private(set) var data = LogData()
    private(set) var now = Date()
    /// Set when something lands in the tanks: drives the slosh and the haptic.
    private(set) var splash = Date.distantPast
    var problem: String?
    private var writable = true
    private var loadFailed = false
    private let file = Store.file

    init() {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-demo") {
            data = .demo
            writable = false
            return
        }
        #endif
        load()
    }

    private func load() {
        do {
            data = try file.load()
            writable = true
            loadFailed = false
        } catch {
            writable = false
            loadFailed = true
            problem = "Your log could not be read, so nothing will be saved. Close Brim and open it again."
        }
    }

    var colorScheme: ColorScheme { Store.isDark(data.appearance, at: now) ? .dark : .light }

    func refresh() {
        now = Date()
        if loadFailed { load() }
    }

    func add(_ entry: Entry) {
        data.entries.append(entry)
        splash = Date()
        persist()
    }

    func update(_ entry: Entry) {
        guard let index = data.entries.firstIndex(where: { $0.id == entry.id }) else { return }
        data.entries[index] = entry
        splash = Date()
        persist()
    }

    func delete(_ id: Entry.ID) {
        data.entries.removeAll { $0.id == id }
        splash = Date()
        persist()
    }

    func save(kcal: Int, protein: Int, appearance: Appearance) {
        data.setGoal(kcal: kcal, protein: protein, on: Date())
        data.appearance = appearance
        now = Date()
        persist()
    }

    private func persist() {
        guard writable else { return }
        do {
            try file.save(data)
            WidgetCenter.shared.reloadAllTimelines()
        } catch {
            problem = "That change was not saved: \(error.localizedDescription)"
        }
    }
}

/// Phone roll, so the liquid stays level. Read every frame, so deliberately not observable.
@MainActor
final class Tilt {
    static let shared = Tilt()
    private(set) var roll: CGFloat = 0
    private let motion = CMMotionManager()

    func start() {
        guard motion.isDeviceMotionAvailable, !motion.isDeviceMotionActive else { return }
        motion.deviceMotionUpdateInterval = 1 / 30
        motion.startDeviceMotionUpdates(to: .main) { [weak self] sample, _ in
            guard let self, let x = sample?.gravity.x else { return }
            MainActor.assumeIsolated { self.roll = self.roll * 0.85 + CGFloat(x) * 0.15 }
        }
    }

    func stop() {
        motion.stopDeviceMotionUpdates()
        roll = 0
    }
}

#if DEBUG
extension LogData {
    static var demo: LogData {
        var data = LogData()
        let foods = [("Skyr", 150, 25), ("Chicken rice", 620, 48), ("Burger", 780, 34),
                     ("Oats", 420, 22), ("Protein shake", 210, 40)]
        let calendar = Calendar.current
        for back in 0..<30 {
            let day = calendar.date(byAdding: .day, value: -back, to: Date())!
            let count = back == 0 ? 2 : 3 + back % 3
            for i in 0..<count {
                let food = foods[(i + back) % foods.count]
                data.entries.append(Entry(date: day.addingTimeInterval(Double(-i * 60)),
                                          kcal: food.1 + (back % 4) * 30, protein: food.2 + back % 5,
                                          name: food.0))
            }
        }
        data.goals = [LogData.defaultGoal]
        return data
    }
}
#endif
