import Foundation

struct CamperModel: Decodable, Identifiable {
    let brand: String
    let model: String
    // Registration codes and chassis names may describe several different conversions.
    let kind: VehicleKind?
    let aliases: [String]?
    let registrations: Int?
    var id: String { brand + " " + model }
}

enum CamperCatalog {
    private struct Entry {
        let camper: CamperModel
        let brands: [String]
        let models: [String]
        let keys: [String]

        init(_ camper: CamperModel) {
            self.camper = camper
            let variants = ["Volkswagen": ["VW"], "Mercedes-Benz": ["Mercedes", "MB"],
                            "Adria": ["Adria Mobil"], "Karmann Mobil": ["Karmann"]]
            let brands = ([camper.brand] + (variants[camper.brand] ?? [])).map(normalize)
            let models = ([camper.model] + (camper.aliases ?? [])).map(normalize)
            self.brands = brands
            self.models = models
            keys = (brands.flatMap { brand in models.map { brand + " " + $0 } } + models)
                .map { $0.replacingOccurrences(of: " ", with: "") }
        }
    }

    static let all: [CamperModel] = {
        guard let url = Bundle.main.url(forResource: "CamperModels", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let models = try? JSONDecoder().decode([CamperModel].self, from: data) else { return [] }
        return models
    }()

    private static let index = all.map(Entry.init)

    private static func normalize(_ input: String) -> String {
        input.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "en_US_POSIX"))
            .replacingOccurrences(of: "poessl", with: "possl")
            .replacingOccurrences(of: "buerstner", with: "burstner")
            .replacingOccurrences(of: "+", with: " plus ")
            .replacingOccurrences(of: "(?<=[a-z])(?=[0-9])|(?<=[0-9])(?=[a-z])", with: " ", options: .regularExpression)
            .components(separatedBy: CharacterSet.alphanumerics.inverted).filter { !$0.isEmpty }.joined(separator: " ")
    }

    /// Keep word boundaries for OCR so a short code or a weight cannot become a model by accident.
    static func matches(_ text: String, fromPhoto: Bool = false) -> [CamperModel] {
        let query = normalize(String(text.prefix(2048)))
        guard !query.isEmpty else { return [] }
        let compact = query.replacingOccurrences(of: " ", with: "")
        let padded = " " + query + " "
        func present(_ value: String) -> Bool { padded.contains(" " + value + " ") }
        let words = query.split(separator: " ").map(String.init)
        var ranked: [(camper: CamperModel, score: Int)] = []
        for entry in index {
            let branded = entry.brands.contains(where: present)
            let matchedName = entry.models.filter(present).max { $0.count < $1.count } ?? ""
            let model = matchedName.count
            let distinctive = model >= 5 && entry.camper.kind != nil && entry.camper.model.contains(where: \.isLetter)
                && matchedName != "welcome"
            let score: Int
            if entry.keys.contains(compact) && (branded || !fromPhoto || distinctive) {
                score = 500 + (branded ? 50 : 0)
            } else if model > 0 && branded {
                // A badge for a finished camper is more useful than its chassis in the same photo.
                score = (fromPhoto && entry.camper.kind == nil ? 250 : 400) + model
            } else if distinctive && (!fromPhoto || matchedName.contains(" ")) {
                score = 300 + model
            } else if fromPhoto {
                continue
            } else if entry.keys.contains(where: { $0.hasPrefix(compact) }) {
                score = 200
            } else if entry.keys.contains(where: { $0.contains(compact) }) {
                score = 100
            } else if words.count <= 6 && entry.keys.contains(where: { key in words.allSatisfy { key.contains($0) } }) {
                score = 50
            } else {
                continue
            }
            ranked.append((entry.camper, score))
        }
        return ranked.sorted { lhs, rhs in
            if lhs.score != rhs.score { return lhs.score > rhs.score }
            return preferred(lhs.camper, rhs.camper)
        }.map(\.camper)
    }

    static func preferred(_ lhs: CamperModel, _ rhs: CamperModel) -> Bool {
        if (lhs.kind == nil) != (rhs.kind == nil) { return rhs.kind == nil }
        return (lhs.registrations ?? 0) > (rhs.registrations ?? 0)
    }
}
