import Foundation

struct ChecklistTemplateItem {
    let title: String
    let details: String
    let isRequired: Bool
    let contributesToReadiness: Bool
}

enum ChecklistTemplateLibrary {
    static func makeChecklist(mode: ChecklistMode, vehicleID: UUID, tripID: UUID?) -> (ChecklistRun, [ChecklistItemRecord]) {
        let checklist = ChecklistRun(
            vehicleID: vehicleID,
            tripID: tripID,
            mode: mode,
            title: mode.title,
            createdAt: .now,
            updatedAt: .now,
            state: .notStarted,
            isPinned: mode == .departure
        )

        let items = template(for: mode).enumerated().map { index, item in
            ChecklistItemRecord(
                checklistID: checklist.id,
                title: item.title,
                details: item.details,
                isRequired: item.isRequired,
                isCompleted: false,
                contributesToReadiness: item.contributesToReadiness,
                sortOrder: index
            )
        }

        checklist.items = items

        return (checklist, items)
    }

    static func template(for mode: ChecklistMode) -> [ChecklistTemplateItem] {
        switch mode {
        case .departure:
            [
                .init(title: L("Fenster und Dachluken zu?"), details: "", isRequired: true, contributesToReadiness: true),
                .init(title: L("Stützen eingefahren?"), details: "", isRequired: true, contributesToReadiness: true),
                .init(title: L("Landstrom getrennt?"), details: "", isRequired: true, contributesToReadiness: true),
                .init(title: L("Grauwasser gecheckt?"), details: "", isRequired: true, contributesToReadiness: true),
                .init(title: L("Toilettenkassette in Ordnung?"), details: "", isRequired: true, contributesToReadiness: true),
                .init(title: L("Kühlschrank auf den richtigen Modus gestellt?"), details: "", isRequired: false, contributesToReadiness: false),
                .init(title: L("Gas geschlossen und gesichert?"), details: "", isRequired: true, contributesToReadiness: true),
                .init(title: L("Ladung gesichert?"), details: "", isRequired: true, contributesToReadiness: true),
                .init(title: L("Reifendruck noch aktuell?"), details: "", isRequired: false, contributesToReadiness: false),
                .init(title: L("Dokumente dabei?"), details: "", isRequired: true, contributesToReadiness: true)
            ]
        case .arrival:
            [
                .init(title: L("Stellplatz einigermaßen eben?"), details: L("Keile eingepackt, falls nötig?"), isRequired: true, contributesToReadiness: false),
                .init(title: L("Strom angeschlossen?"), details: "", isRequired: false, contributesToReadiness: false),
                .init(title: L("Wasseranschluss passt?"), details: "", isRequired: false, contributesToReadiness: false),
                .init(title: L("Markise und Fenster gesichert?"), details: "", isRequired: false, contributesToReadiness: false)
            ]
        case .shortStop:
            [
                .init(title: L("Kurzer Sicherheitscheck"), details: L("Fenster, Gas, Ladung"), isRequired: true, contributesToReadiness: true),
                .init(title: L("Bereit zum Weiterfahren?"), details: "", isRequired: true, contributesToReadiness: false)
            ]
        case .storage:
            [
                .init(title: L("Batterie geladen?"), details: "", isRequired: true, contributesToReadiness: true),
                .init(title: L("Verderbliches raus?"), details: "", isRequired: true, contributesToReadiness: false),
                .init(title: L("Lüftung und Feuchtigkeit gecheckt?"), details: "", isRequired: true, contributesToReadiness: true)
            ]
        case .winterize:
            [
                .init(title: L("Frischwasser abgelassen?"), details: "", isRequired: true, contributesToReadiness: true),
                .init(title: L("Boiler leer?"), details: "", isRequired: true, contributesToReadiness: true),
                .init(title: L("Leitungen offen?"), details: "", isRequired: true, contributesToReadiness: true),
                .init(title: L("Pumpe aus?"), details: "", isRequired: true, contributesToReadiness: true),
                .init(title: L("Grauwasser abgelassen?"), details: "", isRequired: true, contributesToReadiness: true),
                .init(title: L("Toilette sauber?"), details: "", isRequired: false, contributesToReadiness: false),
                .init(title: L("Batterie im Lagermodus?"), details: "", isRequired: true, contributesToReadiness: true),
                .init(title: L("Gasflaschen zu?"), details: "", isRequired: true, contributesToReadiness: true),
                .init(title: L("Verderbliches raus?"), details: "", isRequired: true, contributesToReadiness: false),
                .init(title: L("Lüftung und Feuchtigkeit gecheckt?"), details: "", isRequired: true, contributesToReadiness: true)
            ]
        case .deWinterize:
            [
                .init(title: L("Wasseranlage dicht?"), details: "", isRequired: true, contributesToReadiness: true),
                .init(title: L("Boiler geschlossen?"), details: "", isRequired: true, contributesToReadiness: true),
                .init(title: L("Pumpe läuft?"), details: "", isRequired: true, contributesToReadiness: true),
                .init(title: L("Gas getestet?"), details: "", isRequired: true, contributesToReadiness: true)
            ]
        }
    }
}
