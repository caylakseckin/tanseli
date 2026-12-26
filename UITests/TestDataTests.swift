import XCTest

/// GEÇİCİ: TestData ile birlikte kaldır.
final class TestDataTests: XCTestCase {
    func testAddShowHistoryAndRemove() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-demo", "-lang", "tr", "-screen", "settings"]
        app.launch()
        func shot(_ n: String) { let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = n; a.lifetime = .keepAlways; add(a) }
        func button(_ s: String) -> XCUIElement { app.buttons.matching(NSPredicate(format: "label CONTAINS %@", s)).firstMatch }
        XCTAssertTrue(button("Test verisi ekle").waitForExistence(timeout: 5)); Thread.sleep(forTimeInterval: 1.5)
        button("Test verisi ekle").tap()
        XCTAssertTrue(button("Test verisini sil").waitForExistence(timeout: 5)); shot("settings")
        app.buttons["Geri"].firstMatch.tap(); Thread.sleep(forTimeInterval: 1.5)
        app.buttons["Geçmiş"].firstMatch.tap(); Thread.sleep(forTimeInterval: 1.5); shot("history")
        app.swipeUp(velocity: .fast); app.swipeUp(velocity: .fast); Thread.sleep(forTimeInterval: 1); shot("scrolled")
        app.buttons["Grafik"].firstMatch.tap(); Thread.sleep(forTimeInterval: 1)
        app.buttons["30 gün"].firstMatch.tap(); Thread.sleep(forTimeInterval: 1); shot("chart")
        app.buttons["Bugün"].firstMatch.tap(); Thread.sleep(forTimeInterval: 1.5)
        app.buttons["Ayarlar"].firstMatch.tap(); Thread.sleep(forTimeInterval: 1.5)
        button("Test verisini sil").tap()
        XCTAssertTrue(button("Test verisi ekle").waitForExistence(timeout: 5))
    }
}
