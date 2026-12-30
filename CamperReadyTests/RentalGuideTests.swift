import SwiftData
import XCTest
@testable import CamperReady

final class RentalGuideTests: XCTestCase {
    @MainActor
    func testNotesAndHandoverSurviveReloadWithoutChangingOwner() throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: VehicleProfile.self, configurations: config)
        let context = ModelContext(container)
        let owner = VehicleProfile(name: "Van", vehicleKind: .campervan, brand: "VW", model: "California")
        context.insert(owner)
        let rental = VehicleProfile(name: "Hire", vehicleKind: .motorhome, brand: "", model: "")
        context.insert(rental)
        var guide = RentalGuide()
        guide.dimensions = "H 3,04 m"
        guide.toggle("damage")
        guide.select(.dropoff)
        guide.toggle("receipt")
        try rental.saveRental(guide, in: context)
        let fresh = ModelContext(container)
        let profiles = try fresh.fetch(FetchDescriptor<VehicleProfile>())
        XCTAssertEqual(profiles.count, 2)
        XCTAssertEqual(profiles.first { $0.id == rental.id }?.rental, guide)
        XCTAssertNil(profiles.first { $0.id == owner.id }?.rentalData)
        XCTAssertNil(rental.gvwrKg)
        XCTAssertNil(rental.measuredEmptyWeightKg)
    }

    func testTaskIdentifiersAreUniqueAndStableAcrossStages() {
        let ids = RentalGuide.Stage.allCases.flatMap { $0.tasks.map(\.id) }
        XCTAssertEqual(Set(ids).count, ids.count)
        XCTAssertTrue(RentalGuide.Stage.drive.repeating)
        XCTAssertTrue(RentalGuide.Stage.stay.repeating)
        var guide = RentalGuide()
        guide.toggle("damage")
        guide.select(.drive)
        guide.toggle("walk")
        XCTAssertFalse(guide.checked.contains("walk"))
        guide.select(.stay)
        guide.select(.drive)
        XCTAssertEqual(guide.checked, ["damage"])
    }
}
