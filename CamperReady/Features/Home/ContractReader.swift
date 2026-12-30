import Foundation
import PDFKit
import Vision
import VisionKit

enum ContractField: String, CaseIterable, Identifiable {
    case height, width, length, returnTime, returnPlace, deposit, mileage, fuel, breakdown
    var id: String { rawValue }

    var title: String {
        switch self {
        case .height: L("Fahrzeughöhe")
        case .width: L("Fahrzeugbreite")
        case .length: L("Fahrzeuglänge")
        case .returnTime: L("Rückgabetermin")
        case .returnPlace: L("Rückgabeort")
        case .deposit: L("Kaution")
        case .mileage: L("Freikilometer")
        case .fuel: L("Tankregelung")
        case .breakdown: L("Pannenhilfe")
        }
    }

    var labelPattern: String {
        switch self {
        case .height: return #"(?:fahrzeug|gesamt)?höhe|(?:vehicle |overall )?height|hauteur(?: totale| du véhicule)?|(?:voertuig|totale )?hoogte"#
        case .width: return #"(?:fahrzeug|gesamt)?breite|(?:vehicle |overall )?width|largeur(?: totale| du véhicule)?|(?:voertuig|totale )?breedte"#
        case .length: return #"(?:fahrzeug|gesamt)?länge|(?:vehicle |overall )?length|longueur(?: totale| du véhicule)?|(?:voertuig|totale )?lengte"#
        case .returnTime: return #"(?:fahrzeug)?rückgabe(?:termin|datum|zeit| am| bis)?|mietende|return(?: date and time| date| time| by)?|drop[- ]off(?: date| time)?|date de retour|heure de retour|restitution|retour|inlever(?:datum|tijd|en)|terugbrengen"#
        case .returnPlace: return #"rückgabe(?:ort|station|adresse)|(?:return|drop[- ]off) (?:location|station|address)|(?:lieu|adresse|agence) de (?:retour|restitution)|inlever(?:locatie|adres|plaats)|retourlocatie"#
        case .deposit: return #"(?:sicherheits)?kaution|kautionshöhe|mietsicherheit|sicherheitsleistung|security deposit|damage deposit|d[ée]p[ôo]t de garantie|caution|borg(?:som)?|waarborg(?:som)?"#
        case .mileage: return #"freikilometer|frei[- ]?km|inklusi(?:ve )?kilometer|kilometer inkl(?:usive)?\.?|included (?:mileage|miles|kilometres|kilometers|km)|(?:km|miles|kilometres|kilometers) included|mileage allowance|kilométrage inclus|km inclus|vrije kilometers|inbegrepen (?:km|kilometers)|kilometers inbegrepen"#
        case .fuel: return #"tankregelung|tankfüllung bei rückgabe|fuel policy|fuel on return|politique de carburant|carburant au retour|tankregeling|brandstofbeleid"#
        case .breakdown: return #"pannen(?:dienst|hilfe|nummer|hotline)|roadside assistance|breakdown(?: assistance| number| hotline)?|assistance dépannage|dépannage|pechhulp(?:nummer)?"#
        }
    }

    var validation: String? {
        switch self {
        case .height, .width, .length: return #"^\d{1,4}(?:[.,]\d{1,3})?\s*(?:mm|cm|m|metres?|meters?|ft)\b"#
        case .returnTime: return #"(?:\d{1,4}[./-]\d{1,2}[./-]\d{1,4}|\d{1,2}[:h]\d{2}|\d{1,2}\s*(?:uhr|am|pm)\b)"#
        case .returnPlace: return #"\p{L}{2}"#
        case .deposit: return nil // Currency and amount are captured together in the clause rules.
        case .mileage: return #"\d\s*(?:km|kilomet\w*|miles?|mi)\b|unlimited|unbegrenzt|illimité|onbeperkt"#
        case .fuel: return #"voll|full|plein|vol\b|empty|leer|vide|same|identique|gleich|zelfde|%|[0-9]/[0-9]"#
        case .breakdown: return #"^\+?[\d ()/.-]{6,30}$"#
        }
    }
}

struct ContractSuggestion: Identifiable {
    let field: ContractField
    let page: Int
    let evidence: String
    var value: String
    var inferred = false
    var fromPhoto = false
    var needsReview = false
    var preview: Data?
    var id: String { field.rawValue + "-" + String(page) + "-" + evidence }
}

struct ContractPage {
    var layout: [ContractLine] = []
    var source: ContractSource?
    var verifiedReturns: Set<String>?
    let text: String
    let visualRows: [String]?
    // nil denotes native PDF text. For OCR, only amounts repeated in a second reading qualify.
    let verifiedDeposits: Set<String>?

    init(_ text: String, visualRows: [String]? = nil, verifiedDeposits: Set<String>? = nil) {
        self.text = text
        self.visualRows = visualRows
        self.verifiedDeposits = verifiedDeposits
    }
}

enum ContractParser {
    private static func regex(_ pattern: String) -> NSRegularExpression {
        try! NSRegularExpression(pattern: pattern, options: .caseInsensitive)
    }

    private static let labels = ContractField.allCases.map { $0.labelPattern }.joined(separator: "|")
    private static let patterns = ContractField.allCases.compactMap { field -> (ContractField, NSRegularExpression, NSRegularExpression)? in
        guard let validation = field.validation else { return nil }
        return (field, regex(#"^\s*(?:"# + field.labelPattern + #")(?=\s|[:=–-]|$)\s*[:=–-]?\s*"#), regex(validation))
    }
    private static let another = regex(#"\b(?:"# + labels + #")\s*[:=]"#)
    private static let number = #"(?:\d{1,3}(?:[.,'’ ]\d{3}){1,2}|\d{1,7})(?:[,.](?:\d{2}|[-–]{1,2}))?"#
    private static let currency = #"(?:[€£$]|euros?|EUR|GBP|CHF|USD|Frs?\.?)"#
    private static let amount = #"(?:"# + currency + #" *"# + number + #"|"# + number + #" *"# + currency + #")(?!\w|[.,]\d)"#
    private static let deposit = regex(
        #"\b(?:"# + ContractField.deposit.labelPattern + #")\b\)? *(?:(?:in höhe von|beträgt|von|of|is|de|van|bedraagt|s’élève à|ist|amounts to|est de) *)?[:=–-]? *("# + amount + #")"#
    )
    private static let ambiguousPrice = regex(#"^(?: *[(,]? *(?:bzw\.|reduziert|alternativ|wahlweise|reduced|réduit|verlaagd|abzüglich)| *[/+]| *(?:bis|oder|or|ou|of|per|pro|par|je)\b| *(?:to|à|[-–]) *[€£$\d]| *(?:to|à) *(?:EUR|GBP|CHF|USD) *\d| *\d+ *[€£$])"#)
    private static let negation = regex(#"\b(?:(?:rückzahlung|rückgabe|erstattung) der|refund of|return of|keine?|keinen|ohne|nicht|no|not|without|geen|niet|sans|pas de|aucune?) *(?:eine? |a |de |een )?$"#)
    private static let zeroFraction = regex(#"[.,](?:00|[-–]{1,2})(?!\d)"#)

    private static let allowance = #"\d{1,6} *(?:km|kilometers?|miles?)\b(?: *(?:/|je |pro |per |par |a ) *(?:miettag|tag|woche|day|week|jour|semaine|dag)\b)?"#
    static let formDeposit = regex(#"^Kautionshöhe: (?:des )?(?:nebenstehenden|folgenden) Betrags zu leisten ist\. ("# + amount + #")(?= |$)"#)
    private static let formReturn = regex(#"^Huurperiode eindigt op [.… _0-9-]+ om ((?:[01]?\d|2[0-3]):[0-5]\d\*? uur)(?= |$)"#)

    // Capture only the applicable clause. Keep period, geography and tiered rates intact.
    private static let clauses: [(ContractField, NSRegularExpression)] = [
        (.deposit, deposit),
        (.mileage, regex(#"\b(?:inklusive|inkl\.|einschließlich|includes?|including|inclus|inbegrepen) +("# + allowance + #"(?:, *"# + allowance + #")?)(?! *(?:extra|zusätzlich|supplémentaires|/|pro\b|per\b|par\b))"#)),
        (.mileage, regex(#"\b(\d{1,6} *km */ *(?:tag|woche) frei(?: \(oder nach Vereinbarung\))?)"#)),
        (.mileage, regex(#"\b(\d{1,6} *(?:km|kilometers?|miles?) +(?:per |pro |je )?(?:dag|week|tag|woche) +(?:vrij|frei|inbegrepen|inklusive))\b"#)),
        (.mileage, regex(#"\b(?:rates?|prices?|charges?) (?:quoted )?include:? *[•*-]? *(\d{1,6} (?:miles|km)(?: in the [A-Z]{2,3})? per (?:hired |rental )?(?:day|week))\b"#)),
        (.mileage, regex(#"\bmileage limited to (\d+ miles for up to \d+[- ]nights?, *\d+(?: miles)? for stays longer than \d+ nights?)\b"#)),
        (.fuel, regex(#"\b((?:muss|müssen|ist|sind) vollgetankt (?:zurück(?:gegeben|gebracht)|zurück(?:zugeben|zubringen))(?: werden)?|bringt (?:es|das Fahrzeug) vollgetankt(?: mit (?:Ad ?Blue und )?Diesel)? zurück)\b"#)),
        (.fuel, regex(#"\b(must be returned (?:to us )?with (?:a full tank of fuel|the same (?:amount|level) of fuel)|fuel tank (?:is|will be) full and must be returned (?:to us )?full)\b"#)),
        (.fuel, regex(#"\b(doit (?:être rendu|restituer)(?: le (?:camping-car|véhicule))? avec (?:le plein de carburant|le réservoir de carburant plein))\b"#)),
        (.fuel, regex(#"\b(met een volle brandstoftank (?:te )?worden (?:geretourneerd|ingeleverd))\b"#)),
        (.returnTime, regex(#"\brückgabe (am letzten (?:miet)?tag bis (?:spätestens )?(?:[01]?\d|2[0-3])[.:][0-5]\d uhr)\b"#)),
        (.returnTime, regex(#"\breturn time is (between (?:[01]?\d|2[0-3]):[0-5]\d(?: [ap]m)? (?:and )?(?:[01]?\d|2[0-3]):[0-5]\d(?: [ap]m)?)\b"#)),
        (.returnTime, regex(#"\bramener le véhicule le *: *(avant (?:[01]?\d|2[0-3])h[0-5]\d)\b"#))
    ]

    static func parse(_ pages: [String]) -> [ContractSuggestion] {
        parse(pages.map { ContractPage($0) })
    }

    static func depositKey(_ value: String) -> String {
        let key = value.lowercased()
        return zeroFraction.stringByReplacingMatches(in: key, range: NSRange(key.startIndex..., in: key), withTemplate: "")
            .filter { !$0.isWhitespace }
    }

    static func parse(_ pages: [ContractPage]) -> [ContractSuggestion] {
        var result: [ContractSuggestion] = []
        var seen = Set<String>()
        for (page, input) in pages.enumerated() {
            let lines = input.text.prefix(100_000).split(whereSeparator: \.isNewline).map {
                $0.split(whereSeparator: \.isWhitespace).joined(separator: " ")
            }
            var inferred = false
            func add(_ field: ContractField, _ value: String, _ evidence: String) {
                guard result.count < 80, !value.isEmpty, value.count <= 120 else { return }
                let value = field == .returnTime ? value.trimmingCharacters(in: CharacterSet(charactersIn: "_ ")) : value
                var key = value.lowercased()
                if field == .returnPlace {
                    let cleaned = value.trimmingCharacters(in: CharacterSet(charactersIn: " .:_-…"))
                    if cleaned.isEmpty || cleaned.range(of: #"(?i)^(?:convenu[e]?|prévu[e]?|agreed|vereinbart|afgesproken|comme au départ)$"#, options: .regularExpression) != nil { return }
                }
                if field == .returnTime {
                    if value.isEmpty || value.range(of: #"\p{L}[\p{L} ]+:"#, options: .regularExpression) != nil { return }
                    if evidence.range(of: #"(?i)(?:rückgabe (?:der )?kaution|return of (?:the )?deposit|rückzahlung|kilometerstand|mileage on return)"#, options: .regularExpression) != nil { return }
                    if value.range(of: #"\d{1,2}[./-]\d{1,2}[./-]20\d\d"#, options: .regularExpression) != nil,
                       !ContractIntelligence.validDate(in: value) { return }
                    if let verified = input.verifiedReturns, !verified.contains(key) { return }
                    if input.verifiedDeposits != nil && !ContractIntelligence.validDate(in: value),
                       value.range(of: #"^\s*\d{1,2}[:h.]\d{2}\s*(?:uhr|uur|am|pm)?\s*$"#, options: [.regularExpression,.caseInsensitive]) != nil,
                       !evidence.localizedCaseInsensitiveContains("heure de retour"),
                       input.text.range(of: #"(?i)übernahme|abholung|pick.up|hire from|collection|départ|afhalen"#, options: .regularExpression) != nil { return }
                }
                if field == .deposit {
                    key = depositKey(value)
                    if let verified = input.verifiedDeposits {
                        guard verified.contains(key) else { return }
                        // A lone currency glyph at the edge of a scan was consistently misread
                        // at both scales. Require context or a written currency on that row.
                        if value.contains(where: { "€£$".contains($0) }),
                           evidence.split(whereSeparator: \.isNewline).contains(where: {
                               $0.trimmingCharacters(in: CharacterSet(charactersIn: " .;:")) == value
                           }) { return }
                    }
                }
                guard seen.insert(field.rawValue + ":" + key).inserted else { return }
                result.append(ContractSuggestion(field: field, page: page + 1, evidence: evidence, value: value,
                                                 inferred: inferred, fromPhoto: input.verifiedDeposits != nil))
            }

            ContractForm.read(input.visualRows ?? lines, add: add)
            let hasDatedReturn = result.contains { $0.page == page + 1 && $0.field == .returnTime }

            for (index, line) in lines.enumerated() where !line.isEmpty && line.count <= 400 {
                if result.count >= 80 || Task.isCancelled { return result }
                let next = index + 1 < lines.count ? String(lines[index + 1].prefix(220)) : ""
                let range = NSRange(line.startIndex..., in: line)
                // In some PDF forms, labels, placeholders and the printed value occupy separate rows.
                if line.hasPrefix("Kautionshöhe:") || (!hasDatedReturn && line.hasPrefix("Huurperiode eindigt op")) {
                    let isDeposit = line.hasPrefix("Kautionshöhe:")
                    let limit = isDeposit ? 4 : 7
                    let rows = lines[index...].prefix(limit).prefix(while: { $0.count <= 130 })
                    let form = rows.joined(separator: " ").replacingOccurrences(of: ", -", with: ",-")
                    let rule = isDeposit ? formDeposit : formReturn
                    if let match = rule.firstMatch(in: form, range: NSRange(form.startIndex..., in: form)),
                       let value = Range(match.range(at: 1), in: form) {
                        add(isDeposit ? .deposit : .returnTime, String(form[value]), rows.joined(separator: "\n"))
                    }
                }

                var labeled: ContractField?
                for (field, label, validation) in patterns {
                    guard let match = label.firstMatch(in: line, range: range),
                          let prefix = Range(match.range, in: line) else { continue }
                    let rest = String(line[prefix.upperBound...])
                    let value = rest.isEmpty ? next : rest
                    if field == .returnTime && hasDatedReturn { continue }
                    if field == .returnTime && value.lowercased().hasPrefix("letzten tag bis ") { continue }
                    let valueRange = NSRange(value.startIndex..., in: value)
                    guard value.count <= 120,
                          another.firstMatch(in: value, range: valueRange) == nil,
                          validation.firstMatch(in: value, range: valueRange) != nil else { continue }
                    labeled = field
                    add(field, value, rest.isEmpty ? line + "\n" + next : line)
                    break
                }

                // Rejoin hyphenated words, even if a PDF column interrupts a split return verb.
                var continuation = next
                var evidence = line + "\n" + next
                if line.hasSuffix(" zu-"), index + 2 < lines.count,
                   lines[index + 2].hasPrefix("rückgebracht ") || lines[index + 2].hasPrefix("rückgegeben ") {
                    continuation = String(lines[index + 2].prefix(120))
                    evidence = line + "\n…\n" + continuation
                }
                let joined = line.hasSuffix("-") && continuation.first?.isLowercase == true
                    ? String(line.dropLast()) + continuation : line + " " + continuation
                let full = NSRange(joined.startIndex..., in: joined)
                for (field, rule) in clauses where field != labeled {
                    if field == .returnTime && hasDatedReturn { continue }
                    guard let match = rule.firstMatch(in: joined, range: full),
                          match.range.location < range.length,
                          let clause = Range(match.range, in: joined),
                          let capture = Range(match.range(at: 1), in: joined) else { continue }
                    let before = String(joined[..<clause.lowerBound])
                    if negation.firstMatch(in: before, range: NSRange(before.startIndex..., in: before)) != nil { continue }
                    if field == .deposit {
                        let source = NSMaxRange(match.range) > range.length ? joined : line
                        guard let matched = Range(match.range, in: source) else { continue }
                        let after = String(source[matched.upperBound...])
                        if ambiguousPrice.firstMatch(in: after, range: NSRange(after.startIndex..., in: after)) != nil ||
                            another.firstMatch(in: after, range: NSRange(after.startIndex..., in: after)) != nil { continue }
                    }
                    add(field, String(joined[capture]), NSMaxRange(match.range) > range.length ? evidence : line)
                }
            }
            inferred = true
            let present = Set(result.filter { $0.page == page + 1 }.map(\.field))
            ContractIntelligence.candidates(input.visualRows ?? lines, layout: input.layout,
                                            missing: Set(ContractField.allCases).subtracting(present), add: add)
        }
        return result
    }
}

enum ContractReader {
    enum Failure: Error { case tooLarge, unreadable, locked }
    static let maxPages = 12
    static let maxPDFPages = 60
    static let maxBytes = 25 * 1024 * 1024

    static func file(_ url: URL) async throws -> [ContractPage] {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        if let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize, size > maxBytes { throw Failure.tooLarge }
        let data = try Data(contentsOf: url, options: .mappedIfSafe)
        guard data.count <= maxBytes else { throw Failure.tooLarge }
        if url.pathExtension.lowercased() == "pdf" || data.starts(with: Data("%PDF".utf8)) {
            return try pdf(data)
        }
        return [try readImage(data)]
    }

    static func pdf(_ data: Data) throws -> [ContractPage] {
        guard let doc = PDFDocument(data: data) else { throw Failure.unreadable }
        guard !doc.isLocked else { throw Failure.locked }
        guard doc.pageCount > 0 else { throw Failure.unreadable }
        guard doc.pageCount <= maxPDFPages else { throw Failure.tooLarge }
        // Count image-only pages first. Never silently omit the end of a long scan.
        var imagePages = 0
        let textPages = try (0..<doc.pageCount).map { index -> String in
            try Task.checkCancellation()
            return try autoreleasepool {
                guard let page = doc.page(at: index) else { throw Failure.unreadable }
                let text = String((page.string ?? "").prefix(100_000))
                if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    imagePages += 1
                    guard imagePages <= maxPages else { throw Failure.tooLarge }
                }
                return text
            }
        }
        var extraOCR = maxPages - imagePages
        return try (0..<doc.pageCount).map { pageIndex in
            try Task.checkCancellation()
            return try autoreleasepool {
                guard let page = doc.page(at: pageIndex) else { throw Failure.unreadable }
                let text = textPages[pageIndex]
                // Dense digital pages need no OCR. A sparse header may sit above a scanned form.
                if !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    let layout = try ContractForm.rows(on: page, text: text)
                    var digital = ContractPage(text, visualRows: layout?.map(\.text))
                    digital.layout = layout ?? []
                    digital.source = .pdf(data, pageIndex)
                    if text.utf8.count >= 800 || extraOCR == 0 || !ContractParser.parse([digital]).isEmpty { return digital }
                    extraOCR -= 1
                }
                let rect = page.bounds(for: .cropBox)
                guard rect.width > 0, rect.height > 0 else { throw Failure.unreadable }
                let scale = 2500 / max(rect.width, rect.height)
                let size = CGSize(width: rect.width * scale, height: rect.height * scale)
                guard let image = page.thumbnail(of: size, for: .cropBox).cgImage else { throw Failure.unreadable }
                let recognized = try recognize(image)
                if !recognized.text.isEmpty { return recognized }
                var fallback = ContractPage(text)
                fallback.source = .pdf(data, pageIndex)
                return fallback
            }
        }
    }

    static func camera(_ scan: VNDocumentCameraScan) async throws -> [ContractPage] {
        guard scan.pageCount <= maxPages else { throw Failure.tooLarge }
        return try (0..<scan.pageCount).map { index in
            try Task.checkCancellation()
            return try autoreleasepool {
                guard let data = scan.imageOfPage(at: index).jpegData(compressionQuality: 0.94) else { throw Failure.unreadable }
                return try readImage(data, correct: false)
            }
        }
    }

    static func photo(_ data: Data) async throws -> [ContractPage] {
        guard data.count <= maxBytes else { throw Failure.tooLarge }
        return [try readImage(data)]
    }

    private static func readImage(_ data: Data, correct: Bool = true) throws -> ContractPage {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: 2600
              ] as CFDictionary) else { throw Failure.unreadable }
        return try recognize(correct ? ContractImage.corrected(image) : image)
    }

    static func suggestions(in pages: [ContractPage]) async -> [ContractSuggestion] {
        var items = ContractParser.parse(pages)
        let counts = Dictionary(grouping: items, by: \.field).mapValues(\.count)
        for (page, input) in pages.enumerated() {
            if Task.isCancelled { return [] }
            let indices = items.indices.filter { items[$0].page == page + 1 }
            guard !indices.isEmpty else { continue }
            autoreleasepool {
                let image = input.source?.image()
                for index in indices {
                    let item = items[index]
                    if let image {
                        items[index].preview = ContractSource.preview(image, rows: input.layout, item: item)
                    }
                    items[index].needsReview = item.fromPhoto || item.inferred || counts[item.field,default: 0] > 1 ||
                        items[index].preview == nil || input.layout.isEmpty
                }
            }
        }
        return items
    }

    private static func recognize(_ image: CGImage) throws -> ContractPage {
        let rows = try readText(image)
        let text = rows.map(\.text).joined(separator: "\n")
        var first = ContractPage(text)
        first.layout = rows
        let fields = Set(ContractParser.parse([first]).map(\.field))
        var verified = Set<String>(), times = Set<String>()
        if fields.contains(.deposit) || fields.contains(.returnTime) {
            try Task.checkCancellation()
            let width = max(1, image.width * 4 / 5)
            let height = max(1, image.height * 4 / 5)
            if let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8,
                                       bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                                       bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) {
                context.interpolationQuality = .high
                context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
                if let alternate = context.makeImage(), let otherRows = try? readText(alternate) {
                    var second = ContractPage(otherRows.map(\.text).joined(separator: "\n"))
                    second.layout = otherRows
                    for item in ContractParser.parse([second]) {
                        if item.field == .deposit { verified.insert(ContractParser.depositKey(item.value)) }
                        if item.field == .returnTime { times.insert(item.value.lowercased()) }
                    }
                }
            }
        }
        try Task.checkCancellation()
        var page = ContractPage(text, verifiedDeposits: verified)
        page.verifiedReturns = times
        page.layout = rows
        if let data = UIImage(cgImage: image).jpegData(compressionQuality: 0.78) { page.source = .photo(data) }
        return page
    }

    private static func readText(_ image: CGImage) throws -> [ContractLine] {
        try Task.checkCancellation()
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = false
        request.recognitionLanguages = ["de-DE", "en-US", "fr-FR", "nl-NL"]
        request.automaticallyDetectsLanguage = true
        try VNImageRequestHandler(cgImage: image).perform([request])
        try Task.checkCancellation()
        return ContractImage.lines(request.results ?? [])
    }
}
