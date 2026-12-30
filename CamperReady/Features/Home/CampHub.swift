import SwiftUI
import SwiftData

struct CampHubButton: View {
    let vehicle: VehicleProfile
    @State private var show = false

    var body: some View {
        Button { show = true } label: {
            Label(L("Camperhilfe"), systemImage: "book.pages")
                .font(.subheadline.bold()).multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, minHeight: 52)
                .foregroundStyle(AppTheme.petrol).background(AppTheme.mintSoft, in: RoundedRectangle(cornerRadius: 16))
        }.buttonStyle(.plain)
        .sheet(isPresented: $show) { CampHub(vehicle: vehicle) }
    }
}

private struct CampHub: View {
    let vehicle: VehicleProfile
    @Environment(\.dismiss) private var dismiss
    @Query private var trips: [Trip]
    @Query private var settings: [TripLoadSettings]
    @Query private var passengers: [PassengerLoad]

    var body: some View {
        let trip = AppDataLocator.activeTrip(for: vehicle, trips: trips)
        let water = AppDataLocator.loadSettings(for: vehicle, trip: trip, settings: settings)?.freshWaterLiters
        let people = AppDataLocator.passengers(for: vehicle, trip: trip, passengers: passengers).count
        NavigationStack {
            CampHubContent(vehicle: vehicle, trip: trip, currentWater: water, people: people)
                .id(trip?.id ?? vehicle.id)
                .navigationTitle(L("Camperhilfe"))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button(L("Fertig")) { dismiss() } } }
        }.tint(AppTheme.petrol)
    }
}

extension TravelPlan {
    static func initial(trip: Trip?, people: Int) -> Self {
        var plan = TravelPlan()
        if people > 0 { plan.people = min(20, people) }
        if let trip, let end = trip.endDate {
            let calendar = Calendar.current
            let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: trip.startDate),
                                               to: calendar.startOfDay(for: end)).day ?? 0
            plan.days = max(1, min(365, days + 1))
        }
        return plan
    }
}

private struct CampHubContent: View {
    let vehicle: VehicleProfile
    let trip: Trip?
    let currentWater: Double?
    @Environment(\.modelContext) private var context
    @State private var plan: TravelPlan
    @State private var failed = false
    private let unreadable: Bool

    init(vehicle: VehicleProfile, trip: Trip?, currentWater: Double?, people: Int) {
        self.vehicle = vehicle
        self.trip = trip
        self.currentWater = currentWater
        let data = trip == nil ? vehicle.travelToolsData : trip?.travelToolsData
        let saved = data.flatMap { try? JSONDecoder().decode(TravelPlan.self, from: $0) }
        unreadable = data != nil && saved == nil
        _plan = State(initialValue: saved ?? TravelPlan.initial(trip: trip, people: people))
    }

    private var contact: String {
        guard let guide = vehicle.rental else { return "" }
        return [guide.detail(.breakdown), guide.contact].filter { !$0.isEmpty }.joined(separator: "\n")
    }

    var body: some View {
        List {
            Section {
                NavigationLink {
                    List {
                        GasWarning().listRowInsets(EdgeInsets())
                        ForEach(CampTopic.allCases.filter { $0 != .gas }) { topic in
                            NavigationLink { TroubleView(topic: topic, contact: contact) } label: {
                                Label(topic.issue, systemImage: topic.icon)
                            }
                        }
                    }.navigationTitle(L("Pannenhilfe vor Ort"))
                } label: {
                    Label(L("Etwas funktioniert nicht"), systemImage: "lifepreserver")
                        .font(.headline).foregroundStyle(AppTheme.petrol)
                }
            }.listRowBackground(AppTheme.sunSoft)
            Section {
                ForEach(CampTopic.allCases) { topic in
                    NavigationLink { FieldGuideView(topic: topic, contact: contact) } label: {
                        HStack(spacing: 16) {
                            CamperDiagram(topic: topic).frame(width: 98)
                            Text(topic.title).font(.headline)
                        }.padding(.vertical, 3)
                    }
                }
            } header: { Text(L("So funktioniert’s")) }
            Section {
                if unreadable {
                    Text(L("Gespeicherte Planung nicht lesbar. Die Daten bleiben erhalten."))
                } else {
                    NavigationLink { PackView(plan: binding) } label: {
                        Label(L("Packliste"), systemImage: "backpack")
                    }
                    NavigationLink { SuppliesView(plan: binding, capacity: vehicle.freshWaterCapacityL, currentWater: currentWater) } label: {
                        Label(L("Wie lange reicht’s?"), systemImage: "gauge.with.dots.needle.67percent")
                    }
                    NavigationLink { TravelCountries(plan: binding, vehicle: vehicle) } label: {
                        Label(L("Länderinfos"), systemImage: "globe.europe.africa")
                    }
                }
            } header: { Text(verbatim: trip?.title ?? vehicle.name) }
            footer: {
                Text(trip == nil ? L("Für dieses Fahrzeug gespeichert, solange keine Reise aktiv ist.") : L("Für die aktive Reise gespeichert."))
            }
        }
        .scrollContentBackground(.hidden).background(AppTheme.canvas)
        .alert(L("Speichern fehlgeschlagen"), isPresented: $failed) { Button("OK") {} }
    }

    private var binding: Binding<TravelPlan> {
        Binding(get: { plan }, set: { next in
            let original = trip == nil ? vehicle.travelToolsData : trip?.travelToolsData
            do {
                let data = try JSONEncoder().encode(next)
                if let trip { trip.travelToolsData = data } else { vehicle.travelToolsData = data }
                try context.save()
                plan = next
            } catch {
                if let trip { trip.travelToolsData = original } else { vehicle.travelToolsData = original }
                failed = true
            }
        })
    }
}
