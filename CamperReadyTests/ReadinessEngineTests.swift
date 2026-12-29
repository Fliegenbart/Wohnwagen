import XCTest
@testable import CamperReady

final class ReadinessEngineTests: XCTestCase {
    func testWeightTurnsRedWhenOverloaded() {
        let input = WeightAssessmentInput(
            vehicleName: "Testmobil",
            gvwrKg: 3500,
            baseWeightKg: 3000,
            freshWaterCapacityL: 100,
            gasBottleCount: 2,
            gasBottleSizeKg: 11,
            gasBottleFillPercent: 100,
            packingItems: [WeightContributor(label: "Bikes", weightKg: 120)],
            passengers: [WeightContributor(label: "Crew", weightKg: 190)],
            freshWaterLiters: 100,
            rearCarrierLoadKg: 55,
            roofLoadKg: 40,
            extraLoadKg: 30,
            bikesOnRearCarrier: true,
            hasMeasuredAxleValues: false,
            frontAxleMeasuredKg: nil,
            rearAxleMeasuredKg: nil
        )

        let result = ReadinessEngine.assessWeight(input)

        XCTAssertEqual(result.status, .red)
        XCTAssertEqual(result.remainingMarginKg.map(Int.init), -57)
    }

    func testWeightStaysYellowWhenAxleRiskIsUnknown() {
        let input = WeightAssessmentInput(
            vehicleName: "Testmobil",
            gvwrKg: 3500,
            baseWeightKg: 2900,
            freshWaterCapacityL: 100,
            gasBottleCount: 2,
            gasBottleSizeKg: 11,
            gasBottleFillPercent: 100,
            packingItems: [WeightContributor(label: "Bikes", weightKg: 34)],
            passengers: [WeightContributor(label: "Crew", weightKg: 150)],
            freshWaterLiters: 20,
            rearCarrierLoadKg: 42,
            roofLoadKg: 12,
            extraLoadKg: 10,
            bikesOnRearCarrier: true,
            hasMeasuredAxleValues: false,
            frontAxleMeasuredKg: nil,
            rearAxleMeasuredKg: nil
        )

        let result = ReadinessEngine.assessWeight(input)

        XCTAssertEqual(result.status, .yellow)
        XCTAssertEqual(result.axleRisk, .elevated)
    }

    func testExpiredDocumentIsBlocking() {
        let expired = DocumentRecord(
            vehicleID: UUID(),
            country: .de,
            category: .gasInspection,
            title: L("Gasprüfung"),
            validUntil: Calendar.current.date(byAdding: .day, value: -3, to: .now),
            sourceLabel: "Test",
            notes: "",
            isStatusRelevant: true,
            isBlockingWhenExpired: true
        )

        let result = ReadinessEngine.evaluateLegal(documents: [expired], now: .now)

        XCTAssertEqual(result.status, .red)
        XCTAssertEqual(result.summary, L("%@ ist abgelaufen", expired.title))
    }

    func testAnnualizedFixedCostUsesRecurrence() {
        let fixedCost = CostEntry(
            vehicleID: UUID(),
            date: .now,
            category: .other,
            amountEUR: 80,
            notes: L("Versicherung"),
            isRecurringFixedCost: true,
            recurrence: .monthly
        )

        XCTAssertEqual(ReadinessEngine.annualizedAmount(for: fixedCost), 960, accuracy: 0.001)
    }

    func testCSVRowEscapesDelimitersAndQuotes() {
        let row = ExportService.csvRow(["Hallo;Welt", #"=SUM(A1:A2)"#, #"A "Quote""#])

        XCTAssertEqual(row, "\"Hallo;Welt\";\"'=SUM(A1:A2)\";\"A \"\"Quote\"\"\"")
    }

    func testCSVFieldFlattensNewlines() {
        let field = ExportService.csvField("Zeile 1\nZeile 2")

        XCTAssertEqual(field, "\"Zeile 1 Zeile 2\"")
    }

    func testPlaceDraftCannotSaveWithBlankTitleOrInvalidCoordinates() {
        var draft = PlaceDraft(place: nil)
        draft.title = "   "
        draft.latitude = 91
        draft.longitude = 13.4

        XCTAssertFalse(draft.canSave)

        draft.title = "Ruhiger Stellplatz"
        draft.latitude = 48.1
        draft.longitude = 190

        XCTAssertFalse(draft.canSave)
    }

    func testPlaceDraftNormalizesRatingToValidRange() {
        var draft = PlaceDraft(place: nil)
        draft.personalRating = 8
        XCTAssertEqual(draft.normalizedRating, 5)

        draft.personalRating = 0
        XCTAssertNil(draft.normalizedRating)

        draft.personalRating = 4
        XCTAssertEqual(draft.normalizedRating, 4)
    }
}

final class TravelRegressionTests: XCTestCase {
    private func vehicle(_ kind: VehicleKind = .motorhome) -> VehicleProfile {
        VehicleProfile(name: "Atlas", vehicleKind: kind, brand: "", model: "", gvwrKg: 3500, measuredEmptyWeightKg: 3200)
    }

    func testGreyWaterAndPassengersCanExceedTheLimit() {
        let v = vehicle()
        let settings = TripLoadSettings(vehicleID: v.id, freshWaterLiters: 100, greyWaterLiters: 100)
        let people = [PassengerLoad(vehicleID: v.id, name: "A", weightKg: 100.1)]
        let result = AppDataLocator.weightAssessment(vehicle: v, trip: nil, items: [], passengers: people, settings: settings)
        XCTAssertEqual(result.status, .red)
        XCTAssertEqual(result.estimatedGrossWeightKg ?? 0, 3500.1, accuracy: 0.001)
        XCTAssertEqual(result.summary, L("Überladen um %@ kg", 1))
    }

    func testTowVehiclePassengersAreNotCaravanCargo() {
        let v = vehicle(.caravan)
        let person = PassengerLoad(vehicleID: v.id, name: "A", weightKg: 90)
        let result = AppDataLocator.weightAssessment(vehicle: v, trip: nil, items: [], passengers: [person], settings: nil)
        XCTAssertEqual(result.estimatedGrossWeightKg, 3200)
        XCTAssertEqual(result.status, .yellow)
    }

    func testExcludedItemCanBeEditedButDoesNotCount() {
        let v = vehicle()
        let gear = [PackingItem(vehicleID: v.id, name: "A", category: .other, unitWeightKg: 10, includeInCurrentLoad: false)]
        XCTAssertTrue(AppDataLocator.packingItems(for: v, trip: nil, items: gear).isEmpty)
        XCTAssertEqual(AppDataLocator.packingItems(for: v, trip: nil, items: gear, includeExcluded: true).count, 1)
    }

    func testPastTripsAndOtherLoadsAreNotActivatedImplicitly() {
        let v = vehicle()
        let trip = Trip(vehicleID: v.id, title: "Winter", startDate: .now, isActive: false)
        XCTAssertNil(AppDataLocator.activeTrip(for: v, trips: [trip]))
        XCTAssertNil(AppDataLocator.loadSettings(for: v, trip: trip, settings: [TripLoadSettings(vehicleID: v.id)]))
    }

    func testExpiryUsesLocalCalendarDays() {
        let start = Calendar.current.startOfDay(for: .now)
        let doc = DocumentRecord(vehicleID: UUID(), category: .custom, title: "A", validUntil: start)
        XCTAssertEqual(ReadinessEngine.evaluateLegal(documents: [doc], now: start.addingTimeInterval(3600)).status, .yellow)
        XCTAssertEqual(ReadinessEngine.evaluateLegal(documents: [doc], now: start.addingTimeInterval(90001)).status, .red)
    }

    func testCompletedChecklistFromAnotherTripIsIgnored() {
        let v = vehicle()
        let trip = Trip(vehicleID: v.id, title: "Summer", startDate: .now, isActive: true)
        let (old, items) = ChecklistTemplateLibrary.makeChecklist(mode: .departure, vehicleID: v.id, tripID: UUID())
        items.forEach { $0.isCompleted = true }
        let assessment = AppDataLocator.weightAssessment(vehicle: v, trip: trip, items: [], passengers: [], settings: nil)
        let result = ReadinessEngine.buildDashboard(vehicle: v, nextTrip: trip, weight: assessment, documents: [], maintenance: [],
            checklists: [old], checklistItems: items, costs: [])
        XCTAssertEqual(result.dimensions.first { $0.metadata.action == .departureChecklist }?.status, .yellow)
        XCTAssertEqual(result.openItemsCount, 4)
    }

    func testEachLanguageIsBundledAndHasDistinctNavigation() throws {
        for language in ["de", "en", "fr", "nl"] {
            let path = try XCTUnwrap(Bundle.main.path(forResource: language, ofType: "lproj"))
            let bundle = try XCTUnwrap(Bundle(path: path))
            let titles = ["Cockpit", "Gewicht", "Checklisten", "Logbuch", "Kosten"].map {
                bundle.localizedString(forKey: $0, value: "MISSING", table: nil)
            }
            XCTAssertFalse(titles.contains("MISSING"))
            XCTAssertEqual(Set(titles).count, 5)
        }
        XCTAssertEqual(ReadinessDimensionMetadata.resolve(title: L("Dokumente & Fristen")).action, .documents)
        XCTAssertTrue(L("%@ ist seit %@ abgelaufen.", "A %@ B", "2026").contains("A %@ B"))
    }

    func testNoPerNightRateWithoutNights() {
        XCTAssertEqual(CostsPresentation.make(tripTotal: 42, perNight: nil, perHundredKm: nil, annualTotal: 42).stats[1].value, "—")
    }

    func testPlaceRequiresRealCoordinates() {
        var draft = PlaceDraft(place: nil)
        draft.title = "West"
        XCTAssertFalse(draft.canSave)
        draft.latitude = 47.8
        draft.longitude = -3.2
        XCTAssertTrue(draft.canSave)
    }
}
