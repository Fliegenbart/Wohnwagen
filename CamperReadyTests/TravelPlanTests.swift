import XCTest
import SwiftData
@testable import CamperReady

final class TravelPlanTests: XCTestCase {
    func testResourceUnitsAndEmptyFields() {
        let water = ResourceInput(available: "85,5", daily: "14.25")
        XCTAssertEqual(water.days(multiplier: 2), 3)
        XCTAssertNil(water.days(multiplier: 0))
        XCTAssertNil(water.days(multiplier: 2, limit: 80))
        XCTAssertEqual(ResourceInput(available: "0", daily: "15").days(multiplier: 1), 0)
        XCTAssertNil(ResourceInput(available: "10", daily: "0").days(multiplier: 1))
        XCTAssertNil(ResourceInput.number("1,000.00"))
        XCTAssertNil(ResourceInput.number("-3"))
        XCTAssertNil(ResourceInput.number("NaN"))
        XCTAssertEqual(ResourceInput(available: "60").measuredRate(previous: "90", multiplier: 2), 15)
        XCTAssertNil(ResourceInput(available: "60").measuredRate(previous: "50", multiplier: 2))
        XCTAssertNil(ResourceInput().days(multiplier: 1))
    }

    func testPackListChangesWithGroupAndDuration() {
        var plan = TravelPlan()
        XCTAssertTrue(plan.list.contains { $0.id == "clothes-6" })
        plan.days = 10
        plan.people = 4
        plan.bikes = true
        plan.children = true
        plan.climate = 2
        plan.extras = ["Coffee"]
        let ids = Set(plan.list.map(\.id))
        XCTAssertEqual(ids.count, plan.list.count)
        XCTAssertTrue(ids.isSuperset(of: ["clothes-28", "laundry", "children", "cold", "custom-Coffee", "bikes"]))
        XCTAssertFalse(ids.contains("clothes-6"))
    }

    @MainActor
    func testStoredTripDoesNotMixWithVehiclePlan() throws {
        let container = PersistenceController.makePreviewContainer()
        let context = ModelContext(container)
        let vehicle = VehicleProfile(name: "Test", vehicleKind: .motorhome, brand: "", model: "")
        let start = Date.now
        let trip = Trip(vehicleID: vehicle.id, title: "Test", startDate: start,
                        endDate: Calendar.current.date(byAdding: .day, value: 3, to: start))
        context.insert(vehicle)
        context.insert(trip)
        vehicle.trips.append(trip)
        var plan = TravelPlan.initial(trip: trip, people: 3)
        XCTAssertEqual(plan.days, 4)
        XCTAssertEqual(plan.people, 3)
        plan.packed = ["docs"]
        plan.gas.available = "2,5"
        trip.travelToolsData = try JSONEncoder().encode(plan)
        try context.save()
        let other = ModelContext(container)
        let bytes = try XCTUnwrap(other.fetch(FetchDescriptor<Trip>()).first { $0.id == trip.id }?.travelToolsData)
        XCTAssertEqual(try JSONDecoder().decode(TravelPlan.self, from: bytes), plan)
        XCTAssertNil(vehicle.travelToolsData)
    }

    func testGuideCoverageAndExternalLinks() {
        XCTAssertEqual(CampTopic.allCases.count, 5)
        for topic in CampTopic.allCases {
            XCTAssertEqual(topic.steps.count, 2)
            XCTAssertEqual(topic.checks.isEmpty, topic == .gas)
        }
        XCTAssertEqual(TravelCountry.allCases.count, 10)
        for country in TravelCountry.allCases {
            XCTAssertFalse(country.prompt.isEmpty)
            XCTAssertEqual(URL(string: country.tollURL)?.scheme, "https")
            if let source = country.localSource { XCTAssertEqual(URL(string: source.1)?.scheme, "https") }
        }
    }
}
