import XCTest
import SwiftUI
@testable import CamperReady

final class LogbookPresentationTests: XCTestCase {
    func testLogbookPresentationKeepsStatsInEditorialOrder() {
        let presentation = LogbookPresentation.make(totalDistance: 4280, totalSpend: 1842, readinessOpenItems: 2)

        XCTAssertEqual(presentation.stats.map(\.title), [L("Distanz"), L("Investiert"), L("Status")])
        XCTAssertEqual(presentation.stats.last?.value, L("%@ offen", 2))
    }

    func testLogbookPresentationUsesReadyCopyWhenNoOpenItemsExist() {
        let presentation = LogbookPresentation.make(totalDistance: 4280, totalSpend: 1842, readinessOpenItems: 0)

        XCTAssertEqual(presentation.stats.last?.value, L("Bereit"))
    }

    func testLogbookPresentationUsesNeutralCopyWhenNoVehicleIsAvailable() {
        let presentation = LogbookPresentation.make(totalDistance: 0, totalSpend: 0, readinessOpenItems: nil)

        XCTAssertEqual(presentation.stats.last?.value, L("Noch kein Camper"))
    }

    func testCalmSummaryRowLayoutPrefersVerticalAtAccessibilitySizes() {
        XCTAssertTrue(CalmSummaryRowLayout.prefersVertical(for: DynamicTypeSize.accessibility1))
        XCTAssertFalse(CalmSummaryRowLayout.prefersVertical(for: DynamicTypeSize.large))
    }
}
