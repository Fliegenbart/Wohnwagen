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
        case .returnTime: return #"rückgabe(?:termin|datum|zeit| am| bis)?|mietende|return(?: date and time| date| time| by)?|drop[- ]off(?: date| time)?|date de retour|heure de retour|restitution|retour|inlever(?:datum|tijd|en)|terugbrengen"#
        case .returnPlace: return #"rückgabe(?:ort|station|adresse)|(?:return|drop[- ]off) (?:location|station|address)|(?:lieu|adresse|agence) de (?:retour|restitution)|inlever(?:locatie|adres|plaats)|retourlocatie"#
        case .deposit: return #"(?:sicherheits)?kaution|sicherheitsleistung|security deposit|damage deposit|dépôt de garantie|caution|borg(?:som)?|waarborg(?:som)?"#
        case .mileage: return #"freikilometer|frei[- ]?km|inklusi(?:ve )?kilometer|kilometer inkl(?:usive)?\.?|included (?:mileage|miles|kilometres|kilometers|km)|(?:km|miles|kilometres|kilometers) included|mileage allowance|kilométrage inclus|km inclus|vrije kilometers|inbegrepen (?:km|kilometers)|kilometers inbegrepen"#
        case .fuel: return #"tankregelung|tankfüllung bei rückgabe|fuel policy|fuel on return|politique de carburant|carburant au retour|tankregeling|brandstofbeleid"#
        case .breakdown: return #"pannen(?:dienst|hilfe|nummer|hotline)|roadside assistance|breakdown(?: assistance| number| hotline)?|assistance dépannage|dépannage|pechhulp(?:nummer)?"#
        }
    }

    var validation: String {
        switch self {
        case .height, .width, .length: return #"^\d{1,4}(?:[.,]\d{1,3})?\s*(?:mm|cm|m|metres?|meters?|ft)\b"#
        case .returnTime: return #"(?:\d{1,4}[./-]\d{1,2}[./-]\d{1,4}|\d{1,2}[:h]\d{2}|\d{1,2}\s*(?:uhr|am|pm)\b)"#
        case .returnPlace: return #"\p{L}{2}"#
        case .deposit: return #"(?:[€£$]|EUR|GBP|CHF|USD)\s*\d|\d\s*(?:[€£$]|EUR|GBP|CHF|USD)"#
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
    var id: String { field.rawValue + "-" + String(page) + "-" + evidence }
}

enum ContractParser {
    // Match explicit labels only. Preserve units, qualifiers and alternate readings for review.
    private static let labels = ContractField.allCases.map { $0.labelPattern }.joined(separator: "|")
    private static let patterns = ContractField.allCases.map { field in
            (field, try! NSRegularExpression(pattern: #"^\s*(?:"# + field.labelPattern + #")(?=\s|[:=–-]|$)\s*[:=–-]?\s*"#, options: .caseInsensitive))
        }
    private static let another = try! NSRegularExpression(pattern: #"\b(?:"# + labels + #")\s*[:=]"#, options: .caseInsensitive)
    static func parse(_ pages: [String]) -> [ContractSuggestion] {
        var result: [ContractSuggestion] = []
        for (page, text) in pages.enumerated() {
            let lines = text.prefix(100_000).split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }
            for (index, line) in lines.enumerated() where !line.isEmpty && line.count <= 220 {
                if result.count >= 80 { return result }
                for (field, regex) in patterns {
                    guard let match = regex.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)),
                          let range = Range(match.range, in: line) else { continue }
                    var value = String(line[range.upperBound...])
                    var evidence = line
                    if value.isEmpty, index + 1 < lines.count {
                        value = lines[index + 1]
                        evidence += "\n" + value
                    }
                    guard !value.isEmpty, value.count <= 120,
                          another.firstMatch(in: value, range: NSRange(value.startIndex..., in: value)) == nil,
                          value.range(of: field.validation, options: [.regularExpression, .caseInsensitive]) != nil,
                          !result.contains(where: { $0.field == field && $0.value == value }) else { continue }
                    result.append(ContractSuggestion(field: field, page: page + 1, evidence: evidence, value: value))
                    break
                }
            }
        }
        return result
    }
}

enum ContractReader {
    enum Failure: Error { case tooLarge, unreadable, locked }
    static let maxPages = 12
    static let maxBytes = 25 * 1024 * 1024

    static func file(_ url: URL) async throws -> [String] {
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

    static func pdf(_ data: Data) throws -> [String] {
        guard let doc = PDFDocument(data: data) else { throw Failure.unreadable }
        guard !doc.isLocked else { throw Failure.locked }
        guard doc.pageCount > 0 else { throw Failure.unreadable }
        guard doc.pageCount <= maxPages else { throw Failure.tooLarge }
        return try (0..<doc.pageCount).map { pageIndex in
            try Task.checkCancellation()
            return try autoreleasepool {
                guard let page = doc.page(at: pageIndex) else { throw Failure.unreadable }
                if let text = page.string, !ContractParser.parse([text]).isEmpty { return String(text.prefix(100_000)) }
                let rect = page.bounds(for: .cropBox)
                guard rect.width > 0, rect.height > 0 else { throw Failure.unreadable }
                let scale = 2000 / max(rect.width, rect.height)
                let size = CGSize(width: rect.width * scale, height: rect.height * scale)
                guard let image = page.thumbnail(of: size, for: .cropBox).cgImage else { throw Failure.unreadable }
                return try recognize(image)
            }
        }
    }

    static func camera(_ scan: VNDocumentCameraScan) async throws -> [String] {
        guard scan.pageCount <= maxPages else { throw Failure.tooLarge }
        return try (0..<scan.pageCount).map { index in
            try Task.checkCancellation()
            return try autoreleasepool {
                guard let data = scan.imageOfPage(at: index).jpegData(compressionQuality: 0.94) else { throw Failure.unreadable }
                return try readImage(data)
            }
        }
    }

    static func photo(_ data: Data) async throws -> [String] {
        guard data.count <= maxBytes else { throw Failure.tooLarge }
        return [try readImage(data)]
    }

    private static func readImage(_ data: Data) throws -> String {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: 2600
              ] as CFDictionary) else { throw Failure.unreadable }
        return try recognize(image)
    }

    private static func recognize(_ image: CGImage) throws -> String {
        try Task.checkCancellation()
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = false
        request.recognitionLanguages = ["de-DE", "en-US", "fr-FR", "nl-NL"]
        request.automaticallyDetectsLanguage = true
        try VNImageRequestHandler(cgImage: image).perform([request])
        try Task.checkCancellation()
        // Vision can split a table row into separate label and value observations.
        var rows: [[VNRecognizedTextObservation]] = []
        for box in (request.results ?? []).sorted(by: { $0.boundingBox.midY > $1.boundingBox.midY }) {
            if let last = rows.last?.first?.boundingBox,
               abs(last.midY - box.boundingBox.midY) < min(last.height, box.boundingBox.height) * 0.5 {
                rows[rows.count - 1].append(box)
            } else { rows.append([box]) }
        }
        return rows.map { row in
            row.sorted { $0.boundingBox.minX < $1.boundingBox.minX }
                .compactMap { $0.topCandidates(1).first?.string }.joined(separator: " ")
        }.joined(separator: "\n")
    }
}
