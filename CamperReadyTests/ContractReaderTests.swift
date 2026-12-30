import XCTest
import UIKit
@testable import CamperReady

final class ContractReaderTests: XCTestCase {
    func testFourLanguagesAndReview() throws {
        let lines = ["Kaution: 1.500,00 €\nFahrzeughöhe 3,04 m\nRückgabe 24.05.2027 10:00",
                     "Return location: West Depot\nFuel policy: Full to full\nSecurity deposit £900",
                     "Kilométrage inclus : 200 km par jour\nLargeur 2,35 m",
                     "Pechhulp +31 12345678\nLengte 6,20 m"]
        let items = ContractParser.parse(lines)
        XCTAssertEqual(Set(items.map(\.field)), Set(ContractField.allCases))
        let deposit = try XCTUnwrap(items.first { $0.field == .deposit })
        let other = try XCTUnwrap(items.last { $0.field == .deposit })
        XCTAssertNotEqual(deposit.id, other.id)
        XCTAssertEqual(other.page, 2)
        var guide = RentalGuide()
        guide.dimensions = "manual"
        guide.setDetail("old", for: .deposit)
        var review = ContractReview(options: items)
        XCTAssertFalse(review.canSave)
        XCTAssertEqual(review.applying(to: guide), guide)
        review.choose(deposit, enabled: true)
        review.choose(other, enabled: true)
        XCTAssertEqual(review.selected.count, 1)
        XCTAssertEqual(review.applying(to: guide).detail(.deposit), "£900")
        XCTAssertEqual(review.applying(to: guide).dimensions, "manual")
        XCTAssertEqual(review.applying(to: guide).detail(.height), "")
    }

    func testRejectsUnrelatedAndAmbiguousValues() {
        let input = "Deposit: £200\nHöhe der Kaution 500 €\nBreite 2.5\nKaution: 300 EUR Rückgabe: 12:00\nLength: 3 days\nName: Test\nFreikilometer: extra"
        XCTAssertTrue(ContractParser.parse([input]).isEmpty)
        XCTAssertTrue(ContractParser.parse(["Kaution:", "500 EUR"]).isEmpty)
        XCTAssertEqual(ContractParser.parse(["Rückgabezeit:\n12:30"]).first?.value, "12:30")
    }

    func testLegacyRental() throws {
        var guide = RentalGuide()
        guide.returnInfo = "Keep this"
        let bytes = try JSONEncoder().encode(guide)
        XCTAssertNil(try JSONDecoder().decode(RentalGuide.self, from: bytes).contract)
        guide.setDetail("200 km / Tag", for: .mileage)
        let stored = try JSONDecoder().decode(RentalGuide.self, from: JSONEncoder().encode(guide))
        XCTAssertEqual(stored.detail(.mileage), "200 km / Tag")
        XCTAssertEqual(stored.returnInfo, "Keep this")
    }

    @MainActor
    func testImageAndMixedPDF() async throws {
        let rect = CGRect(x: 0, y: 0, width: 820, height: 190)
        let draw = {
            ("Vehicle height: 3.04 m" as NSString).draw(at: CGPoint(x: 30, y: 40),
                withAttributes: [.font: UIFont.systemFont(ofSize: 56), .foregroundColor: UIColor.black])
        }
        let image = UIGraphicsImageRenderer(bounds: rect).image { renderer in
            UIColor.white.setFill()
            renderer.fill(rect)
            draw()
        }
        let pages = try await ContractReader.photo(XCTUnwrap(image.pngData()))
        XCTAssertEqual(ContractParser.parse(pages).first?.field, .height, pages.description)
        let pdf = UIGraphicsPDFRenderer(bounds: rect).pdfData { context in
            context.beginPage()
            ("Kaution: 800 EUR" as NSString).draw(at: .zero, withAttributes: [.font: UIFont.systemFont(ofSize: 28)])
            context.beginPage()
            image.draw(in: rect)
        }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".pdf")
        defer { try? FileManager.default.removeItem(at: url) }
        try pdf.write(to: url)
        let texts = try await ContractReader.file(url)
        let proposals = ContractParser.parse(texts)
        XCTAssertEqual(proposals.map(\.field), [.deposit, .height], texts.description)
        XCTAssertEqual(proposals.map(\.page), [1, 2])
        let long = UIGraphicsPDFRenderer(bounds: rect).pdfData { context in
            for _ in 0...ContractReader.maxPages { context.beginPage() }
        }
        XCTAssertThrowsError(try ContractReader.pdf(long))
    }
}
