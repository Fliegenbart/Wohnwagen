import SwiftUI

enum CampTopic: String, CaseIterable, Identifiable {
    case water, power, toilet, gas, heat
    var id: String { rawValue }
    var title: String {
        switch self {
        case .water: L("Wasser")
        case .power: L("Strom")
        case .toilet: L("Toilette")
        case .gas: L("Gas")
        case .heat: L("Heizung")
        }
    }
    var issue: String {
        switch self {
        case .water: L("Kein Wasser")
        case .power: L("Kein Strom")
        case .toilet: L("Kassette klemmt")
        case .gas: L("Gasgeruch")
        case .heat: L("Heizung bleibt kalt")
        }
    }
    var icon: String {
        switch self {
        case .water: "drop.fill"
        case .power: "bolt.fill"
        case .toilet: "toilet.fill"
        case .gas: "flame.fill"
        case .heat: "thermometer.medium"
        }
    }
    var color: Color {
        switch self {
        case .water: AppTheme.skySoft
        case .power: AppTheme.sunSoft
        case .toilet: AppTheme.mintSoft
        case .gas: AppTheme.coralSoft
        case .heat: AppTheme.sandSoft
        }
    }
    var steps: [String] {
        switch self {
        case .water:
            [
                L("Einfüllstutzen am Wassersymbol erkennen. Beschriftung prüfen und nur Trinkwasser mit einem sauberen Trinkwasserschlauch einfüllen."),
                L("Tankstand am Bedienfeld prüfen. Pumpe nach Einweisung einschalten, Wasserhahn kurz öffnen und wieder schließen.")
            ]
        case .power:
            [
                L("Stromsäule und Platznummer abgleichen. Lass dir vom Platzpersonal Anschluss und zulässige Leistung zeigen."),
                L("Blauen Campingstecker und Kabel auf Schäden prüfen. Kabel ganz abrollen. Nur nach Einweisung anschließen und vor Abfahrt trennen.")
            ]
        case .toilet:
            [
                L("Vor dem Herausnehmen der Kassette den Schieber an der Toilettenschüssel ganz schließen. Außenklappe öffnen und Kassette wie gezeigt entriegeln."),
                L("Am WC-Entsorgungspunkt den Ausguss ausschwenken, Deckel abnehmen und langsam leeren. Verschließen, wieder einsetzen und Hände waschen.")
            ]
        case .gas:
            [
                L("Lass dir am Flaschenkasten zeigen, welche Flasche angeschlossen ist und wo die Absperrung sitzt. Betriebsart für die Fahrt mit dem Vermieter klären."),
                L("Lüftungsöffnungen frei halten. Anschlüsse und Regler bei Unsicherheit vom Fachpersonal prüfen lassen.")
            ]
        case .heat:
            [
                L("Am Bedienfeld Raumheizung und Warmwasser unterscheiden. Energiequelle nach Einweisung wählen und die Wunschtemperatur einstellen."),
                L("Warmluftauslässe frei halten. Bei einer Störung den Code am Display fotografieren und die Geräteanleitung bereithalten.")
            ]
        }
    }

    var checks: [(String,String)] {
        switch self {
        case .water:
            [
                (L("Zeigt der Tank Wasser an?"),
                 L("Füllstand prüfen und bei Bedarf Trinkwasser nachfüllen. Die Pumpe nicht trocken laufen lassen.")),
                (L("Ist die Wasserpumpe eingeschaltet?"),
                 L("Pumpensymbol am Bedienfeld suchen. Nur wie bei der Übergabe gezeigt einschalten."))
            ]
        case .power:
            [
                (L("Geht die Innenbeleuchtung?"),
                 L("Am Display die Bordbatterie und den 12-V-Hauptschalter prüfen. Nichts öffnen.")),
                (L("Zeigt das Display Landstrom an?"),
                 L("Die Steckdosen können externen Strom benötigen. Lass die Säule vom Platzpersonal prüfen."))
            ]
        case .toilet:
            [(L("Ist der Schieber ganz geschlossen?"),
              L("Schieber an der Schüssel nach Anleitung schließen. Nicht an der Kassette ziehen oder hebeln."))]
        case .heat:
            [
                (L("Ist die Raumheizung gewählt?"),
                 L("Betriebsart prüfen. Warmwasser allein heizt den Innenraum nicht.")),
                (L("Liegt die Wunschtemperatur über der Raumtemperatur?"),
                 L("Wunschtemperatur anpassen und die Anlaufzeit laut Anleitung abwarten."))
            ]
        case .gas: []
        }
    }
}

struct FieldGuideView: View {
    let topic: CampTopic
    let contact: String
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                if topic == .gas { GasWarning() }
                CamperDiagram(topic: topic)
                ForEach(Array(topic.steps.enumerated()), id: \.offset) { index, text in
                    HStack(alignment: .top, spacing: 12) {
                        Text(String(index+1)).bold().foregroundStyle(.white).frame(width: 28, height: 28).background(AppTheme.petrol, in: Circle())
                        Text(text).fixedSize(horizontal: false, vertical: true)
                    }
                }
                Text(L("Beispielzeichnung. Die Einweisung und die Anleitung deines Modells gehen vor.")).font(.footnote).foregroundStyle(AppTheme.mutedInk)
                if topic != .gas {
                    NavigationLink { TroubleView(topic: topic, contact: contact) } label: {
                        Label(topic.issue, systemImage: "lifepreserver").foregroundStyle(.white).frame(maxWidth: .infinity, minHeight: 40)
                    }.buttonStyle(.borderedProminent)
                }
            }.padding(20)
        }.background(AppTheme.canvas).navigationTitle(topic.title)
    }
}

struct GasWarning: View {
    var body: some View {
        Label(L("Bei Gasgeruch sofort alle ins Freie bringen. Keine Flammen, Schalter oder Telefone im Fahrzeug benutzen. Aus sicherer Entfernung den Notruf wählen, in der EU 112. Draußen bleiben, bis Fachkräfte Entwarnung geben."), systemImage: "exclamationmark.triangle.fill")
            .font(.subheadline.bold()).padding().foregroundStyle(AppTheme.ink)
            .background(AppTheme.redSoft, in: RoundedRectangle(cornerRadius: 16))
    }
}

struct TroubleView: View {
    let topic: CampTopic
    let contact: String
    @State private var index = 0
    @State private var advice: String?

    var body: some View {
        List {
            if topic == .gas { GasWarning().listRowInsets(EdgeInsets()) }
            else {
                Section {
                    Text(L("Nur bei sicher abgestelltem Fahrzeug. Bei Gasgeruch, Rauch oder Alarm sofort raus und aus sicherer Entfernung den Notruf wählen.")).font(.subheadline)
                }
                if index < topic.checks.count {
                    Section {
                        Text(topic.checks[index].0).font(.headline)
                        if let advice {
                            Text(advice)
                            Button(L("Weiter prüfen")) { next() }
                        } else {
                            Button(L("Ja")) { next() }
                            Button(L("Nein oder unsicher")) { advice = topic.checks[index].1 }
                        }
                    }
                }
                Section {
                    Text(L("Problem bleibt? Keine Reparaturversuche. Standort, Modell und Fehlercode für den Vermieter oder die Pannenhilfe bereithalten."))
                    if !contact.isEmpty { Text(contact).bold().textSelection(.enabled) }
                }
                if index > 0 || advice != nil { Button(L("Neu beginnen")) { index = 0; advice = nil } }
            }
        }.navigationTitle(topic.issue)
    }

    private func next() { index += 1; advice = nil }
}
