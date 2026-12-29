import Foundation

struct ChecklistWorkflowSections {
    let openItems: [ChecklistItemRecord]
    let completedItems: [ChecklistItemRecord]

    static func make(items: [ChecklistItemRecord]) -> Self {
        ChecklistWorkflowSections(
            openItems: items.filter { !$0.isCompleted },
            completedItems: items.filter(\.isCompleted)
        )
    }
}

struct ChecklistPresentation: Equatable {
    let title: String
    let stateText: String
    let progressText: String
    let focusText: String

    static func make(
        title: String,
        state: ChecklistState,
        completedRequired: Int,
        requiredCount: Int,
        nextRequiredTitle: String? = nil
    ) -> Self {
        let stateText: String = switch state {
        case .notStarted: L("Nicht begonnen")
        case .inProgress: L("In Arbeit")
        case .complete: L("Fertig")
        }

        let progressText: String
        if requiredCount == 0 {
            progressText = switch state {
            case .notStarted: L("Keine Pflichtpunkte hinterlegt")
            case .inProgress: L("Keine Pflichtpunkte hinterlegt, Checkliste in Arbeit")
            case .complete: L("Keine Pflichtpunkte hinterlegt, Checkliste als fertig markiert")
            }
        } else {
            progressText = L("%@ von %@ Pflichtpunkten erledigt", completedRequired, requiredCount)
        }

        let focusText: String
        if let nextRequiredTitle, !nextRequiredTitle.isEmpty {
            focusText = L("Als Nächstes: %@", nextRequiredTitle)
        } else if requiredCount > 0, completedRequired >= requiredCount {
            focusText = L("Alle Pflichtpunkte sind erledigt.")
        } else {
            focusText = switch state {
            case .notStarted: L("Noch nichts abgehakt.")
            case .inProgress: L("Die nächsten offenen Punkte warten noch.")
            case .complete: L("Alle Pflichtpunkte sind erledigt.")
            }
        }

        return ChecklistPresentation(
            title: title,
            stateText: stateText,
            progressText: progressText,
            focusText: focusText
        )
    }
}
