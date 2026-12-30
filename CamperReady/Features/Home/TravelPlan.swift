import SwiftUI

struct TravelPlan: Codable, Equatable {
    var people = 2
    var days = 3
    var climate = 0
    var children = false
    var bikes = false
    var extras: [String] = []
    var packed = Set<String>()
    var water = ResourceInput()
    var battery = ResourceInput()
    var gas = ResourceInput()
    var destination: String?

    struct Item: Identifiable {
        let id: String
        let title: String
    }

    var list: [Item] {
        let sets = people * min(days, 7)
        var items = [
            Item(id: "docs", title: L("Führerschein, Ausweise, Mietunterlagen")),
            Item(id: "med", title: L("Persönliche Medikamente und Erste-Hilfe-Set")),
            Item(id: "chargers", title: L("Ladekabel und Powerbank")),
            Item(id: "beds-\(people)", title: L("%@ × Bettzeug und Handtuch", people)),
            Item(id: "clothes-\(sets)", title: L("%@ × Socken und Unterwäsche", sets)),
            Item(id: "dishes-\(people)", title: L("%@ × Teller, Becher und Besteck", people)),
            Item(id: "kitchen", title: L("Spülmittel, Geschirrtuch und Müllbeutel")),
            Item(id: "kit", title: L("Beim Vermieter prüfen – Stromkabel, Wasserschlauch, Auffahrkeile"))
        ]
        if days > 7 { items.append(Item(id: "laundry", title: L("Waschmittel und Wäscheleine für die nächste Woche"))) }
        if children { items.append(Item(id: "children", title: L("Passende Kindersitze und Lieblingsspielzeug"))) }
        if bikes { items.append(Item(id: "bikes", title: L("Helme, Schlösser und Befestigungsgurte"))) }
        if climate == 1 { items.append(Item(id: "sun", title: L("Sonnenhut, Sonnencreme und Badesachen"))) }
        if climate == 2 { items.append(Item(id: "cold", title: L("Regenkleidung, warme Schichten und feste Schuhe"))) }
        return items + extras.map { Item(id: "custom-" + $0, title: $0) }
    }
}

struct ResourceInput: Codable, Equatable {
    var available = ""
    var daily = ""

    static func number(_ string: String) -> Double? {
        let text = string.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: ",", with: ".")
        guard text.range(of: #"^\d{1,7}(?:\.\d{1,3})?$"#, options: .regularExpression) != nil else { return nil }
        return Double(text)
    }

    func measuredRate(previous: String, multiplier: Int) -> Double? {
        guard let before = Self.number(previous), let now = Self.number(available),
              before > now, multiplier > 0 else { return nil }
        return (before - now) / Double(multiplier)
    }

    func days(multiplier: Int, limit: Double? = nil) -> Double? {
        guard let amount = Self.number(available), amount <= (limit ?? .infinity),
              let rate = Self.number(daily), rate > 0, multiplier > 0 else { return nil }
        return amount / (rate * Double(multiplier))
    }
}

struct PackView: View {
    @Binding var plan: TravelPlan
    @State private var newItem = ""
    @State private var confirm = false

    var body: some View {
        let list = plan.list
        let count = list.filter { plan.packed.contains($0.id) }.count
        Form {
            Section {
                Stepper(L("Personen · %@", plan.people), value: $plan.people, in: 1...20)
                Stepper(L("Reisetage · %@", plan.days), value: $plan.days, in: 1...365)
                Picker(L("Wetter"), selection: $plan.climate) {
                    Text(L("Gemischt")).tag(0)
                    Text(L("Sonnig")).tag(1)
                    Text(L("Kalt oder nass")).tag(2)
                }
                Toggle(L("Mit Kindern"), isOn: $plan.children)
                Toggle(L("Mit Fahrrädern"), isOn: $plan.bikes)
            } footer: {
                Text(L("Vorschläge für alle zusammen, mit Wäschewechsel nach sieben Tagen. Die Liste ändert keine Gewichte."))
            }
            Section {
                ProgressView(value: Double(count), total: Double(list.count))
                ForEach(list) { item in
                    let done = plan.packed.contains(item.id)
                    Button {
                        if !plan.packed.insert(item.id).inserted { plan.packed.remove(item.id) }
                    } label: {
                        Label(item.title, systemImage: done ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(done ? AppTheme.petrol : AppTheme.ink)
                    }.accessibilityAddTraits(done ? .isSelected : [])
                    .swipeActions {
                        if item.id.hasPrefix("custom-") {
                            Button(role: .destructive) {
                                plan.extras.removeAll { $0 == item.title }
                                plan.packed.remove(item.id)
                            } label: { Image(systemName: "trash") }
                        }
                    }
                }
                HStack {
                    TextField(L("Eigener Eintrag"), text: $newItem)
                    Button {
                        plan.extras.append(cleanItem)
                        newItem = ""
                    } label: { Image(systemName: "plus.circle.fill").font(.title2) }
                        .accessibilityLabel(L("Hinzufügen"))
                        .disabled(cleanItem.isEmpty || plan.extras.contains(cleanItem))
                }
            } header: { Text(L("Eingepackt · %@ von %@", count, list.count)) }
            Button(L("Neu beginnen")) { confirm = true }
                .confirmationDialog(L("Neu beginnen"), isPresented: $confirm) {
                    Button(L("Alle Häkchen entfernen"), role: .destructive) { plan.packed = [] }
                }
        }
        .onChange(of: list.map(\.id)) { _, ids in plan.packed.formIntersection(ids) }
        .navigationTitle(L("Packliste"))
    }

    private var cleanItem: String { newItem.trimmingCharacters(in: .whitespacesAndNewlines) }
}

struct SuppliesView: View {
    @Binding var plan: TravelPlan
    let capacity: Double?
    let currentWater: Double?

    var body: some View {
        Form {
            Section {
                Stepper(L("Personen · %@", plan.people), value: $plan.people, in: 1...20)
                Stepper(L("Reisetage · %@", plan.days), value: $plan.days, in: 1...365)
            } footer: {
                Text(L("Wie in der Packliste. Schätzung ohne Nachfüllen oder Laden bei konstantem Verbrauch. Plane Reserven ein. Nutze aktuelle Bestände, keine Nennkapazitäten."))
            }
            if let currentWater, currentWater > 0 {
                Button(L("Wasser aus Beladung übernehmen · %@", SpecField.fresh.format(currentWater))) {
                    plan.water.available = currentWater.formatted(.number.grouping(.never))
                }
            }
            resource(L("Frischwasser"), $plan.water, "l", plan.people, capacity, perPerson: true)
            resource(L("Nutzbare Batterieenergie"), $plan.battery, "Wh", 1)
            resource(L("Gas in den Flaschen"), $plan.gas, "kg", 1)
        }.scrollDismissesKeyboard(.immediately)
        .navigationTitle(L("Wie lange reicht’s?"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func resource(_ name: String, _ input: Binding<ResourceInput>, _ unit: String, _ count: Int,
                          _ limit: Double? = nil, perPerson: Bool = false) -> some View {
        Section {
            row(L("Verfügbar"), input.available, unit)
            row(perPerson ? L("Pro Person und Tag") :
                    L("Pro Tag insgesamt"), input.daily, unit)
            ConsumptionHelper(input: input, multiplier: count, unit: unit, limit: limit)
            let value = input.wrappedValue
            if let limit, let entered = ResourceInput.number(value.available), entered > limit {
                Text(L("Über der Tankgröße von %@. Eingabe und Profil prüfen.", SpecField.fresh.format(limit))).foregroundStyle(AppTheme.red)
            } else if let result = value.days(multiplier: count, limit: limit) {
                let shown = (floor(result * 10) / 10).formatted(.number.precision(.fractionLength(1)))
                Text(L("Etwa %@ Tage", shown)).font(.headline)
                ProgressView(value: min(result / Double(plan.days), 1))
                if result < Double(plan.days) {
                    Text(L("Zwischenstopp einplanen")).font(.subheadline.bold())
                }
            } else if !value.available.isEmpty || !value.daily.isEmpty {
                Text(L("Bestand ab null und Tagesverbrauch größer als null eingeben.")).font(.footnote)
            }
        } header: { Text(name) }
    }

    private func row(_ title: String, _ text: Binding<String>, _ unit: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            TextField("—", text: text).accessibilityLabel(title + " " + unit)
                .keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 92)
            Text(unit).foregroundStyle(.secondary)
        }
    }
}

private struct ConsumptionHelper: View {
    @Binding var input: ResourceInput
    let multiplier: Int
    let unit: String
    let limit: Double?
    @State private var previous = ""
    @State private var open = false

    var body: some View {
        DisclosureGroup(L("Verbrauch unbekannt?"), isExpanded: $open) {
            Text(L("Gib oben den aktuellen Vorrat an. Vergleiche ihn mit gestern zur gleichen Zeit, sofern du weder nachgefüllt noch geladen hast."))
                .font(.footnote)
            HStack {
                TextField(L("Stand vor 24 Stunden"), text: $previous)
                    .keyboardType(.decimalPad)
                Text(unit)
            }
            if let rate = input.measuredRate(previous: previous, multiplier: multiplier),
               (ResourceInput.number(previous) ?? 0) <= (limit ?? .infinity) {
                let formatted = (ceil(rate * 1000) / 1000).formatted(.number.grouping(.never).precision(.fractionLength(0...3)))
                Button(L("%@ als Tagesverbrauch übernehmen", formatted + " " + unit)) {
                    input.daily = formatted
                    open = false
                }
            } else if !previous.isEmpty {
                Text(L("Für den Vergleich muss der frühere Bestand größer und innerhalb der Kapazität sein.")).font(.footnote)
            }
        }.font(.subheadline)
    }
}
