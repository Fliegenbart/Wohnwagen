import Foundation

/// Small supervised nearest-neighbour classifier. Training data is fixed, never user text.
/// Character trigrams tolerate OCR noise and compounds without a tokenizer or a network.
enum ContractIntelligence {
    enum Label: CaseIterable {
        case end, start, deposit, distance, height, width, length, other

        var examples: String {
            switch self {
            case .end:
                return "Mietende|Ende der Miete|Miete bis|Miete bis Datum|Rückgabe|Rückgabedatum|Rückgabetermin|Rückgabe des Fahrzeugs|Fahrzeugrückgabe|Rücknahme am|Rückreise|letzter Miettag|Mietzeit bis|return|return date|vehicle return|return date and time|hire ends|hire to|drop off|drop off date|date of return|end of hire|restitution du véhicule|retour|date de retour|fin de location|ramener le véhicule le|retour prévu le|inleverdatum|einde huurperiode|huurperiode eindigt op|en eindigt op|terugbrengen|terugkomst|inleveren op|retourdatum"
            case .start:
                return "Mietbeginn|Miete ab|Abholung|Fahrzeugübernahme|Übernahme|Beginn der Miete|hire from date|hire from|pick up date|collection date|date of departure|début de location|départ|prise en charge|huurperiode gaat in|afhalen|vertrek"
            case .deposit:
                return "Kaution|Höhe der Kaution|Barkaution|Kautionsbetrag|Kautionshöhe|Mietkaution|Mietsicherheit|Sicherheitsleistung|Kaution bei Abholung|Kaution bei Mietantritt|Kaution bei Mietantritt in bar zu hinterlegen|security deposit|damage deposit|refundable security bond|security bond|caution|montant de la caution|dépôt de garantie|waarborgsom|waarborg|borgsom|borg"
            case .distance:
                return "Freikilometer|Tagesmiete inkl|Inklusiv km tag|inklusive Kilometer|Kilometer frei|Inklusivkilometer|Inklusiv km pro Tag|Freikilometer pro Miettag|included mileage|mileage included|included miles|mileage allowance|kilométrage inclus|kilomètres compris|nombre de km défini par le contrat|vrije kilometers|inbegrepen kilometers|in huurprijs inbegrepen zijn|in de huurprijs inbegrepen"
            case .height: return "Fahrzeughöhe|Gesamthöhe|Höhe|vehicle height|overall height|height|hauteur du véhicule|hauteur|voertuighoogte|hoogte"
            case .width: return "Fahrzeugbreite|Gesamtbreite|Breite|vehicle width|overall width|width|largeur du véhicule|largeur|breedte"
            case .length: return "Fahrzeuglänge|Gesamtlänge|Länge|vehicle length|overall length|length|longueur du véhicule|longueur|lengte"
            case .other:
                return "booking deposit|non refundable deposit|rental deposit|return of security deposit|return address|return location|return mileage|mileage on return|odometer|Kaution zurück|Kautionsrückzahlung|Kaution fällig|Mehrkilometer|Kilometerstand bei Rückgabe|Rückgabeort|Rückgabestation|Rückgabe der Kaution|Anzahlung|Mietpreis|Selbstbeteiligung|Datum|Preis|Zahlung|Tagesmiete|Tankinhalt|prix de la location|frais|kilomètres supplémentaires|huurprijs|eigen risico|terugbetaling waarborg"
            }
        }
    }

    private static func grams(_ text: String) -> Set<String> {
        let letters = text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "en_US_POSIX"))
            .filter(\.isLetter)
        let chars = Array("^" + letters + "$")
        return Set((0..<max(0, chars.count - 2)).map { String(chars[$0...($0 + 2)]) })
    }

    private static let model = Label.allCases.flatMap { label in
        label.examples.split(separator: "|").map { (label, grams(String($0))) }
    }

    static func predict(_ text: String) -> Label? {
        let features = grams(text)
        guard (3...55).contains(features.count) else { return nil }
        var best: [Label: Double] = [:]
        for (label, example) in model {
            let similarity = Double(features.intersection(example).count) / sqrt(Double(features.count * example.count))
            best[label] = max(best[label, default: 0], similarity)
        }
        let ranked = best.sorted { $0.value > $1.value }
        guard let first = ranked.first, first.value >= 0.62, first.value - ranked[1].value > 0.10 else { return nil }
        return first.key
    }

    private static func regex(_ raw: String) -> NSRegularExpression {
        try! NSRegularExpression(pattern: raw, options: .caseInsensitive)
    }
    private static let date = regex(#"(?<!\d)(0?[1-9]|[12]\d|3[01])([./-])(0?[1-9]|1[012])\2(20\d{2})(?!\d)"#)
    private static let time = regex(#"(?<![\d.,])(?:[01]?\d|2[0-3])(?:[:hu.]| h )[0-5]\d(?:\s*(?:am|pm)\b)?(?!\d)"#)
    private static let measure = regex(#"(?<![\d.,])\d{1,4}(?:[.,]\d{1,3})?\s*(?:mm|cm|m|ft)\b"#)
    private static let amount = regex(#"(?:[€£$]|EUR|GBP|CHF|USD)\s*\d{1,6}(?:[.,'’ ]\d{3})?(?:[.,](?:\d{2}|--?))?|\d{1,6}(?:[.,'’ ]\d{3})?(?:[.,](?:\d{2}|--?))?\s*(?:[€£$]|EUR|GBP|CHF|USD|Euro)"#)
    private static let allowance = regex(#"\b\d{1,6}\s*(?:km(?:['’]s)?|miles|kilometers?)\b(?:\s*(?:/|per |pro |par |je )\s*(?:miettag|tag|day|jour|dag|week|woche))?|\b(?:unlimited|onbeperkt|unbegrenzt|illimité)\b"#)
    private static let reject = regex(#"\b(?:ohne|keine?|nicht|rückzahlung|entfällt|statt|wahlweise|oder|bzw|optional|alternativ|abzüglich|reduziert|self|no|or|not|non.refundable|waived|without|refund|refunded|geen|niet|zonder|ofwel|sans|pas|ou|remboursée)\b"#)
    private static let endLabel = regex(#"\b(?:mietende|miete bis|fahrzeugrückgabe|rückgabe|return date|drop.off|ramener le véhicule le|eindigt op|date de retour|inleverdatum)\b"#)
    private static let deadline = regex(#"(?i)\b(?:bis(?: spätestens)?|spätestens|no later than|by|avant|au plus tard|uiterlijk)\s*$"#)
    private static let pairedHeaders = regex(#"^(?:abholung\s+rückgabe|pick.?up\s+(?:return|drop.off)|départ\s+retour|afhalen\s+inleveren)$"#)
    private static let pairedAnswers = regex(#"^(?:\d{1,2}[./-]\d{1,2}[./-]20\d\d\s+\d{1,2}[:h]\d{2}\s*){2}$"#)
    private static let fees = regex(#"\b(?:pro|je|per|tag|taglich|day|dépenses|raten|zahlung|erstattung|abzug|deductible|jeweils|zusätzlich|gebühr|erstattet)\b"#)
    private static let countSuffix = regex(#"(?i)^\s*(?:anzahl der tage|tage|days|additional driver)\b"#)

    private static func matches(_ pattern: NSRegularExpression, _ text: String) -> [Range<String.Index>] {
        pattern.matches(in: text, range: NSRange(text.startIndex..., in: text)).compactMap { Range($0.range, in: text) }
    }

    static func validDate(in text: String) -> Bool {
        guard let match = date.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) else { return false }
        let parts = [1,3,4].compactMap { Int((text as NSString).substring(with: match.range(at: $0))) }
        return parts.count == 3 && DateComponents(calendar: Calendar(identifier: .gregorian),
                                                 year: parts[2], month: parts[1], day: parts[0]).isValidDate
    }

    /// The model assigns a role only. Every proposed value has to be present in the
    /// source row and match a constrained type. Never infer a currency or a unit.
    static func candidates(_ rows: [String], layout: [ContractLine], missing: Set<ContractField>,
                           add: (ContractField,String,String) -> Void) {
        guard !missing.isEmpty else { return }
        for (index,row) in rows.enumerated() where row.count <= 200 {
            if Task.isCancelled { return }
            guard row.contains(where: \.isNumber) || row.localizedCaseInsensitiveContains("onbeperkt"),
                  matches(reject,row).isEmpty else { continue }
            let dates = matches(date,row)
            if !dates.isEmpty {
                guard missing.contains(.returnTime), let last = dates.last else { continue }
                let left = String(row[..<last.lowerBound])
                let start = matches(endLabel,left).last?.lowerBound ?? left.startIndex
                let prefix = String(left[start...])
                var role = predict(prefix)
                var evidence = row
                // Paired column headers and answers, e.g. collection | return.
                if role != .end, index > 0, index < layout.count, layout[index].columns.count >= 2 {
                    let headers = layout[index-1], values = layout[index]
                    if headers.columns.count >= 2,
                       headers.box.minY - values.box.maxY < max(0.04, values.box.height * 2),
                       let cell = values.columns.first(where: { $0.text.contains(row[last]) }),
                       let label = headers.columns.first(where: { predict($0.text) == .end }),
                       abs(label.box.minX - cell.box.minX) < 0.06,
                       predict(headers.columns[0].text) == .start,
                       matches(date, cell.text).count == 1, dates.count == 2 {
                        role = .end
                        evidence = headers.text + "\n" + row
                    }
                }
                // Some forms print both labels above a pair of date/time columns.
                // Require matching order, a tight vertical gap and exactly two pairs.
                if role != .end, dates.count == 2, index > 0, index < layout.count,
                   layout[index-1].box.minY - layout[index].box.maxY < 0.036,
                   matches(pairedHeaders,rows[index-1]).count == 1,
                   matches(pairedAnswers,row).count == 1 {
                    role = .end
                    evidence = rows[index-1] + "\n" + row
                }
                let suffix = String(row[last.upperBound...])
                let tail = evidence == row ? suffix : String(suffix.prefix(while: { !$0.isLetter || "hHuU".contains($0) }))
                let clocks = matches(time,tail)
                guard role == .end, clocks.count <= 1, validDate(in: String(row[last])),
                      !prefix.lowercased().contains("kaution"), !tail.contains("€") else { continue }
                var answer = String(row[last])
                if let clock = clocks.first {
                    let separator = tail[..<clock.lowerBound]
                    guard separator.count < 24, !separator.contains(where: \.isNumber) else { continue }
                    // A deadline or a window must never turn into an exact appointment.
                    let intro = String(separator)
                    if let boundary = matches(deadline, intro).first {
                        answer += " " + intro[boundary].trimmingCharacters(in: .whitespaces)
                    } else if separator.range(of: #"(?i)\b(?:ab|from|vanaf|après|nach|between|zwischen|tuss[eé]n)\b"#, options: .regularExpression) != nil {
                        continue
                    }
                    answer += " " + tail[clock]
                } else if tail.contains(where: \.isNumber) && matches(countSuffix,tail).isEmpty { continue }
                add(.returnTime,answer,evidence)
                continue
            }
            if missing.contains(.deposit), row.count < 100 {
                let prices = matches(amount,row)
                if prices.count == 1, let price = prices.first {
                    let before = String(row[..<price.lowerBound]), after = String(row[price.upperBound...])
                    if !before.contains(where: \.isNumber), after.trimmingCharacters(in: CharacterSet(charactersIn:" .,-")).isEmpty,
                       predict(before) == .deposit, matches(fees,before).isEmpty, !before.contains("/"), !before.contains("%") {
                        add(.deposit,String(row[price]),row)
                    }
                }
            }
            if missing.contains(.mileage), let range = matches(allowance,row).first {
                let before = String(row[..<range.lowerBound])
                if predict(before) == .distance && !before.contains(where: \.isNumber) && !before.contains("€")
                    && matches(allowance,row).count == 1 {
                    var value = String(row[range])
                    if before.lowercased().contains("tagesmiete"), !value.contains("/") {
                        value += "/Tag"
                    }
                    add(.mileage,value,row)
                }
            }
            let cells = index < layout.count ? layout[index].columns.map(\.text) : [row]
            for cell in cells {
                guard let range = matches(measure,cell).first else { continue }
                let prefix = String(cell[..<range.lowerBound])
                guard !prefix.contains(where: \.isNumber), !cell[range.upperBound...].contains(where: \.isNumber) else { continue }
                let field: ContractField
                switch predict(prefix) {
                case .height: field = .height
                case .width: field = .width
                case .length: field = .length
                default: continue
                }
                if missing.contains(field) { add(field,String(cell[range]),row) }
            }
        }
    }
}
