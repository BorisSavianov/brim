import Foundation
import Testing
@testable import BrimCore

private let cal: Calendar = {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "Europe/Sofia")!
    return c
}()

private func at(_ day: Int, _ hour: Int = 12, _ minute: Int = 0, month: Int = 12) -> Date {
    cal.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour, minute: minute))!
}

private func food(_ day: Int, _ kcal: Int, _ protein: Int, _ name: String = "", hour: Int = 12) -> Entry {
    Entry(date: at(day, hour), kcal: kcal, protein: protein, name: name)
}

private func log(_ entries: [Entry]) -> LogData {
    var data = LogData()
    data.entries = entries
    return data
}

@Test func totalsCountOnlyThatDay() {
    let data = log([food(29, 600, 40, hour: 0), food(29, 150, 25, hour: 23), food(28, 999, 9)])
    #expect(data.totals(on: at(29), calendar: cal) == Totals(kcal: 750, protein: 65))
    #expect(data.entries(on: at(29), calendar: cal).map(\.kcal) == [150, 600])
}

@Test func goalInForceOnThatDayIsUsed() {
    var data = LogData()
    data.setGoal(kcal: 2000, protein: 140, on: at(20), calendar: cal)
    data.setGoal(kcal: 2500, protein: 160, on: at(27), calendar: cal)
    #expect(data.goal(on: at(10), calendar: cal).kcal == 2000)
    #expect(data.goal(on: at(26), calendar: cal).kcal == 2000)
    #expect(data.goal(on: at(29), calendar: cal).kcal == 2500)
}

@Test func changingAGoalTwiceInOneDayKeepsOne() {
    var data = LogData()
    data.setGoal(kcal: 2000, protein: 140, on: at(29), calendar: cal)
    data.setGoal(kcal: 2100, protein: 150, on: at(29, 20), calendar: cal)
    #expect(data.goals.count == 1)
    #expect(data.goal(on: at(29), calendar: cal).kcal == 2100)
}

@Test func firstGoalChangeDoesNotRewriteEarlierDays() {
    var data = log([food(27, 600, 40)])
    data.setGoal(kcal: 1800, protein: 120, on: at(29), calendar: cal)
    #expect(data.goal(on: at(27), calendar: cal).kcal == LogData.defaultGoal.kcal)
    #expect(data.goal(on: at(29), calendar: cal).kcal == 1800)
}

@Test func recentsAreDistinctNewestFirst() {
    let data = log([
        food(26, 150, 25, "Skyr"), food(27, 620, 48, "Chicken rice"),
        food(28, 150, 25, "skyr "), food(28, 80, 3, "", hour: 8),
    ])
    #expect(data.recents().map(\.kcal) == [150, 80, 620])
    #expect(data.recents(limit: 2).count == 2)
}

@Test func summaryIgnoresTodayAndDaysWithNothingLogged() {
    let data = log([food(26, 2000, 160), food(27, 2600, 100), food(29, 100, 1)])
    let days = data.days(7, endingAt: at(29), calendar: cal)
    #expect(days.count == 7)
    #expect(days.last?.totals.kcal == 100)
    let summary = Summary(days: days, today: at(29), calendar: cal)
    #expect(summary.loggedDays == 2)
    #expect(summary.averageKcal == 2300)
    #expect(summary.averageProtein == 130)
    #expect(summary.onTarget == 1)
}

@Test func summaryWithoutAFullDayHasNoAverages() {
    let data = log([food(29, 100, 1)])
    let summary = Summary(days: data.days(7, endingAt: at(29), calendar: cal), today: at(29), calendar: cal)
    #expect(summary.averageKcal == nil)
    #expect(summary.averageProtein == nil)
}

private func near(_ a: Date, _ b: Date, minutes: Double = 10) -> Bool { abs(a.timeIntervalSince(b)) < minutes * 60 }

@Test func sofiaSunInWinterAndSummer() {
    let winter = Sun.times(on: at(29))
    #expect(near(winter.rise, at(29, 7, 56)))
    #expect(near(winter.set, at(29, 17, 2)))
    let summer = Sun.times(on: at(21, month: 6))
    #expect(near(summer.rise, at(21, 5, 49, month: 6)))
    #expect(near(summer.set, at(21, 21, 8, month: 6)))
}

@Test func darkBetweenSunsetAndSunrise() {
    #expect(Sun.isDark(at(29, 6)))
    #expect(!Sun.isDark(at(29, 12)))
    #expect(Sun.isDark(at(29, 19)))
    #expect(near(Sun.nextChange(after: at(29, 12)), at(29, 17, 2)))
    #expect(near(Sun.nextChange(after: at(29, 19)), at(30, 7, 56)))
}

private func tempFile() -> LogFile {
    LogFile(url: FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString)/log.json"))
}

@Test func savedLogLoadsBack() throws {
    let file = tempFile()
    #expect(try file.load() == LogData())
    var data = log([food(29, 600, 40, "Lunch")])
    data.appearance = .dark
    try file.save(data)
    #expect(try file.load() == data)
}

@Test func unreadableContentIsKeptAside() throws {
    let file = tempFile()
    try file.save(LogData())
    try Data("not json".utf8).write(to: file.url)
    #expect(try file.load() == LogData())
    let kept = try FileManager.default.contentsOfDirectory(atPath: file.url.deletingLastPathComponent().path)
    #expect(kept.contains { $0.hasPrefix("log-damaged-") })
}
