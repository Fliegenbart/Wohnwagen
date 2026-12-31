import XCTest

#if !targetEnvironment(simulator)
#error("This regression test uses an in-memory debug profile on the simulator only.")
#endif

final class Review: XCTestCase {
    @MainActor func testLaunchAndRental() throws {
        continueAfterFailure = false
        let app = XCUIApplication(bundleIdentifier: "com.camperready.app")
        app.launchArguments = ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE", "-previewEmpty"]
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 15))
        sleep(2)
        func button(_ name: String) -> XCUIElement {
            app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
        }
        func tap(_ name: String) {
            let item = button(name)
            XCTAssertTrue(item.waitForExistence(timeout: 5), name)
            item.tap()
            usleep(1_500_000)
        }
        tap("Ich miete einen Camper")
        tap("Vor der Fahrt")
        tap("Stromkabel und Schläuche")
        tap("Mietvertrag scannen")
        let example = button("Beispiel ausprobieren")
        if example.waitForExistence(timeout: 3) && !example.isHittable { app.swipeUp() }
        tap("Beispiel ausprobieren")
        sleep(1)
        app.swipeUp()
        sleep(2)
        tap("Beispiel beenden")
        tap("Schließen")
        tap("Camperhilfe")
        sleep(1)
        tap("Wasser")
        sleep(2)
        app.swipeUp()
        XCTAssertEqual(app.state, .runningForeground)
    }
}
