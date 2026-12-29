import Foundation

struct CostsPresentation: Equatable {
    let stats: [SummaryStat]

    static func make(tripTotal: Double, perNight: Double?, perHundredKm: Double?, annualTotal: Double) -> Self {
        CostsPresentation(stats: [
            SummaryStat(title: L("Diese Reise"), value: tripTotal.euroString),
            SummaryStat(title: L("Pro Nacht"), value: perNight?.euroString ?? "—"),
            SummaryStat(title: L("Pro 100 km"), value: perHundredKm.map { $0.euroString } ?? L("Noch offen")),
            SummaryStat(title: L("Dieses Jahr"), value: annualTotal.euroString)
        ])
    }
}
