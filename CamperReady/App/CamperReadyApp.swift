import SwiftData
import SwiftUI

@main
struct CamperReadyApp: App {
    private let bootstrap: PersistenceBootstrap
    @StateObject private var persistenceStatus: PersistenceStatus
    @StateObject private var activeVehicleStore = ActiveVehicleStore()

    init() {
        let bootstrap: PersistenceBootstrap
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-previewEmpty") {
            bootstrap = PersistenceBootstrap(container: PersistenceController.makePreviewContainer(), warningMessage: nil)
        } else if ProcessInfo.processInfo.arguments.contains("-previewTrips") {
            bootstrap = PersistenceBootstrap(container: PreviewStore.container, warningMessage: nil)
        } else {
            bootstrap = PersistenceController.makeProductionBootstrap()
        }
        #else
        bootstrap = PersistenceController.makeProductionBootstrap()
        #endif
        self.bootstrap = bootstrap
        _persistenceStatus = StateObject(wrappedValue: PersistenceStatus(warningMessage: bootstrap.warningMessage))
    }

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .preferredColorScheme(.light)
                .environmentObject(persistenceStatus)
                .environmentObject(activeVehicleStore)
        }
        .modelContainer(bootstrap.container)
    }
}
