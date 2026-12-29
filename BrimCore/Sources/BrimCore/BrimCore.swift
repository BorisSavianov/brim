import Foundation

public struct Entry: Codable, Identifiable, Hashable, Sendable {
    public var id: UUID
    public var date: Date
    public var kcal: Int
    public var protein: Int
    public var name: String

    public init(id: UUID = UUID(), date: Date, kcal: Int, protein: Int, name: String = "") {
        self.id = id
        self.date = date
        self.kcal = kcal
        self.protein = protein
        self.name = name
    }
}

public struct Goal: Codable, Hashable, Sendable {
    /// First day this goal applies, as yyyymmdd.
    public var from: Int
    public var kcal: Int
    public var protein: Int
}

public enum Appearance: String, Codable, CaseIterable, Sendable { case auto, light, dark }

public struct Totals: Equatable, Sendable {
    public var kcal: Int
    public var protein: Int
    public init(kcal: Int, protein: Int) {
        self.kcal = kcal
        self.protein = protein
    }
}

public func dayKey(_ date: Date, _ calendar: Calendar) -> Int {
    let c = calendar.dateComponents([.year, .month, .day], from: date)
    return c.year! * 10_000 + c.month! * 100 + c.day!
}

public struct DayStat: Identifiable, Equatable, Sendable {
    public var date: Date
    public var totals: Totals
    public var goal: Goal
    public var logged: Bool
    public var id: Date { date }
    public var onTarget: Bool { logged && totals.kcal <= goal.kcal && totals.protein >= goal.protein }
}

/// Averages over finished days that have at least one entry; today is still being eaten.
public struct Summary: Equatable, Sendable {
    public var loggedDays: Int
    public var averageKcal: Int?
    public var averageProtein: Int?
    public var onTarget: Int

    public init(days: [DayStat], today: Date, calendar: Calendar = .current) {
        let full = days.filter { $0.logged && dayKey($0.date, calendar) < dayKey(today, calendar) }
        loggedDays = full.count
        onTarget = full.filter(\.onTarget).count
        averageKcal = full.isEmpty ? nil : full.map(\.totals.kcal).reduce(0, +) / full.count
        averageProtein = full.isEmpty ? nil : full.map(\.totals.protein).reduce(0, +) / full.count
    }
}

public struct LogData: Codable, Equatable, Sendable {
    public var entries: [Entry] = []
    public var goals: [Goal] = []
    public var appearance: Appearance = .auto
    public init() {}

    public static let defaultGoal = Goal(from: 0, kcal: 2200, protein: 150)

    public func entries(on day: Date, calendar: Calendar = .current) -> [Entry] {
        entries.filter { calendar.isDate($0.date, inSameDayAs: day) }.sorted { $0.date > $1.date }
    }

    public func totals(on day: Date, calendar: Calendar = .current) -> Totals {
        entries(on: day, calendar: calendar).reduce(into: Totals(kcal: 0, protein: 0)) {
            $0.kcal += $1.kcal
            $0.protein += $1.protein
        }
    }

    public func goal(on day: Date, calendar: Calendar = .current) -> Goal {
        let key = dayKey(day, calendar)
        return goals.last { $0.from <= key } ?? goals.first ?? Self.defaultGoal
    }

    public mutating func setGoal(kcal: Int, protein: Int, on day: Date, calendar: Calendar = .current) {
        let key = dayKey(day, calendar)
        // Days already logged under the default keep it.
        if goals.isEmpty, entries.contains(where: { dayKey($0.date, calendar) < key }) {
            goals.append(Self.defaultGoal)
        }
        goals.removeAll { $0.from >= key }
        goals.append(Goal(from: key, kcal: kcal, protein: protein))
    }

    /// Distinct foods for one-tap logging, most recently eaten first.
    public func recents(limit: Int = 30) -> [Entry] {
        var seen = Set<String>()
        var result: [Entry] = []
        for entry in entries.sorted(by: { $0.date > $1.date }) where result.count < limit {
            let name = entry.name.trimmingCharacters(in: .whitespaces).lowercased()
            if seen.insert("\(name)|\(entry.kcal)|\(entry.protein)").inserted { result.append(entry) }
        }
        return result
    }

    /// The last `count` days ending at `today`, oldest first.
    public func days(_ count: Int, endingAt today: Date, calendar: Calendar = .current) -> [DayStat] {
        let byDay = Dictionary(grouping: entries) { dayKey($0.date, calendar) }
        let noon = calendar.date(bySettingHour: 12, minute: 0, second: 0, of: today)!
        return (0..<count).reversed().map { back in
            let date = calendar.date(byAdding: .day, value: -back, to: noon)!
            let found = byDay[dayKey(date, calendar)] ?? []
            let totals = Totals(kcal: found.reduce(0) { $0 + $1.kcal }, protein: found.reduce(0) { $0 + $1.protein })
            return DayStat(date: date, totals: totals, goal: goal(on: date, calendar: calendar), logged: !found.isEmpty)
        }
    }
}
