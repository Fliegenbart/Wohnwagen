import SwiftUI

struct SpecificationReview: View {
    @Environment(\.dismiss) private var dismiss
    @Binding private var draft: VehicleDraft
    @State private var year: Int?
    @State private var modelYear: Int?
    @State private var selectedID: String?
    @State private var fields: Set<SpecField>

    init(draft: Binding<VehicleDraft>) {
        _draft = draft
        let current = draft.wrappedValue
        _year = State(initialValue: current.year)
        _modelYear = State(initialValue: current.modelYear)
        _selectedID = State(initialValue: current.selectedSpec?.id)
        _fields = State(initialValue: current.imported)
    }

    private var years: [Int] {
        Array(Set(draft.specifications.compactMap { $0.document?.year })).sorted(by: >)
    }
    private var variants: [VehicleSpecs.Record] {
        guard let modelYear else { return [] }
        return draft.specifications.filter { $0.document?.year == modelYear }
    }
    private var selection: VehicleSpecs.Record? { variants.first { $0.id == selectedID } }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker(L("Baujahr"), selection: $year) {
                        Text("—").tag(Int?.none)
                        let latest = Calendar.current.component(.year, from: .now)
                        ForEach((1900...latest).reversed(), id: \.self) { value in
                            Text(verbatim: String(value)).tag(Optional(value))
                        }
                    }
                    if !years.isEmpty {
                        Picker(L("Modelljahr"), selection: $modelYear) {
                            Text("—").tag(Int?.none)
                            ForEach(years, id: \.self) { value in
                                Text(verbatim: String(value)).tag(Optional(value))
                            }
                        }
                        .onChange(of: modelYear) { _, _ in
                            selectedID = nil
                            fields = []
                        }
                    }
                } header: {
                    Text(verbatim: draft.brand + " " + draft.model)
                } footer: {
                    Text(years.isEmpty ? L("Keine Herstellerdaten. Bitte trage die Werte im Profil ein.")
                         : L("Das Modelljahr kann vom Baujahr abweichen. Fehlt dein Modelljahr, lass die Auswahl offen."))
                }
                if !variants.isEmpty {
                    Section(L("Variante")) {
                        ForEach(variants) { item in
                            Button {
                                let active = item.id == selectedID
                                selectedID = active ? nil : item.id
                                fields = active ? [] : draft.defaultFields(for: item)
                            } label: {
                                HStack {
                                    Text(verbatim: item.displayVariant).foregroundStyle(AppTheme.ink)
                                    Spacer()
                                    Image(systemName: item.id == selectedID ? "checkmark.circle.fill" : "circle")
                                }.contentShape(Rectangle())
                            }
                            .accessibilityAddTraits(item.id == selectedID ? .isSelected : [])
                        }
                    }
                }
                if let selection { proposals(selection) }
                if !draft.imported.isEmpty && (draft.specID != selectedID || !draft.imported.isSubset(of: fields)) {
                    Text(L("Beim Bestätigen entfallen frühere Herstellerwerte, die du nicht erneut auswählst. Eigene Eingaben bleiben erhalten."))
                        .font(.footnote).foregroundStyle(AppTheme.mutedInk)
                }
            }
            .scrollContentBackground(.hidden)
            .background(AppTheme.canvas)
            .navigationTitle(L("Herstellerdaten"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("Schließen")) { dismiss() }
                }
            }
            .safeAreaInset(edge: .bottom) {
                Button {
                    if draft.confirm(year: year, modelYear: modelYear, record: selection, fields: fields) { dismiss() }
                } label: {
                    Text(selection == nil ? L("Nur Jahresangaben übernehmen") : L("Auswahl übernehmen"))
                        .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 9)
                }
                .buttonStyle(.borderedProminent)
                .padding().background(.bar)
            }
        }
        .tint(AppTheme.petrol)
    }

    private func proposals(_ record: VehicleSpecs.Record) -> some View {
        Section {
            ForEach(record.values, id: \.self) { field in
                if let value = record[field] {
                    Toggle(isOn: Binding(get: { fields.contains(field) }, set: { enabled in
                        if enabled { fields.insert(field) } else { fields.remove(field) }
                    })) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(field.title).font(.subheadline)
                            Text(field.format(value)).font(.headline.monospacedDigit())
                            if let existing = draft[keyPath: field.path], existing != value {
                                Text(L("Bisher: %@", field.format(existing))).font(.caption)
                                    .foregroundStyle(AppTheme.mutedInk)
                            }
                        }
                    }
                    .tint(AppTheme.petrol)
                }
            }
        } header: {
            Text(L("Vorschläge prüfen"))
        } footer: {
            VStack(alignment: .leading, spacing: 8) {
                if record.gross != nil {
                    Text(L("Gesamtmasse mit der Zulassung abgleichen. Die fahrbereite Masse ist ein Richtwert und ersetzt keine Wiegung."))
                }
                if let minimum = record.minimumKg {
                    Text(L("Mindestleergewicht laut VW %@ (inkl. Fahrer). Nur zum Vergleich.", SpecField.running.format(minimum)))
                }
                if let total = record.withBoilerL {
                    Text(L("Wasser inklusive Boiler %@. Die reine Tankgröße bitte separat prüfen.", SpecField.fresh.format(total)))
                } else if record.fresh == nil || record.grey == nil {
                    Text(L("Fehlende Tankgrößen bitte im Profil ergänzen."))
                }
                if let doc = record.document, let link = record.link {
                    Link(destination: link) {
                        Label(L("%@ · %@ · Seite %@", doc.brand + " " + doc.market, doc.year, record.pages),
                              systemImage: "doc.text")
                    }
                    .font(.subheadline.bold()).padding(.vertical, 4)
                }
            }
        }
    }
}
