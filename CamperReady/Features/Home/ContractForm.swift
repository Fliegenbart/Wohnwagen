import Foundation
import PDFKit

/// PDFKit can put typed answers before the entire table. Use page geometry only
/// for likely forms. Keep native reading order for paragraphs and column text.
enum ContractForm {
    private static let words = regex(#"\S+"#)
    private static let hints = regex(#"mietende|miete bis|rückgabe|return|drop.off|terug|eindigt|inlever|kilometer|kaution|waarborg|borgsom|caution|deposit|retour|restitution|hoogte|Höhe:|Height:|Hauteur *:|Hoogte:|Kautionshöhe|Fahrzeugrückgabe|letzter tag|huurperiode|ramener le véhicule|nombre de km|kilom[ée]trage|d[ée]p[ôo]t de garantie|kilometer inklusiv|return date|drop.off|rückgabeort|inleverdatum"#)

    static func rows(on page: PDFPage, text: String) throws -> [ContractLine]? {
        let ns = text as NSString
        let bounds = page.bounds(for: .cropBox)
        guard ns.length <= 24_000, ns.length == page.numberOfCharacters, !bounds.isEmpty,
              hints.firstMatch(in: text, range: NSRange(location: 0, length: ns.length)) != nil ||
              ContractParser.parse([text]).isEmpty == false else { return nil }
        var spans: [ContractLine.Cell] = []
        for match in words.matches(in: text, range: NSRange(location: 0, length: ns.length)) {
            try Task.checkCancellation()
            guard let selection = page.selection(for: match.range) else { continue }
            let box = selection.bounds(for: page)
            if !box.isEmpty && box.width.isFinite && box.height.isFinite {
                let rect = CGRect(x: (box.minX - bounds.minX) / bounds.width,
                                  y: (box.minY - bounds.minY) / bounds.height,
                                  width: box.width / bounds.width, height: box.height / bounds.height)
                spans.append(.init(text: ns.substring(with: match.range), box: rect))
            }
        }
        return ContractLine.group(spans, pdf: true)
    }

    private static func regex(_ pattern: String) -> NSRegularExpression {
        try! NSRegularExpression(pattern: pattern, options: .caseInsensitive)
    }

    private static let date = #"(?:0?[1-9]|[12]\d|3[01])[./-](?:0?[1-9]|1[012])[./-](?:19|20)\d{2}"#
    private static let clock = #"(?:[01]?\d|2[0-3])[:h.][0-5]\d"#
    private static let timeWithUnit = clock + #"(?: *(?:[ap]m|Uhr|uur))?"#
    private static let window = timeWithUnit + #"(?: *(?:bis|to|à|tot|[-–—]) *"# + timeWithUnit + #")?"#
    private static let dateTime = regex(
        #"("# + date + #") (?:[àa]\.? )?("# + window + #")(?: \.?heure\.?| Summe Buchungstage:.*)?$"#
    )
    private static let returnLabel = regex(#"^(?:termine)?(?:fahrzeugrückgabe|rückgabe|letztertag|mietende|return(?:date|dateandtime)?|drop-?off|inleverdatum)(?:[*¹²³⁴]|\d)?[:.]?$"#)
    private static let dutchEnd = regex(#"\bhuurperiode eindigt op ("# + date + #")[ .…-]*om *("# + clock + #"\*? uur)\b"#)
    private static let dutchRange = regex(#"\bhuurperiode .*?t/m (?:\p{L}+ )?(\d{1,2}[-./]\d{1,2}[-./ ]20\d{2})$"#)
    private static let frenchEnd = regex(#"\bramener le véhicule le *: *("# + date + #" avant "# + clock + #")\b"#)
    private static let contact = regex(#"\b(?:"# + ContractField.breakdown.labelPattern + #") *: *(\+?[\d ()/.-]{6,30})$"#)
    private static let trip = regex(#"\bvrije km voor de gehele boeking (?:is )?:? *(\d{1,6}) km$"#)
    private static let km = regex(#"nombre de km défini par le contrat *: *(\d{1,6})(?: km)?$"#)
    private static let daily = regex(#"\( *(\d{1,5}) *km\) par jour"#)
    private static let total = regex(#"\( *(\d{1,6}) *km\) pendant toute la location"#)
    // Keep labelled pairs together, but stop before a neighbouring column.
    private static let splitDay = regex(#"^(?:rückgabedatum|return date|date de retour|inleverdatum)\s*[:;_ ]+("# + date + #")(?=\s|$)"#)
    private static let splitHour = regex(#"^(?:rückgabezeit|return time|heure de retour|inlevertijd)\s*[:;_ ]+("# + timeWithUnit + #")(?:$|\s+[\p{L} ]+:)"#)
    private static let hireDates = regex(#"^date of hire\s*:?\s*from\s*:?\s*"# + date + #"\s+to\s*:?\s*("# + date + #")$"#)
    private static let hireClocks = regex(#"^collect\s*/\s*return\s*:?\s*time\s*:?\s*"# + timeWithUnit + #"\s+time\s*:?\s*("# + timeWithUnit + #")$"#)
    private static let period = regex(#"^période de location\s*[:._ ]+"# + date + #"\s+"# + clock + #"\s*[-–]\s*("# + date + #")\s+("# + clock + #")[_ .]*$"#)
    private static let weekly = regex(#"^kilométrage\s*/\s*semaine\s*[:._ ]+(\d{1,5}\s*km)[_ .]*$"#)
    private static let nightly = regex(#"\b(?:anzahl )?km\s*/\s*nacht\s*:\s*(\d{1,5}\s*km)$"#)
    private static let namedCurrency = regex(#"^(?:kaution|security deposit|caution|waarborg)\s*\((?:in |en )?(CHF|EUR|GBP)\)\s*:\s*(\d{2,5})(?:\s+.{0,2}erhalten)?$"#)
    private static let metres = #"(\d[.,]\d{1,2}\s*m)"#
    private static let orderedDimensions = regex(
        #"^ma(?:ss|ß)e\s*\(\s*l\s*[x×]\s*b\s*[x×]\s*(?:h\s*\)[: ]*)?"# +
        metres + #"\s*[x×]\s*"# + metres + #"\s*[x×]\s*"# + metres + #"$"#)
    private static let heightEnd = regex(#"^h\s*\)\s*:?"#)
    private static let returnDetails = regex(
        #"^heure de retour(?: convenue)?\s*[:._… ]+("# + clock + #")\s+lieu de retour(?: convenu)?\s*[:._… ]+(\d{1,5}\s+\p{L}[\p{L}\d., ’'-]{3,88})$"#)
    private static let depositInForm = regex(
        #"^(?:un )?dépôt de garantie a été remis au propriétaire[^0-9]{0,80}\bmontant\s*[:._… ]+(\d{2,5}\s*(?:EUR|€|CHF))\s*$"#)
    private static let rentalRange = regex(
        #"^vanaf[ .…_]*("# + date + #")[ .…_]*tot[ .…_]*("# + date + #")[ .…_]*$"#)
    private static let twoRates = regex(
        #"^in de huurprijs inbegrepen (\d{1,5} kilometer per weekverhuur, \d{1,5} *km voor weekend)(?: of)?$"#)
    private static let station = regex(#"\brestitution du (?:camping-car|véhicule) .*à l['’]adresse suivante *:$"#)
    private static let guarantee = regex(#"euros *\( *(\d{1,6}(?:[.,]\d{2})? *€)"#)
    private static let dimension = regex(#"\b("# + [ContractField.height, .width, .length].map(\.labelPattern).joined(separator: "|")
        + #") *[:=] *(\d{1,4}(?:[.,]\d{1,3})? *(?:mm|cm|m|metres?|meters?|ft))\b"#)
    private static let dimensions: [(ContractField, NSRegularExpression)] = [ContractField.height, .width, .length].map {
        ($0, regex("^(?:" + $0.labelPattern + ")$"))
    }

    private static func groups(_ regex: NSRegularExpression, in row: String) -> [String]? {
        let ns = row as NSString
        guard let match = regex.firstMatch(in: row, range: NSRange(location: 0, length: ns.length)) else { return nil }
        return (1..<match.numberOfRanges).map { ns.substring(with: match.range(at: $0)) }
    }

    // Only pair dates with a return label on the very same visual row.
    private static func returnValue(_ row: String, context: String) -> String? {
        if let values = groups(dutchEnd, in: row) { return values.joined(separator: " ") }
        if let values = groups(dutchRange, in: row) { return values[0] }
        if let values = groups(frenchEnd, in: row) { return values[0] }
        guard let values = groups(dateTime, in: row), let start = row.range(of: values[0]) else { return nil }
        let label = row[..<start.lowerBound].lowercased().filter { !$0.isWhitespace }
        let frenchPeriod = ["−au.", "-au.", "−au", "-au", "au", "au."].contains(label)
            && context.contains("location") && context.contains("du ")
        guard frenchPeriod || groups(returnLabel, in: label) != nil else { return nil }
        return values.joined(separator: " ")
    }

    static func read(_ rows: [String], add: (ContractField, String, String) -> Void) {
        for (i, row) in rows.enumerated() where row.count <= 400 {
            if Task.isCancelled { return }
            if row.contains(where: \.isNumber) {
                let context = rows[max(0, i - 3)..<i].map { $0.prefix(400) }.joined(separator: " ").lowercased()
                let next = i + 1 < rows.count ? String(rows[i+1].prefix(300)) : ""
                if let day = groups(splitDay, in: row), let hour = groups(splitHour, in: next) {
                    add(.returnTime, day[0] + " " + hour[0], row + "\n" + next)
                }
                if let day = groups(hireDates, in: row), let hour = groups(hireClocks, in: next) {
                    add(.returnTime, day[0] + " " + hour[0], row + "\n" + next)
                }
                if let end = groups(period, in: row) { add(.returnTime, end.joined(separator: " "), row) }
                if let km = groups(weekly, in: row) { add(.mileage, km[0] + "/semaine", row) }
                if let km = groups(nightly, in: row) { add(.mileage, km[0] + "/Nacht", row) }
                if let price = groups(namedCurrency, in: row) {
                    add(.deposit, price.joined(separator: " "), row)
                }
                if let measures = groups(orderedDimensions, in: row),
                   row.lowercased().contains("h)") || groups(heightEnd, in: next) != nil {
                    let source = row.lowercased().contains("h)") ? row : row + "\n" + next
                    add(.length, measures[0], source)
                    add(.width, measures[1], source)
                    add(.height, measures[2], source)
                }
                if let details = groups(returnDetails, in: row) {
                    add(.returnTime, details[0], row)
                    add(.returnPlace, details[1], row)
                }
                if let amount = groups(depositInForm, in: row) { add(.deposit, amount[0], row) }
                if let range = groups(rentalRange, in: row),
                   context.contains("huur") || context.contains("duur") {
                    add(.returnTime, range[1], row)
                }
                if let rates = groups(twoRates, in: row), i + 1 < rows.count,
                   rows[i+1].lowercased().hasPrefix("midweek") {
                    add(.mileage, rates[0] + " of midweek", row + "\n" + rows[i+1])
                }
                if let time = returnValue(row, context: context) { add(.returnTime, time, row) }
                if let phone = groups(contact, in: row), phone[0].filter(\.isNumber).count >= 6 {
                    add(.breakdown, phone[0], row)
                }
                if let distance = groups(trip, in: row) { add(.mileage, distance[0] + " km voor de gehele boeking", row) }
                if let distance = groups(km, in: row) { add(.mileage, distance[0] + " km", row) }
                if let perDay = groups(daily, in: row) {
                    let block = rows[i...].prefix(5).prefix(while: { $0.count <= 400 }).joined(separator: "\n")
                    if let sum = groups(total, in: block) {
                        add(.mileage, perDay[0] + " km par jour, " + sum[0] + " km au total", block)
                    }
                }
                if let price = groups(guarantee, in: row), context.contains("chiffres") {
                    let block = rows[i...].prefix(5).prefix(while: { $0.count <= 400 }).joined(separator: "\n")
                    if block.localizedCaseInsensitiveContains("ce dépôt de garantie") {
                        add(.deposit, price[0], block)
                    }
                }
                if row.hasPrefix("Kautionshöhe:"), let price = groups(ContractParser.formDeposit, in: row), row.hasSuffix(price[0]) {
                    add(.deposit, price[0], row)
                }
                readDimensions(row, add: add)
            }
            if groups(station, in: row) != nil, i + 1 < rows.count {
                let address = rows[i + 1]
                if address.first?.isNumber == true, address.contains(where: \.isLetter), !address.contains(":") {
                    add(.returnPlace, address, row + "\n" + address)
                }
            }
        }
    }

    private static func readDimensions(_ row: String, add: (ContractField, String, String) -> Void) {
        guard row.contains(":") || row.contains("=") else { return }
        let ns = row as NSString
        let matches = dimension.matches(in: row, range: NSRange(location: 0, length: ns.length))
        guard matches.count >= 2 else { return }
        // Reject unrelated prefixes, unlabelled alternatives and trailing qualifiers.
        let remainder = dimension.stringByReplacingMatches(in: row, range: NSRange(location: 0, length: ns.length), withTemplate: "")
        guard remainder.allSatisfy({ $0.isWhitespace || "•·,;|/".contains($0) }) else { return }
        var values: [ContractField: String] = [:]
        for match in matches {
            let label = ns.substring(with: match.range(at: 1))
            guard let field = dimensions.first(where: { groups($0.1, in: label) != nil })?.0,
                  values[field] == nil else { return }
            values[field] = ns.substring(with: match.range(at: 2))
        }
        for (field, _) in dimensions {
            if let value = values[field] { add(field, value, row) }
        }
    }
}
