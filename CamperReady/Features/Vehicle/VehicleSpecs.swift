import Foundation

struct VehicleSpecs: Decodable {
    struct Source: Decodable {
        let brand: String
        let year: Int
        let market: String
        let url: URL
    }

    struct Record: Decodable, Identifiable {
        let model: String
        let source: String
        let page: Int
        let lastPage: Int?
        // Informational only. These figures are not eligible for import or load calculations.
        let withBoilerL: Double?
        let minimumKg: Double?
        var displayVariant: String {
            guard let market = document?.market, !variant.hasSuffix(" · " + market),
                  !variant.hasPrefix(market + " · ") else { return variant }
            return variant + " · " + market
        }
        var pages: String { lastPage.map { "\(page)–\($0)" } ?? String(page) }
        let variant: String
        let gross: Double?
        let running: Double?
        let fresh: Double?
        let grey: Double?

        var id: String { [model, source, variant].joined(separator: "|") }
        var document: Source? { VehicleSpecs.shared.sources[source] }
        var link: URL? {
            guard let url = document?.url else { return nil }
            return URL(string: url.absoluteString + "#page=\(page)")
        }
        var values: [SpecField] { SpecField.allCases.filter { self[$0] != nil } }
        subscript(_ field: SpecField) -> Double? {
            switch field {
            case .gross: gross
            case .running: running
            case .fresh: fresh
            case .grey: grey
            }
        }
    }

    let sources: [String: Source]
    let records: [Record]
    static let shared: VehicleSpecs = {
        guard let url = Bundle.main.url(forResource: "VehicleSpecs", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let specs = try? JSONDecoder().decode(Self.self, from: data) else {
            return Self(sources: [:], records: [])
        }
        return specs
    }()

    // Loose matches are useful in the finder, never for applying technical data.
    private static let byModel = Dictionary(grouping: shared.records) { CamperCatalog.normalize($0.model) }
    static func options(_ model: String) -> [Record] {
        byModel[CamperCatalog.normalize(model)] ?? []
    }
}

enum SpecField: String, CaseIterable {
    case gross, running, fresh, grey
    var path: WritableKeyPath<VehicleDraft, Double?> {
        switch self {
        case .gross: \.gvwrKg
        case .running: \.runningOrderKg
        case .fresh: \.freshWaterCapacityL
        case .grey: \.greyWaterCapacityL
        }
    }

    var title: String {
        switch self {
        case .gross: L("Zulässige Gesamtmasse")
        case .running: L("Fahrbereit laut Hersteller")
        case .fresh: L("Frischwasser")
        case .grey: L("Grauwasser")
        }
    }
    func format(_ value: Double) -> String {
        value.formatted() + (self == .fresh || self == .grey ? " l" : " kg")
    }
}

extension VehicleDraft {
    var specifications: [VehicleSpecs.Record] {
        guard !brand.isEmpty, !model.isEmpty else { return [] }
        return VehicleSpecs.options(brand + " " + model)
    }
    var selectedSpec: VehicleSpecs.Record? {
        guard let specID else { return nil }
        return specifications.first { $0.id == specID && $0.document?.year == modelYear }
    }

    // Only undo unmodified values that came from the previous confirmed selection.
    mutating func removeSpecification() {
        if let old = selectedSpec {
            for field in imported where self[keyPath: field.path] == old[field] {
                self[keyPath: field.path] = nil
            }
        }
        specID = nil
        imported = []
    }

    mutating func setIdentity(brand: String, model: String) {
        if self.brand != brand || self.model != model {
            removeSpecification()
            modelYear = nil
        }
        self.brand = brand
        self.model = model
    }

    func defaultFields(for record: VehicleSpecs.Record) -> Set<SpecField> {
        Set(record.values.filter { field in
            self[keyPath: field.path] == nil ||
                (imported.contains(field) && self[keyPath: field.path] == selectedSpec?[field])
        })
    }

    @discardableResult
    mutating func confirm(year: Int?, modelYear: Int?, record: VehicleSpecs.Record?, fields: Set<SpecField>) -> Bool {
        if let record {
            guard let modelYear, record.document?.year == modelYear,
                  specifications.contains(where: { $0.id == record.id }),
                  fields.isSubset(of: record.values) else { return false }
        } else if !fields.isEmpty {
            return false
        }
        removeSpecification()
        self.year = year
        self.modelYear = modelYear
        specID = record?.id
        if let record {
            for field in fields { self[keyPath: field.path] = record[field] }
            imported = fields
        }
        return true
    }

    func saveSpecification(to vehicle: VehicleProfile) {
        vehicle.year = year
        vehicle.modelYear = modelYear
        vehicle.specificationID = specID
        vehicle.runningOrderKg = runningOrderKg
        let fields = imported.filter { self[keyPath: $0.path] == selectedSpec?[$0] }
        vehicle.specificationFields = fields.isEmpty ? nil : fields.map(\.rawValue).sorted().joined(separator: ",")
    }
}
