import XCTest

final class ReportPreviewTests: XCTestCase {
    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = name; a.lifetime = .keepAlways; add(a)
    }

    /// Aynı plan saatine denk gelen ikinci ölçüm de ana sayfadaki sayıyı artırır.
    func testAddingReadingUpdatesTodayCount() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-demo", "-lang", "tr"]
        app.launch()
        let dial = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Bugünkü ölçüm'")).firstMatch
        XCTAssertTrue(dial.waitForExistence(timeout: 5))
        let before = Int(dial.label.prefix { $0.isNumber })!
        Thread.sleep(forTimeInterval: 2)
        app.buttons["Ölçüm ekle"].firstMatch.tap(); Thread.sleep(forTimeInterval: 1.5)
        for c in "12882" { app.buttons[String(c)].firstMatch.tap() }
        app.buttons["Kaydet"].firstMatch.tap(); Thread.sleep(forTimeInterval: 1.5)
        app.buttons["Tamam"].firstMatch.tap()
        XCTAssertTrue(dial.waitForExistence(timeout: 5))
        XCTAssertEqual(Int(dial.label.prefix { $0.isNumber }), before + 1)
        Thread.sleep(forTimeInterval: 2); shot("today")
    }

    func testTappingPreviewOpensPDF() {
        let app = XCUIApplication()
        app.launchArguments = ["-demo", "-lang", "tr", "-screen", "report"]
        app.launch()
        let page = app.buttons["Raporu aç"].firstMatch
        XCTAssertTrue(page.waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1.5)
        app.swipeUp(); Thread.sleep(forTimeInterval: 1)
        page.tap(); Thread.sleep(forTimeInterval: 3)
        shot("pdf")
        XCTAssertFalse(page.isHittable)
    }
}
