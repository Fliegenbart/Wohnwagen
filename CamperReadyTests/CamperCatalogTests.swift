import XCTest
import UIKit
@testable import CamperReady

final class CamperCatalogTests: XCTestCase {
    func testCatalogCoversAtLeast100RegisteredModelsAndRoundTrips() {
        let models = CamperCatalog.all
        XCTAssertGreaterThanOrEqual(models.filter { $0.kind != nil && ($0.registrations ?? 0) > 0 }.count, 100)
        XCTAssertEqual(Set(models.map(\.id)).count, models.count)
        for camper in models {
            XCTAssertEqual(CamperCatalog.matches(camper.id, fromPhoto: true).first?.id, camper.id)
        }
    }

    func testSearchAcceptsAliasesUmlautsAndSpacing() {
        for (query, expected) in [
            ("VW Cali", "Volkswagen California"),
            ("vw grand california 680", "Volkswagen Grand California 680"),
            ("Poessl summit600+", "Pössl Summit 600 Plus"),
            ("PÖSSL SUMMIT 600 PLUS", "Pössl Summit 600 Plus"),
            ("Hymer MLT580", "Hymer ML-T 580"),
            ("Adria Twin 640SLB", "Adria Twin 640 SLB"),
            ("Mercedes Marco Polo", "Mercedes-Benz Marco Polo"),
            ("Westfalia Ford Nugget", "Ford Nugget"),
            ("hobby de luxe 460 ufe", "Hobby De Luxe 460 UFe")
        ] {
            XCTAssertEqual(CamperCatalog.matches(query).first?.id, expected, query)
        }
        XCTAssertTrue(CamperCatalog.matches("   ").isEmpty)
        XCTAssertTrue(CamperCatalog.matches("Zzzzzz").isEmpty)
    }

    func testPhotoNeedsEvidenceAndRanksSpecificVariantsFirst() {
        XCTAssertEqual(CamperCatalog.matches("www.example.com\nAdria\nTwin 640 SLB Fiat Ducato", fromPhoto: true).first?.id, "Adria Twin 640 SLB")
        XCTAssertEqual(CamperCatalog.matches("CAMPING 2024 VW CALIFORNIA BEACH", fromPhoto: true).first?.id, "Volkswagen California Beach")
        XCTAssertEqual(CamperCatalog.matches("FIAT DUCATO HYMER B 514", fromPhoto: true).first?.id, "Hymer B 514")
        XCTAssertEqual(CamperCatalog.matches("California", fromPhoto: true).first?.id, "Volkswagen California")
        XCTAssertTrue(CamperCatalog.matches("WELCOME TO CALIFORNIA", fromPhoto: true).isEmpty)
        XCTAssertTrue(CamperCatalog.matches("640", fromPhoto: true).isEmpty)
        XCTAssertTrue(CamperCatalog.matches("Pössl", fromPhoto: true).isEmpty)
        XCTAssertTrue(CamperCatalog.matches("3500 kg 140 PS 640 cm", fromPhoto: true).isEmpty)
        XCTAssertTrue(CamperCatalog.matches("HYMER MLT 5800", fromPhoto: true).isEmpty)
    }

    func testSelectionFillsEmptyDraftAndPreservesCustomFields() throws {
        var draft = VehicleDraft()
        draft.apply(try XCTUnwrap(CamperCatalog.matches("vw california").first))
        XCTAssertEqual(draft.vehicleKind, .campervan)
        XCTAssertEqual(draft.name, "Volkswagen California")
        XCTAssertTrue(draft.canSave)
        XCTAssertNil(draft.gvwrKg)
        XCTAssertNil(draft.measuredEmptyWeightKg)
        draft.apply(try XCTUnwrap(CamperCatalog.matches("Hymer ML-T 580").first))
        XCTAssertEqual(draft.name, "Hymer ML-T 580")
        XCTAssertEqual(draft.vehicleKind, .motorhome)
        draft.name = "Atlas"
        draft.gvwrKg = 3500
        draft.measuredEmptyWeightKg = 2750
        draft.freshWaterCapacityL = 85
        draft.licensePlate = "TEST"
        draft.apply(try XCTUnwrap(CamperCatalog.matches("Fiat Ducato").first))
        XCTAssertEqual(draft.brand, "Fiat")
        XCTAssertEqual(draft.model, "Ducato")
        XCTAssertEqual(draft.name, "Atlas")
        XCTAssertEqual(draft.vehicleKind, .motorhome)
        XCTAssertEqual(draft.gvwrKg, 3500)
        XCTAssertEqual(draft.measuredEmptyWeightKg, 2750)
        XCTAssertEqual(draft.freshWaterCapacityL, 85)
        XCTAssertEqual(draft.licensePlate, "TEST")
    }

    func testVisionReadsPrintedModelName() async throws {
        let image = UIGraphicsImageRenderer(size: CGSize(width: 720, height: 140)).image { context in
            UIColor.white.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 720, height: 140))
            ("ADRIA TWIN 640 SLB" as NSString).draw(at: CGPoint(x: 32, y: 32),
                withAttributes: [.font: UIFont.systemFont(ofSize: 56, weight: .bold), .foregroundColor: UIColor.black])
        }
        let text = try await CamperTextReader.read(XCTUnwrap(image.pngData()))
        XCTAssertEqual(CamperCatalog.matches(text, fromPhoto: true).first?.id, "Adria Twin 640 SLB", text)
    }
}
