import XCTest
@testable import Tanseli

final class CoreTests: XCTestCase {
    let cal = Calendar.current
    func at(_ h: Int, _ m: Int = 0, day: Int = 0) -> Date {
        let base = cal.date(from: DateComponents(year: 2026, month: 12, day: 24 + day))!
        return cal.date(bySettingHour: h, minute: m, second: 0, of: base)!
    }
    func reading(_ d: Date, repeatOf: UUID? = nil) -> Reading { Reading(date: d, systolic: 128, diastolic: 82, repeatOf: repeatOf) }
    var full: AppState { var s = AppState(); s.fullAccess = true; return s }
    func today(_ s: AppState, now: Date) -> [Date] {
        ReminderPlanner.plan(s, now: now).map(\.date).filter { cal.isDate($0, inSameDayAs: at(12)) }
    }

    func testGroupsWithinThirtyMinutesAndTimerRepeats() {
        let a = reading(at(20)), b = reading(at(20, 30)), c = reading(at(20, 33), repeatOf: b.id), d = reading(at(21, 30))
        XCTAssertEqual(ReadingGroup.make([d, c, b, a]).map(\.readings.count), [3, 1])
    }
    func testThreeRemindersFortyFiveMinutesApart() {
        XCTAssertEqual(today(full, now: at(19)), [at(20), at(20, 45), at(21, 30)])
    }
    func testFreeGetsOne() { XCTAssertEqual(today(AppState(), now: at(19)), [at(20)]) }
    func testReadingCancelsRest() {
        var s = full; s.readings = [reading(at(20, 10))]
        XCTAssertEqual(today(s, now: at(20, 10)), [])
    }
    func testMorningReadingKeepsEvening() {
        var s = full; s.readings = [reading(at(8, 10))]
        XCTAssertEqual(today(s, now: at(8, 11)).count, 3)
    }
    func testSkipStopsOnlyThatDay() {
        var s = full; s.skipped = [ReminderPlanner.key(s.slots[1], at(20))]
        XCTAssertEqual(today(s, now: at(20, 1)), [])
        XCTAssertTrue(ReminderPlanner.plan(s, now: at(20, 1)).contains { $0.date == at(20, day: 1) })
    }
    func testSnoozeKeepsTotalAtThree() {
        var s = full; s.snoozes[ReminderPlanner.key(s.slots[1], at(20))] = Snooze(start: at(20, 31), sent: 1)
        XCTAssertEqual(today(s, now: at(20, 1)), [at(20, 31), at(21, 16)])
    }
    func testBudget() {
        var s = full; s.slots = (0..<6).map { Slot(minutes: $0 * 180 + 60) }
        XCTAssertLessThanOrEqual(ReminderPlanner.plan(s, now: at(12)).count, 60)
    }
    func testLateNightReadingFillsPreviousDay() {
        let s = [Slot(minutes: 23 * 60)]
        XCTAssertNotNil(ReminderPlanner.fulfilled([reading(at(0, 20, day: 1))], slots: s)[ReminderPlanner.key(s[0], at(23))])
    }
    func testWeek() {
        var s = AppState(); s.phase = .pregnant; s.dueDate = cal.date(from: DateComponents(year: 2027, month: 3, day: 18))
        XCTAssertEqual(s.week(on: at(12)), 28)
        s.phase = .postpartum
        XCTAssertNil(s.week(on: at(12)))
    }
}
