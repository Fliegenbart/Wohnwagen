import SwiftUI

enum TravelCountry: String, CaseIterable, Identifiable {
    case DE = "deutschland", FR = "frankreich", AT = "oesterreich", CH = "schweiz", NL = "niederlande"
    case BE = "belgien", GB = "grossbritannien", IT = "italien", ES = "spanien", HR = "kroatien"
    var id: String { rawValue }
    var name: String { Locale.current.localizedString(forRegionCode: String(describing: self)) ?? rawValue.capitalized }

    var prompt: String {
        switch self {
        case .DE: L("Umweltplakette mit dem Kennzeichen abgleichen. Gebühren für Tunnel und Privatstraßen prüfen.")
        case .FR: L("Crit’Air für die Zielstadt prüfen. Wer bezahlt elektronische Maut ohne Schranke?")
        case .AT: L("In den Papieren die technisch zulässige Gesamtmasse prüfen. Vignette, GO-Maut und Streckenmaut vor der Auffahrt klären.")
        case .CH: L("Mit der Fahrzeugmasse prüfen, ob Vignette oder Schwerverkehrsabgabe passt. Anhänger separat prüfen.")
        case .NL: L("A24 bei Rotterdam geplant? e-TOL und Zahlungsfrist prüfen. Diesel-Zufahrt in der Zielstadt klären.")
        case .BE: L("Für Brüssel, Antwerpen und Gent die Registrierung des Mietkennzeichens jeweils separat prüfen.")
        case .GB: L("London und Schottland getrennt von Englands Clean Air Zones prüfen. Bei ausländischem Kennzeichen direkt die Stadt fragen.")
        case .IT: L("Vor der Fahrt in die Altstadt ZTL-Schilder und Zufahrtszeiten prüfen. Mautklasse mit Achsen und Höhe abgleichen.")
        case .ES: L("ZBE-Zufahrt für die Zielstadt und Registrierung ausländischer Kennzeichen vorab klären.")
        case .HR: L("Mautklasse anhand von Fahrzeughöhe, Achsen und Anhänger prüfen. Übernachtungsplatz vor Anreise bestätigen.")
        }
    }

    var localSource: (String, String)? {
        switch self {
        case .DE: ("Umweltbundesamt", "https://www.umweltbundesamt.de/themen/luft/luftschadstoffe/feinstaub/umweltzonen-in-deutschland")
        case .FR: ("Crit’Air", "https://www.certificat-air.gouv.fr/")
        case .AT: ("ASFINAG", "https://help.asfinag.at/vignette-und-streckenmaut/")
        case .CH: ("Via · BAZG", "https://via.nivel.bazg.admin.ch/shop/faq?topic=psva")
        case .NL: ("Milieuzones", "https://www.milieuzones.nl/en/veelgestelde-vragen")
        case .BE: ("Brussels LEZ", "https://www.lez.brussels/lez")
        case .GB: ("GOV.UK · Clean Air Zones", "https://www.gov.uk/clean-air-zones")
        default: nil
        }
    }

    var tollURL: String { "https://www.adac.de/reise-freizeit/maut-vignette/" + rawValue + "/" }
}

struct TravelCountries: View {
    @Binding var plan: TravelPlan
    let vehicle: VehicleProfile
    private var destination: TravelCountry {
        TravelCountry(rawValue: plan.destination ?? "") ?? TravelCountry.allCases.first {
            String(describing: $0).lowercased() == vehicle.countryCode
        } ?? .DE
    }

    var body: some View {
        Form {
            Section {
                Picker(L("Reiseland"), selection: Binding(get: { destination }, set: { plan.destination = $0.rawValue })) {
                    ForEach(TravelCountry.allCases.sorted { $0.name < $1.name }) { country in
                        Text(country.name).tag(country)
                    }
                }
                if let kg = vehicle.gvwrKg { LabeledContent(SpecField.gross.title, value: SpecField.gross.format(kg)) }
                Text(destination.prompt)
                if let (label, address) = destination.localSource { link(label, address) }
            }
            Section(L("Maut und Umweltzonen")) {
                link(L("Maut und Vignette · ADAC (DE)"), destination.tollURL)
                link(L("Zufahrtsregeln in Europa (EN)"), "https://www.urbanaccessregulations.eu/")
            }
            Section {
                Text(L("Darfst du hier übernachten? Prüfe Schilder, Gemeinderegeln und die Platzordnung. Vor dem Ausfahren der Markise oder Aufstellen von Stühlen ausdrücklich nachfragen."))
                link(L("Stellplatz oder Campingplatz · PiNCAMP (DE)"), "https://www.pincamp.de/magazin/ratgeber/fuer-einsteiger/campingplatz-stellplatz-vergleich")
            } header: {
                Text(L("Übernachten"))
            } footer: {
                Text(L("Planungshilfe, keine Freigabe. Regeln ändern sich. Prüfe vor Ort die aktuellen Angaben. Links öffnen externe Seiten."))
            }
        }.navigationTitle(L("Länderinfos"))
    }
    private func link(_ title: String, _ address: String) -> some View {
        Link(destination: URL(string: address)!) { Label(title, systemImage: "arrow.up.right.square") }
    }
}
