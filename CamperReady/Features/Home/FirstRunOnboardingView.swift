import SwiftUI

struct FirstRunOnboardingView: View {
    @EnvironmentObject private var activeVehicleStore: ActiveVehicleStore
    @Binding var isPresented: Bool
    @Binding var hasDismissedOnboarding: Bool
    @State private var showVehicleSheet = false

    var body: some View {
        AppCanvas {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    Image("Lakeside").resizable().scaledToFit().accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 18) {
                        Label("CamperReady", systemImage: "mountain.2.fill")
                            .foregroundStyle(AppTheme.petrol).font(.headline)
                        Text(L("Bereit für die nächste Tour?"))
                            .font(.system(.largeTitle, design: .rounded, weight: .bold))
                            .foregroundStyle(AppTheme.ink)
                        ForEach(WelcomeFeature.allCases, id: \.self) { feature in
                            HStack(spacing: 14) {
                                Image(systemName: feature.icon)
                                    .foregroundStyle(AppTheme.petrol)
                                    .frame(width: 40, height: 40)
                                    .background(AppTheme.mintSoft, in: Circle())
                                    .accessibilityHidden(true)
                                Text(feature.title).font(.body.weight(.medium))
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        Text(L("Ein Name reicht zum Start. Deine Daten bleiben auf deinem iPhone."))
                            .foregroundStyle(AppTheme.mutedInk).font(.subheadline)
                    }
                    .padding(.horizontal, 24)
                }.padding(.bottom, 16)
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                VStack(spacing: 4) {
                    Button { showVehicleSheet = true } label: {
                        HStack {
                            Text(L("Camper anlegen"))
                            Spacer()
                            Image(systemName: "arrow.right")
                        }
                        .padding(18).font(.headline).foregroundStyle(.white)
                        .background(AppTheme.petrol, in: RoundedRectangle(cornerRadius: 18))
                    }
                    StartRentalButton(started: finish)
                    Button(L("Erstmal nur schauen"), action: finish)
                        .font(.subheadline.weight(.semibold)).frame(minHeight: 44)
                }.padding(.horizontal, 24).padding(.top, 12).background(AppTheme.canvas)
            }
        }
        .sheet(isPresented: $showVehicleSheet) {
            VehicleProfileView(vehicle: nil) { vehicle in
                activeVehicleStore.select(vehicle)
                finish()
            }
        }
    }

    private func finish() {
        hasDismissedOnboarding = true
        isPresented = false
    }
}

enum WelcomeFeature: CaseIterable {
    case load, checklist, log
    var icon: String {
        switch self {
        case .load: "scalemass"
        case .checklist: "checklist"
        case .log: "calendar"
        }
    }
    var title: String {
        switch self {
        case .load: L("Beladung und Reserve berechnen")
        case .checklist: L("Die Abfahrt Schritt für Schritt prüfen")
        case .log: L("Fristen und Kosten im Blick behalten")
        }
    }
}

#Preview {
    FirstRunOnboardingView(isPresented: .constant(true), hasDismissedOnboarding: .constant(false))
        .environmentObject(ActiveVehicleStore())
        .modelContainer(PreviewStore.container)
}
