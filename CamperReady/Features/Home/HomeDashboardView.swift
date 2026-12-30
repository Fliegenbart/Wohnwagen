import SwiftData
import SwiftUI

struct HomeDashboardView: View {
    @EnvironmentObject private var activeVehicleStore: ActiveVehicleStore
    @EnvironmentObject private var navigation: AppNavigationState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Query(sort: \VehicleProfile.createdAt) private var vehicles: [VehicleProfile]
    @Query(sort: \Trip.startDate) private var trips: [Trip]
    @Query(sort: \PackingItem.name) private var packingItems: [PackingItem]
    @Query(sort: \PassengerLoad.name) private var passengers: [PassengerLoad]
    @Query(sort: \TripLoadSettings.id) private var loadSettings: [TripLoadSettings]
    @Query(sort: \ChecklistRun.updatedAt, order: .reverse) private var checklists: [ChecklistRun]
    @Query(sort: \ChecklistItemRecord.sortOrder) private var checklistItems: [ChecklistItemRecord]
    @Query(sort: \MaintenanceEntry.date, order: .reverse) private var maintenanceEntries: [MaintenanceEntry]
    @Query(sort: \DocumentRecord.title) private var documents: [DocumentRecord]
    @Query(sort: \CostEntry.date, order: .reverse) private var costs: [CostEntry]

    @Query private var places: [PlaceNote]
    @State private var showTravelTools = false
    @State private var editTrip: TripFormContext?
    @State private var share: ExportFile?
    @State private var exportFailed = false

    var body: some View {
        let vehicle = activeVehicleStore.activeVehicle(in: vehicles)
        let trip = AppDataLocator.activeTrip(for: vehicle, trips: trips)
        let settings = AppDataLocator.loadSettings(for: vehicle, trip: trip, settings: loadSettings)
        let weight = AppDataLocator.weightAssessment(vehicle: vehicle, trip: trip, items: packingItems, passengers: passengers, settings: settings)
        let vehicleMaintenance = AppDataLocator.maintenance(for: vehicle, entries: maintenanceEntries)
        let vehicleCosts = AppDataLocator.costs(for: vehicle, costs: costs)
        let vehicleChecklists = AppDataLocator.checklists(for: vehicle, checklists: checklists)
        let snapshot = ReadinessEngine.buildDashboard(
            vehicle: vehicle,
            nextTrip: trip,
            weight: weight,
            documents: AppDataLocator.documents(for: vehicle, documents: documents),
            maintenance: vehicleMaintenance,
            checklists: vehicleChecklists,
            checklistItems: checklistItems,
            costs: vehicleCosts,
            currentOdometerKm: AppDataLocator.currentOdometerKm(maintenance: vehicleMaintenance, costs: vehicleCosts)
        )
        let presentation = HomeDashboardPresentation.make(snapshot: snapshot, tripTitle: trip?.title)

        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if let vehicle, let guide = vehicle.rental {
                    RentalDashboard(vehicle: vehicle, guide: guide)
                    Toggle(L("Reiseübersicht"), isOn: $showTravelTools)
                }
                if let vehicle, vehicle.rental == nil || showTravelTools {
                    let journeys = trips.filter { $0.vehicleID == vehicle.id }.sorted { $0.startDate > $1.startDate }
                    HStack {
                        Text(L("Reiseübersicht")).font(.system(.title, design: .rounded, weight: .bold))
                        Spacer()
                        Menu {
                            Button(L("Neue Reise")) { editTrip = TripFormContext(trip: nil) }
                            ForEach(journeys) { journey in
                                Button {
                                    editTrip = TripFormContext(trip: journey)
                                } label: {
                                    Label(journey.title, systemImage: journey.isActive ? "checkmark.circle.fill" : "calendar")
                                }
                            }
                        } label: {
                            Image(systemName: "calendar.badge.plus").font(.title3).frame(width: 44, height: 44)
                        }.accessibilityLabel(L("Reisen verwalten"))
                    }
                    Button { editTrip = TripFormContext(trip: trip) } label: {
                        VStack(spacing: 0) {
                            landscape
                            HStack(spacing: 14) {
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(trip?.title ?? L("Neue Reise planen")).font(.title2.bold())
                                    if let trip {
                                        Text(trip.startDate.formatted(date: .abbreviated, time: .omitted)
                                             + (trip.endDate.map { " – " + $0.formatted(date: .abbreviated, time: .omitted) } ?? ""))
                                            .font(.subheadline)
                                    }
                                }
                                Spacer()
                                Image(systemName: trip == nil ? "plus.circle" : "pencil.circle").font(.title2)
                            }.padding(18).foregroundStyle(.white).background(AppTheme.petrol)
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 24))
                    }.buttonStyle(.plain)
                    if vehicle.rental == nil { CampHubButton(vehicle: vehicle) }
                    HStack {
                        Text(L("Vor der Abfahrt")).font(.title2.bold())
                        Spacer()
                        StatusBadge(status: snapshot.overallStatus, text: snapshot.overallStatus.title)
                    }
                    if snapshot.overallStatus != .green {
                        Button { navigation.navigate(for: presentation.primaryAction.action) } label: {
                            HStack(spacing: 12) {
                                Image(systemName: presentation.primaryAction.systemImage).font(.title2)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(presentation.primaryAction.title).font(.headline)
                                    Text(presentation.focusDetail).font(.subheadline)
                                }.fixedSize(horizontal: false, vertical: true)
                                Spacer()
                                Image(systemName: "arrow.right")
                            }
                            .padding(16).foregroundStyle(AppTheme.ink)
                            .background(snapshot.overallStatus == .red ? AppTheme.redSoft : AppTheme.sunSoft, in: RoundedRectangle(cornerRadius: 18))
                        }.buttonStyle(.plain)
                    }
                    VStack(spacing: 0) {
                        ForEach(presentation.overviewRows.filter { $0.action != .costs }) { row in
                            Button { if let action = row.action { navigation.navigate(for: action) } } label: {
                                HStack(spacing: 14) {
                                    Image(systemName: row.systemImage).font(.headline)
                                        .frame(width: 38, height: 38).foregroundStyle(AppTheme.petrol)
                                        .background(AppTheme.mintSoft, in: Circle())
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(row.title).font(.headline)
                                        Text(row.summary).font(.subheadline).foregroundStyle(AppTheme.mutedInk)
                                    }
                                    Spacer()
                                    Image(systemName: row.status == .green ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                                        .foregroundStyle(AppTheme.statusColor(row.status))
                                        .accessibilityLabel(row.status.title)
                                    Image(systemName: "chevron.right").font(.caption.bold()).foregroundStyle(AppTheme.mutedInk)
                                }.padding(.vertical, 14).contentShape(Rectangle())
                            }.buttonStyle(.plain)
                            if row.action != .departureChecklist { Divider() }
                        }
                    }.padding(.horizontal, 16).background(.white, in: RoundedRectangle(cornerRadius: 22))

                    Text(L("Nur die erfassten Angaben werden geprüft. Die Übersicht ersetzt weder Wiegen noch eine technische Prüfung."))
                        .font(.footnote).foregroundStyle(AppTheme.mutedInk)
                    Menu {
                        Button(L("Abfahrtsbericht (PDF)")) { export { try ExportService.exportDashboardPDF(snapshot: snapshot) } }
                        Button(L("Kosten (CSV)")) { export { try ExportService.exportCostsCSV(costs: vehicleCosts) } }
                        Button(L("Wartung (CSV)")) { export { try ExportService.exportMaintenanceCSV(entries: vehicleMaintenance) } }
                        Button(L("Fahrzeugdaten ohne Anhänge (JSON)")) {
                            export {
                                try ExportService.exportVehicleArchive(vehicle: vehicle, trips: journeys, packingItems: packingItems,
                                    passengers: passengers, loadSettings: loadSettings, checklists: vehicleChecklists,
                                    checklistItems: checklistItems, maintenance: vehicleMaintenance, documents: documents,
                                    places: places, costs: vehicleCosts)
                            }
                        }
                    } label: { Label(L("Daten exportieren"), systemImage: "square.and.arrow.up").font(.headline).frame(minHeight: 44) }
                    .sheet(item: $editTrip) { context in
                        TripFormView(vehicle: vehicle, existingTrip: context.trip, allTrips: journeys)
                    }
                } else if vehicle == nil {
                    landscape.clipShape(RoundedRectangle(cornerRadius: 24))
                    Text(L("Dein erster Camper")).font(.largeTitle.bold())
                    Text(L("Lege ein Fahrzeug an, um eine Reise zu planen und deine Abfahrt zu prüfen."))
                    StartRentalButton()
                    Button(L("Camper anlegen")) { createVehicle = true }.buttonStyle(.borderedProminent).controlSize(.large)
                }
            }.foregroundStyle(AppTheme.ink)
                .padding(.horizontal, 18).padding(.top, 8).padding(.bottom, 24)
        }
        .id(vehicle?.id)
        .onChange(of: vehicle?.id) { _, _ in showTravelTools = false }
        .sheet(isPresented: $createVehicle) {
            VehicleProfileView(vehicle: nil) { activeVehicleStore.select($0) }
        }
        .sheet(item: $share) { file in
            ShareFileSheet(url: file.url).presentationDetents([.medium, .large])
        }
        .alert(L("Export fehlgeschlagen"), isPresented: $exportFailed) { Button("OK") {} }
    }

    @State private var createVehicle = false

    private var landscape: some View {
        Color.clear.aspectRatio(1.95, contentMode: .fit)
            .overlay { Image("Lakeside").resizable().scaledToFill() }.clipped().accessibilityHidden(true)
    }

    private func export(_ generate: () throws -> ExportFile) {
        do { share = try generate() } catch { exportFailed = true }
    }
}

struct ShareFileSheet: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [url], applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

#Preview {
    NavigationStack {
        HomeDashboardView().environmentObject(AppNavigationState()).environmentObject(ActiveVehicleStore())
    }.modelContainer(PreviewStore.container)
}
