import XCTest
import SwiftData
@testable import CamperReady

final class VehicleSpecsTests: XCTestCase {
    func testEveryVariantResolvesToOneModelAndSource() throws {
        let catalog = VehicleSpecs.shared.records
        XCTAssertGreaterThanOrEqual(Set(catalog.map(\.model)).count, 201)
        XCTAssertGreaterThanOrEqual(Set(catalog.filter { $0.values.count == 4 }.map(\.model)).count, 153)
        XCTAssertEqual(Set(catalog.map(\.id)).count, catalog.count)
        let names = Set(CamperCatalog.all.map(\.id))
        for item in catalog {
            let doc = try XCTUnwrap(item.document)
            XCTAssertTrue(names.contains(item.model), item.model)
            XCTAssertTrue(item.model.hasPrefix(doc.brand + " "))
            XCTAssertEqual(item.link?.scheme, "https")
            XCTAssertGreaterThan(item.page, 0)
            XCTAssertFalse(item.values.isEmpty)
            if let running = item.running, let gross = item.gross {
                XCTAssertTrue(0 < running && running < gross)
            }
            XCTAssertTrue(item.values.allSatisfy { (item[$0] ?? 0) > 0 })
        }
    }

    func testReferenceFiguresCannotBecomeMeasuredMassOrTankCapacity() throws {
        var draft = VehicleDraft()
        draft.setIdentity(brand: "Volkswagen", model: "California Ocean")
        let ocean = try XCTUnwrap(draft.specifications.first { $0.minimumKg == 2413 })
        XCTAssertFalse(draft.confirm(year: nil, modelYear: 2020, record: ocean, fields: [.running]))
        XCTAssertTrue(draft.confirm(year: nil, modelYear: 2020, record: ocean, fields: Set(ocean.values)))
        XCTAssertNil(draft.measuredEmptyWeightKg)
        XCTAssertNil(draft.runningOrderKg)
        XCTAssertEqual(draft.freshWaterCapacityL, 30)
        draft.setIdentity(brand: "Sunlight", model: "T 66")
        let combined = try XCTUnwrap(draft.specifications.first { $0.withBoilerL == 122 })
        XCTAssertFalse(draft.confirm(year: nil, modelYear: 2016, record: combined, fields: [.fresh]))
        XCTAssertTrue(draft.confirm(year: nil, modelYear: 2016, record: combined, fields: Set(combined.values)))
        XCTAssertNil(draft.freshWaterCapacityL)
        XCTAssertEqual(draft.greyWaterCapacityL, 92)
    }

    func testDifferentLayoutsAndVariantsAreNotInterchangeable() throws {
        var draft = VehicleDraft()
        draft.setIdentity(brand: "Adria", model: "Coral S 670 SL")
        let options = draft.specifications.filter { $0.document?.year == 2015 }
        XCTAssertEqual(Set(options.compactMap(\.gross)), [3500, 4250])
        let plus = try XCTUnwrap(options.first { $0.variant == "Coral Plus · 4250 kg" })
        XCTAssertTrue(draft.confirm(year: nil, modelYear: 2015, record: plus, fields: Set(plus.values)))
        XCTAssertEqual(draft.runningOrderKg, 3050)
        XCTAssertEqual(draft.freshWaterCapacityL, 100)
        draft.setIdentity(brand: "Adria", model: "Coral 670 SL")
        XCTAssertFalse(draft.confirm(year: nil, modelYear: 2015, record: plus, fields: [.gross]))
        XCTAssertNil(draft.gvwrKg)
    }

    func testOnlyExactModelAndModelYearCanBeConfirmed() throws {
        var draft = VehicleDraft()
        draft.setIdentity(brand: "Hymer", model: "ML-T 570")
        let crossover = try XCTUnwrap(draft.specifications.first { $0.variant.contains("CrossOver") })
        XCTAssertFalse(draft.confirm(year: 2025, modelYear: 2024, record: crossover, fields: [.gross]))
        XCTAssertNil(draft.gvwrKg)
        XCTAssertTrue(draft.confirm(year: 2024, modelYear: 2025, record: crossover, fields: Set(crossover.values)))
        XCTAssertEqual(draft.year, 2024)
        XCTAssertEqual(draft.modelYear, 2025)
        XCTAssertEqual(draft.gvwrKg, 4100)
        XCTAssertEqual(draft.runningOrderKg, 3410)
        XCTAssertEqual(draft.freshWaterCapacityL, 120)
        XCTAssertEqual(draft.greyWaterCapacityL, 100)
        XCTAssertNil(draft.measuredEmptyWeightKg)
        draft.setIdentity(brand: "Hymer", model: "ML-T 580")
        XCTAssertNil(draft.gvwrKg)
        XCTAssertFalse(draft.confirm(year: 2025, modelYear: 2025, record: crossover, fields: [.gross]))
        XCTAssertTrue(VehicleSpecs.options("Hymer ML-T").isEmpty)
        XCTAssertTrue(VehicleSpecs.options("Fiat Ducato").isEmpty)
    }

    func testExistingValuesAreOptInAndMeasuredWeightIsUntouched() throws {
        var draft = VehicleDraft()
        draft.setIdentity(brand: "Pössl", model: "Summit 600")
        draft.gvwrKg = 3650
        draft.measuredEmptyWeightKg = 2920
        draft.freshWaterCapacityL = 92
        let spec = try XCTUnwrap(draft.specifications.first { $0.document?.year == 2025 })
        let defaults = draft.defaultFields(for: spec)
        XCTAssertEqual(defaults, [.running, .grey])
        XCTAssertTrue(draft.confirm(year: nil, modelYear: 2025, record: spec, fields: defaults))
        XCTAssertEqual(draft.gvwrKg, 3650)
        XCTAssertEqual(draft.freshWaterCapacityL, 92)
        XCTAssertEqual(draft.greyWaterCapacityL, 110)
        XCTAssertEqual(draft.runningOrderKg, 2835)
        let newer = try XCTUnwrap(draft.specifications.first { $0.document?.year == 2026 })
        XCTAssertTrue(draft.confirm(year: 2026, modelYear: 2026, record: newer, fields: [.gross, .running]))
        XCTAssertEqual(draft.gvwrKg, 3500)
        XCTAssertEqual(draft.measuredEmptyWeightKg, 2920)
        XCTAssertEqual(draft.freshWaterCapacityL, 92)
        XCTAssertNil(draft.greyWaterCapacityL)
        XCTAssertEqual(draft.runningOrderKg, 2741)
    }

    func testTanksOnlyAndNoCrossVariantReuse() throws {
        let options = VehicleSpecs.options("Ford Nugget")
        XCTAssertEqual(options.count, 2)
        XCTAssertEqual(options.map(\.fresh), [33, 53])
        XCTAssertTrue(options.allSatisfy { $0.grey == 30 && $0.running == nil && $0.gross == nil })
        let cv = VehicleSpecs.options("Carado CV 600")
        XCTAssertEqual(cv.map(\.running), [2756, 2856, 2869])
        XCTAssertEqual(cv.map(\.fresh), [100, 100, 100])
    }

    @MainActor
    func testPersistentFieldsRoundTripWithoutUsingRunningMassAsBase() throws {
        let container = PersistenceController.makePreviewContainer()
        let context = ModelContext(container)
        let profile = VehicleProfile(name: "Atlas", vehicleKind: .motorhome, brand: "Hymer", model: "ML-T 570")
        context.insert(profile)
        var draft = VehicleDraft(vehicle: profile)
        let spec = try XCTUnwrap(draft.specifications.first)
        XCTAssertTrue(draft.confirm(year: 2024, modelYear: 2025, record: spec, fields: [.running, .gross]))
        profile.gvwrKg = draft.gvwrKg
        draft.saveSpecification(to: profile)
        try context.save()
        let stored = try XCTUnwrap(ModelContext(container).fetch(FetchDescriptor<VehicleProfile>()).first)
        let restored = VehicleDraft(vehicle: stored)
        XCTAssertEqual(restored.selectedSpec?.id, spec.id)
        XCTAssertEqual(restored.imported, [.running, .gross])
        XCTAssertEqual(stored.runningOrderKg, 2936)
        XCTAssertNil(stored.preferredBaseWeightKg)
        let assessment = AppDataLocator.weightAssessment(vehicle: stored, trip: nil, items: [], passengers: [], settings: nil)
        XCTAssertNil(assessment.remainingMarginKg)
        XCTAssertEqual(assessment.nextAction, L("Ergänze das gemessene Leergewicht im Camper-Profil."))
        XCTAssertEqual(stored.gvwrKg, 3500)
    }
}
