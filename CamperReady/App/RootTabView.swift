import SwiftData
import SwiftUI

struct RootTabView: View {
    @EnvironmentObject private var activeVehicleStore: ActiveVehicleStore
    @EnvironmentObject private var persistenceStatus: PersistenceStatus
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \VehicleProfile.createdAt) private var vehicles: [VehicleProfile]
    @Query(sort: \DocumentRecord.title) private var documents: [DocumentRecord]
    @Query(sort: \MaintenanceEntry.date, order: .reverse) private var maintenanceEntries: [MaintenanceEntry]
    @Query(sort: \ChecklistRun.updatedAt, order: .reverse) private var checklists: [ChecklistRun]
    @Query(sort: \ChecklistItemRecord.sortOrder) private var checklistItems: [ChecklistItemRecord]
    @Query(sort: \Trip.startDate) private var trips: [Trip]
    @Query(sort: \CostEntry.date, order: .reverse) private var costs: [CostEntry]
    @AppStorage("camperready.hasDismissedOnboarding") private var dismissedInStore = false
    @State private var dismissedInPreview = false

    private var onboardingDismissed: Binding<Bool> {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains(where: { ["-previewTrips", "-previewEmpty"].contains($0) }) {
            return $dismissedInPreview
        }
        #endif
        return $dismissedInStore
    }
    @StateObject private var navigation = AppNavigationState()
    @State private var didBootstrap = false
    @State private var showOnboarding = false

    @State private var showInfo = false

    var body: some View {
        let vehicle = activeVehicleStore.activeVehicle(in: vehicles)
        TabView(selection: $navigation.selectedTab) {
            ForEach(AppTab.allCases) { tab in
                NavigationStack {
                    Group {
                        switch tab {
                        case .home: HomeDashboardView()
                        case .weight: WeightView()
                        case .checklists: ChecklistsView()
                        case .logbook: LogbookView()
                        case .costs: CostsView()
                        }
                    }
                    .background(AppTheme.canvas)
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .topBarLeading) {
                            Button {
                                navigation.navigate(for: .vehicleProfile)
                            } label: {
                                HStack(spacing: 6) {
                                    Image("Motorhome").accessibilityHidden(true)
                                    Text(vehicle?.name ?? L("Garage")).lineLimit(1).font(.subheadline.bold())
                                    Image(systemName: "chevron.down").font(.caption2.bold())
                                }.frame(maxWidth: 180)
                            }
                            .accessibilityHint(L("Garage öffnen"))
                        }
                        ToolbarItem(placement: .topBarTrailing) {
                            Button { showInfo = true } label: {
                                Label(L("Einstellungen"), systemImage: "gearshape")
                            }
                        }
                    }
                }
                .tabItem { Label(tab.title, systemImage: tab.systemImage) }
                .tag(tab)
            }
        }
        .tint(AppTheme.petrol)
        .safeAreaInset(edge: .top, spacing: 0) {
            if let message = persistenceStatus.warningMessage { persistenceBanner(message: message) }
        }
        .sheet(isPresented: $showInfo) { AppInfoView() }
        .environmentObject(navigation)
        .task {
            guard !didBootstrap else { return }
            didBootstrap = true
            updatePresentationState()
        }
        .task(id: reminderRefreshKey) {
            guard persistenceStatus.warningMessage == nil else { return }
            #if DEBUG
            guard !ProcessInfo.processInfo.arguments.contains(where: { ["-previewTrips", "-previewEmpty"].contains($0) }) else { return }
            #endif
            await NotificationManager.shared.rescheduleAllIfAuthorized(context: modelContext)
        }
        .onChange(of: vehicleIDsToken) { _, _ in
            updatePresentationState()
        }
        .onChange(of: onboardingDismissed.wrappedValue) { _, _ in
            updatePresentationState()
        }
        .fullScreenCover(isPresented: $showOnboarding) {
            FirstRunOnboardingView(
                isPresented: $showOnboarding,
                hasDismissedOnboarding: onboardingDismissed
            )
        }
        .sheet(
            isPresented: Binding(
                get: { navigation.pendingRoute == .vehicleProfile },
                set: { presented in
                    if !presented {
                        navigation.clearPendingRoute()
                    }
                }
            )
        ) {
            GarageView()
        }
        .fullScreenCover(
            isPresented: Binding(
                get: { !showOnboarding && activeVehicleStore.needsSelection },
                set: { _ in }
            )
        ) {
            VehicleSelectionView()
        }
    }

    private func updatePresentationState() {
        showOnboarding = vehicles.isEmpty && !onboardingDismissed.wrappedValue
        activeVehicleStore.reconcile(with: vehicles)
    }

    private func persistenceBanner(message: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(AppTheme.yellow)
            Text(message)
                .font(.footnote.weight(.medium))
                .foregroundStyle(AppTheme.ink)
            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 10)
        .padding(.top, 8)
        .background(AppTheme.surface.opacity(0.92))
    }

    private var vehicleIDsToken: String {
        vehicles.map(\.id.uuidString).sorted().joined(separator: ",")
    }

    private var reminderRefreshKey: String {
        let documentToken = documents.map { "\($0.id.uuidString)-\($0.validUntil?.timeIntervalSince1970 ?? 0)-\($0.remind90Days)-\($0.remind30Days)-\($0.remind7Days)-\($0.title)" }.joined(separator: ",")
        let maintenanceToken = maintenanceEntries.map { "\($0.id.uuidString)-\($0.nextDueDate?.timeIntervalSince1970 ?? 0)-\($0.nextDueOdometerKm ?? 0)-\($0.odometerKm ?? 0)-\($0.title)" }.joined(separator: ",")
        let checklistToken = checklists.map { "\($0.id.uuidString)-\($0.updatedAt.timeIntervalSince1970)-\($0.stateRaw)" }.joined(separator: ",")
        let checklistItemToken = checklistItems.map { "\($0.id.uuidString)-\($0.isCompleted)-\($0.sortOrder)" }.joined(separator: ",")
        let tripToken = trips.map { "\($0.id.uuidString)-\($0.startDate.timeIntervalSince1970)-\($0.isActive)" }.joined(separator: ",")
        let costToken = costs.map { "\($0.id.uuidString)-\($0.odometerKm ?? 0)" }.joined(separator: ",")
        return [documentToken, maintenanceToken, checklistToken, checklistItemToken, tripToken, costToken].joined(separator: "|")
    }
}

#Preview {
    RootTabView()
        .environmentObject(PersistenceStatus())
        .environmentObject(ActiveVehicleStore())
        .modelContainer(PreviewStore.container)
}
