import Foundation

struct WeightPresentation: Equatable {
    let headline: String
    let support: String
    let axleRiskLabel: String
    let confidenceNote: String

    static func make(assessment: WeightAssessmentOutput, tripTitle: String?) -> Self {
        WeightPresentation(
            headline: assessment.summary,
            support: tripTitle ?? L("Aktuelle Fahrt"),
            axleRiskLabel: axleLabel(for: assessment.axleRisk),
            confidenceNote: confidenceNote(for: assessment)
        )
    }

    private static func axleLabel(for risk: LoadRiskLevel) -> String {
        switch risk {
        case .low:
            L("Niedrig")
        case .elevated:
            L("Erhöht")
        case .measured:
            L("Gemessen")
        }
    }

    private static func confidenceNote(for assessment: WeightAssessmentOutput) -> String {
        guard assessment.estimatedGrossWeightKg != nil else {
            return L("Schätzung bleibt vorsichtig, bis zGG und Leergewicht vollständig sind.")
        }

        switch assessment.axleRisk {
        case .measured:
            return L("Achslast basiert auf echten Messwerten.")
        case .elevated:
            return L("Schätzung ist vorsichtig. Achslast besser prüfen.")
        case .low:
            return L("Schätzung wirkt aktuell plausibel.")
        }
    }
}
