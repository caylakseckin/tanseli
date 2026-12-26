import XCTest

final class FreeFlowTests: XCTestCase {
    /// İlk açılış → ilk ölçüm → tekrar sayacı → tekrar ölçüm → ödeme ekranı → kapat.
    func testFirstReadingAndRepeatAreFreeThenPaywall() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-reset"]
        app.launch()
        func tap(_ label: String) {
            let b = app.buttons[label].firstMatch
            XCTAssertTrue(b.waitForExistence(timeout: 5), label)
            // Geliş hareketi bitsin.
            Thread.sleep(forTimeInterval: 1.2)
            b.tap()
        }
        func allow() {
            let ok = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Allow"]
            if ok.waitForExistence(timeout: 2) { ok.tap() }
        }
        func type(_ s: String) { for c in s { app.buttons[String(c)].firstMatch.tap() } }

        tap("Başlayalım"); tap("Devam et"); tap("Atla"); tap("Atla"); tap("Devam et"); allow()
        tap("Ölçüm ekle")
        XCTAssertFalse(app.buttons["Kaydet"].isEnabled)
        Thread.sleep(forTimeInterval: 1.2)
        type("128"); type("82"); tap("Kaydet")
        XCTAssertTrue(app.staticTexts["128/82"].waitForExistence(timeout: 3))
        tap("15, dk"); allow()
        tap("Ölçüm ekle"); Thread.sleep(forTimeInterval: 1.2)
        // Yazım hatası: küçük, büyükten yüksek.
        type("122"); type("179"); tap("Kaydet")
        XCTAssertTrue(app.alerts.firstMatch.waitForExistence(timeout: 3)); app.alerts.buttons["Düzelt"].tap()
        app.buttons["Küçük, 179"].firstMatch.tap(); type("79"); tap("Kaydet")
        XCTAssertTrue(app.staticTexts["122/79"].waitForExistence(timeout: 3))
        tap("Tamam")
        XCTAssertTrue(app.staticTexts["Tek seferlik ödeme. Abonelik yok."].waitForExistence(timeout: 3))
        tap("Kapat"); tap("Geçmiş")
        XCTAssertTrue(app.staticTexts["Tekrar"].waitForExistence(timeout: 3) || app.buttons.containing(NSPredicate(format: "label CONTAINS 'Tekrar'")).firstMatch.exists)
    }
}
