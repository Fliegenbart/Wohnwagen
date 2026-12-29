import SwiftData
import SwiftUI
import UIKit
import UserNotifications

struct AppInfoView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.openURL) private var openURL

    @State private var notificationStatus: UNAuthorizationStatus = .notDetermined
    @State private var isUpdatingNotifications = false

    var body: some View {
        NavigationStack {
            AppCanvas {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        FeatureHeader(
                            eyebrow: L("Info"),
                            title: L("App & Hinweise"),
                            subtitle: L("Version, Erinnerungen, Rechtliches und Kontakt — alles hier.")
                        )

                        SectionCard(title: L("App"), subtitle: L("Version, Sprache und wer dahintersteckt.")) {
                            VStack(alignment: .leading, spacing: 10) {
                                infoRow(title: L("Version"), value: AppReleaseConfiguration.appVersionDescription)
                                infoRow(title: L("Speicherort"), value: L("Lokal auf deinem iPhone"))
                                Button {
                                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                                } label: {
                                    Label(L("Sprache in iOS ändern"), systemImage: "globe")
                                }
                                infoRow(title: L("Anbieter"), value: AppReleaseConfiguration.providerName)
                            }
                        }

                        SectionCard(title: L("Erinnerungen"), subtitle: L("Status und Zugriff auf Mitteilungen.")) {
                            VStack(alignment: .leading, spacing: 12) {
                                infoRow(title: L("Status"), value: notificationStatusLabel)

                                if notificationStatus == .denied {
                                    Button(L("Einstellungen öffnen")) {
                                        if let settingsURL = URL(string: UIApplication.openSettingsURLString) {
                                            openURL(settingsURL)
                                        }
                                    }
                                    .buttonStyle(.bordered)
                                } else {
                                    Button(isUpdatingNotifications ? L("Wird geprüft …") : reminderActionTitle) {
                                        Task { await updateNotifications() }
                                    }
                                    .buttonStyle(.bordered)
                                    .disabled(isUpdatingNotifications)
                                }

                                Text(L("Erinnerungen sind optional — die App funktioniert auch ohne."))
                                    .font(.footnote)
                                    .foregroundStyle(AppTheme.mutedInk)
                            }
                        }

                        SectionCard(title: L("Rechtliches"), subtitle: L("Anbieter und Rechtliches.")) {
                            VStack(alignment: .leading, spacing: 10) {
                                infoRow(title: L("Anbieter"), value: AppReleaseConfiguration.providerName)
                                infoRow(title: L("Adresse"), value: AppReleaseConfiguration.providerAddress)

                                Text(AppReleaseConfiguration.legalDisclaimer)
                                    .font(.footnote)
                                    .foregroundStyle(AppTheme.ink)
                            }
                        }

                        SectionCard(title: L("Links"), subtitle: L("Support, Datenschutz und mehr.")) {
                            VStack(alignment: .leading, spacing: 12) {
                                Link(L("Support per E-Mail"), destination: URL(string: "mailto:" + AppReleaseConfiguration.supportEmail)!)
                                Link(L("Datenschutz"), destination: AppReleaseConfiguration.documentationURL(privacy: true)).font(.headline)
                                Text(L("Fahrzeuge, Reisen und Anhänge werden lokal gespeichert. Die App hat kein Nutzerkonto und kein Werbetracking. Karten laden Inhalte von Apple. Geteilte Dateien können persönliche Daten enthalten. Beim Löschen der App werden die lokalen Daten entfernt. Gerätebackups können Kopien enthalten."))
                                    .font(.subheadline)
                                Link(L("Website"), destination: AppReleaseConfiguration.documentationURL())
                                infoRow(title: L("Kontakt"), value: AppReleaseConfiguration.supportEmail)
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 24)
                }
            }
            .navigationTitle(L("Info & Rechtliches"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L("Fertig")) { dismiss() }
                }
            }
            .task {
                notificationStatus = await NotificationManager.shared.notificationStatus()
            }
        }
    }

    private func infoRow(title: String, value: String) -> some View {
        HStack(alignment: .top) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(AppTheme.ink)
            Spacer()
            Text(value)
                .font(.subheadline)
                .foregroundStyle(AppTheme.mutedInk)
                .multilineTextAlignment(.trailing)
        }
    }



    private var notificationStatusLabel: String {
        switch notificationStatus {
        case .notDetermined: L("Noch nicht entschieden")
        case .denied: L("Deaktiviert")
        case .authorized: L("Aktiv")
        case .provisional: L("Vorläufig aktiv")
        case .ephemeral: L("Temporär aktiv")
        @unknown default: L("Noch nicht erfasst")
        }
    }

    private var reminderActionTitle: String {
        switch notificationStatus {
        case .authorized, .provisional, .ephemeral:
            L("Erinnerungen aktualisieren")
        case .notDetermined:
            L("Erinnerungen aktivieren")
        case .denied:
            L("Einstellungen öffnen")
        @unknown default:
            L("Erinnerungen prüfen")
        }
    }

    private func updateNotifications() async {
        isUpdatingNotifications = true
        defer { isUpdatingNotifications = false }

        if notificationStatus == .notDetermined {
            _ = await NotificationManager.shared.requestAuthorization()
        }

        notificationStatus = await NotificationManager.shared.notificationStatus()
        await NotificationManager.shared.rescheduleAllIfAuthorized(context: modelContext)
    }
}

#Preview {
    AppInfoView()
        .modelContainer(PreviewStore.container)
}
