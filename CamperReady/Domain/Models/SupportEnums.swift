import Foundation

enum AppTab: String, CaseIterable, Identifiable {
    case home
    case weight
    case checklists
    case logbook
    case costs

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: L("Cockpit")
        case .weight: L("Gewicht")
        case .checklists: L("Checklisten")
        case .logbook: L("Logbuch")
        case .costs: L("Kosten")
        }
    }

    var systemImage: String {
        switch self {
        case .home: "house"
        case .weight: "scalemass"
        case .checklists: "checklist"
        case .logbook: "wrench.and.screwdriver"
        case .costs: "eurosign.circle"
        }
    }
}

enum CountryPreset: String, CaseIterable, Codable, Identifiable {
    case de
    case at
    case ch
    case fr, nl, be, gb, other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .de: L("Deutschland")
        case .at: L("Österreich")
        case .ch: L("Schweiz")
        case .fr: L("Frankreich")
        case .nl: L("Niederlande")
        case .be: L("Belgien")
        case .gb: L("Vereinigtes Königreich")
        case .other: L("Anderes Land")
        }
    }

    var shortLabel: String { rawValue.uppercased() }
}

enum VehicleKind: String, CaseIterable, Codable, Identifiable {
    case campervan
    case motorhome
    case caravan

    var id: String { rawValue }

    var title: String {
        switch self {
        case .campervan: L("Campervan")
        case .motorhome: L("Wohnmobil")
        case .caravan: L("Wohnwagen")
        }
    }
}

enum GasBottleType: String, CaseIterable, Codable, Identifiable {
    case steel
    case aluminum
    case composite

    var id: String { rawValue }

    var title: String {
        switch self {
        case .steel: L("Stahl")
        case .aluminum: L("Aluminium")
        case .composite: L("Komposit")
        }
    }
}

enum WeightCategory: String, CaseIterable, Codable, Identifiable {
    case kitchen
    case clothing
    case outdoor
    case tech
    case tools
    case kidsPets
    case bikes
    case campingFurniture
    case other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .kitchen: L("Küche")
        case .clothing: L("Kleidung")
        case .outdoor: L("Outdoor & Freizeit")
        case .tech: L("Technik & Kabel")
        case .tools: L("Werkzeug")
        case .kidsPets: L("Kinder & Vierbeiner")
        case .bikes: L("Fahrräder")
        case .campingFurniture: L("Tisch, Stuhl & Co.")
        case .other: L("Sonstiges")
        }
    }
}

enum ChecklistMode: String, CaseIterable, Codable, Identifiable {
    case departure
    case arrival
    case shortStop
    case storage
    case winterize
    case deWinterize

    var id: String { rawValue }

    var title: String {
        switch self {
        case .departure: L("Vor der Abfahrt")
        case .arrival: L("Ankunft")
        case .shortStop: L("Kurzer Halt")
        case .storage: L("Einlagern")
        case .winterize: L("Winterschlaf")
        case .deWinterize: L("Frühjahrsstart")
        }
    }
}

enum ChecklistState: String, CaseIterable, Codable, Identifiable {
    case notStarted
    case inProgress
    case complete

    var id: String { rawValue }
}

enum MaintenanceCategory: String, CaseIterable, Codable, Identifiable {
    case oilChange
    case inspection
    case tireChange
    case brakes
    case leakTest
    case battery
    case gasInspection
    case custom

    var id: String { rawValue }

    var title: String {
        switch self {
        case .oilChange: L("Ölwechsel")
        case .inspection: L("Inspektion")
        case .tireChange: L("Reifenwechsel")
        case .brakes: L("Bremsen")
        case .leakTest: L("Dichtigkeitsprüfung")
        case .battery: L("Batterie")
        case .gasInspection: L("Gasprüfung")
        case .custom: L("Eigener Eintrag")
        }
    }
}

enum DocumentCategory: String, CaseIterable, Codable, Identifiable {
    case registration
    case insurance
    case roadworthiness
    case gasInspection
    case toll
    case custom

    var id: String { rawValue }

    var title: String {
        switch self {
        case .registration: L("Fahrzeugschein")
        case .insurance: L("Versicherung")
        case .roadworthiness: L("HU / TÜV")
        case .gasInspection: L("Gasprüfung")
        case .toll: L("Vignette & Maut")
        case .custom: L("Eigenes Dokument")
        }
    }
}

enum PlaceType: String, CaseIterable, Codable, Identifiable {
    case stopover
    case campsite
    case serviceStation
    case dump
    case water

    var id: String { rawValue }

    var title: String {
        switch self {
        case .stopover: L("Stellplatz")
        case .campsite: L("Campingplatz")
        case .serviceStation: L("Ver- & Entsorgung")
        case .dump: L("Entsorgung")
        case .water: L("Frischwasser")
        }
    }
}

enum CostCategory: String, CaseIterable, Codable, Identifiable {
    case fuel
    case toll
    case ferry
    case campsite
    case gas
    case electricity
    case waterDisposal
    case workshop
    case other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .fuel: L("Tanken")
        case .toll: L("Maut & Vignette")
        case .ferry: L("Fähre")
        case .campsite: L("Stell- & Campingplatz")
        case .gas: L("Gas")
        case .electricity: L("Strom")
        case .waterDisposal: L("Wasser & Entsorgung")
        case .workshop: L("Werkstatt & Teile")
        case .other: L("Sonstiges")
        }
    }
}

enum FixedCostInterval: String, CaseIterable, Codable, Identifiable {
    case monthly
    case quarterly
    case yearly

    var id: String { rawValue }
}

enum LoadRiskLevel: String, CaseIterable, Codable, Identifiable {
    case low
    case elevated
    case measured

    var id: String { rawValue }
}

extension Double {
    var kgString: String { "\(Int(self.rounded())) kg" }
    var literString: String { "\(Int(self.rounded())) l" }
    var euroString: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.locale = .current
        formatter.currencyCode = "EUR"
        return formatter.string(from: NSNumber(value: self)) ?? L("%@ EUR", self)
    }
}

extension Date {
    func monthYearString(locale: Locale = .current) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.dateFormat = "MM/yyyy"
        return formatter.string(from: self)
    }

    func shortDateString(locale: Locale = .current) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.dateStyle = .medium
        return formatter.string(from: self)
    }
}
