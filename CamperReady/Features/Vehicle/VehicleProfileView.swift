import SwiftData
import SwiftUI

struct VehicleDraft {
    var name = ""
    var vehicleKind: VehicleKind = .motorhome
    var brand = ""
    var model = ""
    var year: Int?
    var modelYear: Int?
    var specID: String?
    var imported: Set<SpecField> = []
    var runningOrderKg: Double?
    var licensePlate = ""
    var country = CountryPreset(rawValue: Locale.current.region?.identifier.lowercased() ?? "") ?? .other
    var gvwrKg: Double?
    var measuredEmptyWeightKg: Double?
    var freshWaterCapacityL: Double?
    var greyWaterCapacityL: Double?
    var gasBottleCount: Int = 0
    var gasBottleSizeKg: Double?
    var serviceIntervalMonths: Int = 0
    var serviceIntervalKm: Int = 0
    var notes = ""

    init() {}

    init(vehicle: VehicleProfile) {
        name = vehicle.name
        year = vehicle.year
        modelYear = vehicle.modelYear
        specID = vehicle.specificationID
        runningOrderKg = vehicle.runningOrderKg
        imported = Set((vehicle.specificationFields ?? "").split(separator: ",").compactMap {
            SpecField(rawValue: String($0))
        })
        vehicleKind = vehicle.vehicleKind
        brand = vehicle.brand
        model = vehicle.model
        licensePlate = vehicle.licensePlate
        country = vehicle.country
        gvwrKg = vehicle.gvwrKg
        measuredEmptyWeightKg = vehicle.measuredEmptyWeightKg
        freshWaterCapacityL = vehicle.freshWaterCapacityL
        greyWaterCapacityL = vehicle.greyWaterCapacityL
        gasBottleCount = vehicle.gasBottleCount ?? 0
        gasBottleSizeKg = vehicle.gasBottleSizeKg
        serviceIntervalMonths = vehicle.serviceIntervalMonths ?? 0
        serviceIntervalKm = vehicle.serviceIntervalKm ?? 0
        notes = vehicle.notes
    }

    mutating func apply(_ camper: CamperModel) {
        let oldTitle = [brand, model].filter { !$0.isEmpty }.joined(separator: " ")
        if name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || name == oldTitle {
            name = camper.id
        }
        setIdentity(brand: camper.brand, model: camper.model)
        if let kind = camper.kind { vehicleKind = kind }
    }

    var canSave: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        [gvwrKg, measuredEmptyWeightKg, freshWaterCapacityL, greyWaterCapacityL, gasBottleSizeKg]
            .compactMap { $0 }.allSatisfy { $0 > 0 && $0 <= 100000 }
    }
}

struct VehicleProfileView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let vehicle: VehicleProfile?
    let onSave: ((VehicleProfile) -> Void)?

    @State private var saveFailed = false
    @State private var draft: VehicleDraft
    @State private var showFinder = false
    @State private var reviewSpecs = false
    @State private var reviewAfterSelection = false

    init(vehicle: VehicleProfile?, onSave: ((VehicleProfile) -> Void)? = nil) {
        self.vehicle = vehicle
        self.onSave = onSave
        _draft = State(initialValue: vehicle.map(VehicleDraft.init) ?? VehicleDraft())
    }

    var body: some View {
        NavigationStack {
            RoadSheetScaffold(
                eyebrow: L("Dein Camper"),
                title: vehicle == nil ? L("Camper anlegen") : L("Camper-Profil"),
                subtitle: SheetCopy.vehicleProfileSubtitle,
                icon: Image("Motorhome")
            ) {
                Form {
                    Section {
                        Button { showFinder = true } label: {
                            HStack {
                                Label(L("Camper finden"), systemImage: "magnifyingglass")
                                    .font(.headline)
                                Spacer()
                                Image(systemName: "text.viewfinder").accessibilityHidden(true)
                            }
                            .foregroundStyle(AppTheme.petrol)
                        }
                        if !draft.model.isEmpty {
                            Button { reviewSpecs = true } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Label(L("Baujahr & Variante"), systemImage: "list.bullet.clipboard")
                                        .font(.headline)
                                    if let spec = draft.selectedSpec, let year = draft.modelYear {
                                        Text(verbatim: "\(year) · \(spec.displayVariant)")
                                            .font(.subheadline)
                                    } else if !draft.specifications.isEmpty {
                                        Text(L("Gewichte und Tanks prüfen")).font(.subheadline)
                                    } else {
                                        Text(draft.year.map(String.init) ?? L("Keine Herstellerdaten"))
                                            .font(.subheadline)
                                    }
                                }.foregroundStyle(AppTheme.petrol)
                            }
                        }
                    } footer: {
                        if draft.model.isEmpty {
                            Text(L("Suche nach deinem Modell oder wähle ein Foto des Schriftzugs. Prüfe die Angaben vor dem Speichern."))
                        }
                    }
                    Section {
                        profileField(L("Name"), text: nameBinding)
                        Picker(L("Fahrzeugtyp"), selection: vehicleKindBinding) {
                            ForEach(VehicleKind.allCases) { kind in
                                Text(kind.title).tag(kind)
                            }
                        }
                        profileField(L("Marke"), text: brandBinding)
                        profileField(L("Modell"), text: modelBinding)
                        profileField(L("Kennzeichen"), text: licensePlateBinding)
                        Picker(L("Zulassungsland"), selection: countryBinding) {
                            ForEach(CountryPreset.allCases) { country in
                                Text(country.title).tag(country)
                            }
                        }
                    } header: {
                        Text(L("Basisdaten"))
                    } footer: {
                        Text(L("Ein Name reicht für den Anfang. Den Rest kannst du jederzeit nachtragen."))
                    }

                    Section {
                        measure(L("Zul. Gesamtgewicht in kg"), value: gvwrBinding)
                        if let mass = draft.runningOrderKg {
                            LabeledContent(SpecField.running.title, value: SpecField.running.format(mass))
                            Text(L("Nur als Referenz. Für die Zuladung zählt das gemessene Leergewicht."))
                                .font(.footnote).foregroundStyle(AppTheme.mutedInk)
                        }
                        measure(L("Leergewicht, gemessen (kg)"), value: measuredWeightBinding)
                        measure(L("Frischwasser in Liter"), value: freshWaterBinding)
                        measure(L("Grauwasser in Liter"), value: greyWaterBinding)
                        Stepper(L("Gasflaschen: %@", gasBottleCountBinding.wrappedValue), value: gasBottleCountBinding, in: 0...4)
                        measure(L("Flaschengröße in kg"), value: gasBottleSizeBinding)
                    } header: {
                        Text(L("Gewichte & Tanks"))
                    } footer: {
                        Text(L("Trag nur ein, was du sicher weißt — den Rest lieber offenlassen."))
                    }

                    Section {
                        Stepper(L("Service alle %@ Monate", serviceMonthsBinding.wrappedValue), value: serviceMonthsBinding, in: 0...36)
                        Stepper(L("Service alle %@ km", serviceKmBinding.wrappedValue), value: serviceKmBinding, in: 0...60000, step: 1000)
                    } header: {
                        Text(L("Service-Intervalle"))
                    } footer: {
                        Text(L("Kein festes Intervall? Dann einfach bei 0 lassen."))
                    }

                    Section {
                        TextEditor(text: notesBinding)
                            .frame(minHeight: 120)
                    } header: {
                        Text(L("Notizen"))
                    }
                }
            }
            .sheet(isPresented: $reviewSpecs) {
                SpecificationReview(draft: $draft)
            }
            .sheet(isPresented: $showFinder, onDismiss: {
                if reviewAfterSelection {
                    reviewAfterSelection = false
                    reviewSpecs = true
                }
            }) {
                CamperFinderView(query: [draft.brand, draft.model].filter { !$0.isEmpty }.joined(separator: " ")) {
                    draft.apply($0)
                    reviewAfterSelection = !draft.specifications.isEmpty
                }
            }
            .navigationTitle(vehicle == nil ? L("Camper anlegen") : L("Camper-Profil"))
            .navigationBarTitleDisplayMode(.inline)
            .alert(L("Speichern fehlgeschlagen"), isPresented: $saveFailed) { Button("OK") {} }
            .scrollDismissesKeyboard(.interactively)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("Schließen")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(vehicle == nil ? L("Anlegen") : L("Fertig")) {
                        saveVehicle()
                    }
                    .disabled(!draft.canSave)
                }
            }
        }
    }

    private func profileField(_ label: String, text: Binding<String>) -> some View {
        LabeledContent(label) {
            TextField("—", text: text)
                .multilineTextAlignment(.trailing)
                .accessibilityLabel(label)
        }
    }

    private func measure(_ title: String, value: Binding<Double?>) -> some View {
        MeasurementRow(title) {
            TextField("—", value: value, format: .number.grouping(.never))
                .keyboardType(.decimalPad).multilineTextAlignment(.trailing)
                .frame(minWidth: 74).accessibilityLabel(title)
        }
    }

    private var nameBinding: Binding<String> {
        binding(
            get: { draft.name },
            set: { draft.name = $0 }
        )
    }

    private var vehicleKindBinding: Binding<VehicleKind> {
        binding(
            get: { draft.vehicleKind },
            set: { draft.vehicleKind = $0 }
        )
    }

    private var brandBinding: Binding<String> {
        binding(
            get: { draft.brand },
            set: { draft.setIdentity(brand: $0, model: draft.model) }
        )
    }

    private var modelBinding: Binding<String> {
        binding(
            get: { draft.model },
            set: { draft.setIdentity(brand: draft.brand, model: $0) }
        )
    }

    private var licensePlateBinding: Binding<String> {
        binding(
            get: { draft.licensePlate },
            set: { draft.licensePlate = $0 }
        )
    }

    private var countryBinding: Binding<CountryPreset> {
        binding(
            get: { draft.country },
            set: { draft.country = $0 }
        )
    }

    private var gvwrBinding: Binding<Double?> {
        binding(
            get: { draft.gvwrKg },
            set: {
                draft.imported.remove(.gross)
                draft.gvwrKg = $0
            }
        )
    }

    private var measuredWeightBinding: Binding<Double?> {
        binding(
            get: { draft.measuredEmptyWeightKg },
            set: { draft.measuredEmptyWeightKg = $0 }
        )
    }

    private var freshWaterBinding: Binding<Double?> {
        binding(
            get: { draft.freshWaterCapacityL },
            set: {
                draft.imported.remove(.fresh)
                draft.freshWaterCapacityL = $0
            }
        )
    }

    private var greyWaterBinding: Binding<Double?> {
        binding(
            get: { draft.greyWaterCapacityL },
            set: {
                draft.imported.remove(.grey)
                draft.greyWaterCapacityL = $0
            }
        )
    }

    private var gasBottleCountBinding: Binding<Int> {
        binding(
            get: { draft.gasBottleCount },
            set: { draft.gasBottleCount = $0 }
        )
    }

    private var gasBottleSizeBinding: Binding<Double?> {
        binding(
            get: { draft.gasBottleSizeKg },
            set: { draft.gasBottleSizeKg = $0 }
        )
    }

    private var serviceMonthsBinding: Binding<Int> {
        binding(
            get: { draft.serviceIntervalMonths },
            set: { draft.serviceIntervalMonths = $0 }
        )
    }

    private var serviceKmBinding: Binding<Int> {
        binding(
            get: { draft.serviceIntervalKm },
            set: { draft.serviceIntervalKm = $0 }
        )
    }

    private var notesBinding: Binding<String> {
        binding(
            get: { draft.notes },
            set: { draft.notes = $0 }
        )
    }

    private func binding<T>(get: @escaping () -> T, set: @escaping (T) -> Void) -> Binding<T> {
        Binding(get: get, set: set)
    }

    private func saveVehicle() {
        guard draft.canSave else { return }

        let savedVehicle: VehicleProfile

        if let vehicle {
            vehicle.name = draft.name
            vehicle.vehicleKind = draft.vehicleKind
            vehicle.brand = draft.brand
            vehicle.model = draft.model
            vehicle.licensePlate = draft.licensePlate
            vehicle.country = draft.country
            vehicle.gvwrKg = positiveOrNil(draft.gvwrKg)
            vehicle.measuredEmptyWeightKg = positiveOrNil(draft.measuredEmptyWeightKg)
            vehicle.freshWaterCapacityL = positiveOrNil(draft.freshWaterCapacityL)
            vehicle.greyWaterCapacityL = positiveOrNil(draft.greyWaterCapacityL)
            vehicle.gasBottleCount = draft.gasBottleCount == 0 ? nil : draft.gasBottleCount
            vehicle.gasBottleSizeKg = positiveOrNil(draft.gasBottleSizeKg)
            vehicle.serviceIntervalMonths = draft.serviceIntervalMonths == 0 ? nil : draft.serviceIntervalMonths
            vehicle.serviceIntervalKm = draft.serviceIntervalKm == 0 ? nil : draft.serviceIntervalKm
            vehicle.notes = draft.notes
            vehicle.updatedAt = .now
            savedVehicle = vehicle
        } else {
            let newVehicle = VehicleProfile(
                name: draft.name,
                vehicleKind: draft.vehicleKind,
                brand: draft.brand,
                model: draft.model,
                licensePlate: draft.licensePlate,
                country: draft.country,
                gvwrKg: positiveOrNil(draft.gvwrKg),
                measuredEmptyWeightKg: positiveOrNil(draft.measuredEmptyWeightKg),
                freshWaterCapacityL: positiveOrNil(draft.freshWaterCapacityL),
                greyWaterCapacityL: positiveOrNil(draft.greyWaterCapacityL),
                gasBottleCount: draft.gasBottleCount == 0 ? nil : draft.gasBottleCount,
                gasBottleSizeKg: positiveOrNil(draft.gasBottleSizeKg),
                serviceIntervalMonths: draft.serviceIntervalMonths == 0 ? nil : draft.serviceIntervalMonths,
                serviceIntervalKm: draft.serviceIntervalKm == 0 ? nil : draft.serviceIntervalKm,
                notes: draft.notes
            )
            modelContext.insert(newVehicle)
            savedVehicle = newVehicle
        }

        draft.saveSpecification(to: savedVehicle)
        do { try modelContext.save() } catch {
            modelContext.rollback()
            saveFailed = true
            return
        }
        onSave?(savedVehicle)
        dismiss()
    }

    private func positiveOrNil(_ value: Double?) -> Double? {
        guard let value, value > 0 else { return nil }
        return value
    }
}
