import SwiftUI
import SwiftData

struct RentalGuide: Codable, Equatable {
    enum Stage: String, CaseIterable, Codable {
        case pickup, drive, stay, dropoff

        var title: String {
            switch self {
            case .pickup: L("Abholung")
            case .drive: L("Vor der Fahrt")
            case .stay: L("Am Stellplatz")
            case .dropoff: L("Rückgabe")
            }
        }

        var icon: String {
            switch self {
            case .pickup: "key"
            case .drive: "steeringwheel"
            case .stay: "tent"
            case .dropoff: "flag.checkered"
            }
        }

        var tasks: [(id: String, text: String)] {
            switch self {
            case .pickup:
                [
                    ("damage", L("Rundum Fotos machen. Vorschäden auch innen gemeinsam ins Protokoll eintragen.")),
                    ("size", L("Wie hoch ist der Camper mit Dachaufbauten? Wie breit mit Spiegeln? Maße oben eintragen.")),
                    ("load", L("Wie viel dürfen wir noch zuladen? Nach Personen, Gepäck und Wasser fragen.")),
                    ("demo", L("Wasser, Strom, Gas, Heizung und Toilette zeigen lassen und selbst ausprobieren.")),
                    ("contract", L("Kraftstoff, Kilometerstand, Pannennummer und Rückgaberegeln festhalten."))
                ]
            case .drive:
                [
                    ("outside", L("Stromkabel und Schläuche abziehen und verstauen.")),
                    ("roof", L("Markise, Trittstufe und Stützen einfahren. Dachluken und Fenster schließen.")),
                    ("secure", L("Schränke und Außenklappen verriegeln. Gepäck und Fahrräder sichern.")),
                    ("gas", L("Gas und Kühlschrank nach Einweisung für die Fahrt einstellen.")),
                    ("walk", L("Rundgang machen, auf Hindernisse achten und alle anschnallen."))
                ]
            case .stay:
                [
                    ("parking", L("Ebenen Platz wählen, Fahrzeug sichern und Platzregeln prüfen.")),
                    ("supply", L("Wo gibt es Trinkwasser und Strom? Anschlüsse mit der Einweisung abgleichen.")),
                    ("waste", L("Wo darf ich Dusch- und Spülwasser ablassen und die Toilettenkassette leeren?"))
                ]
            case .dropoff:
                [
                    ("clean", L("Toilette, Abwasser und Innenraum nach Mietvertrag erledigen.")),
                    ("fuel", L("Tankstand wie vereinbart herstellen. Beleg behalten.")),
                    ("photos", L("Persönliche Sachen mitnehmen. Zustand, Tank und Kilometerstand fotografieren.")),
                    ("receipt", L("Schlüssel und Zubehör abgeben. Kopie des Rückgabeprotokolls mitnehmen."))
                ]
            }
        }

        var repeating: Bool { self == .drive || self == .stay }
    }

    var contract: [String: String]?
    var dimensions = ""
    var contact = ""
    var returnInfo = ""
    var condition = ""
    var instructions = ""
    var stage: Stage = .pickup
    private(set) var checked = Set<String>()

    mutating func select(_ next: Stage) {
        guard next != stage else { return }
        stage = next
    }

    mutating func toggle(_ id: String) {
        guard !stage.repeating, stage.tasks.contains(where: { $0.id == id }) else { return }
        if !checked.insert(id).inserted { checked.remove(id) }
    }
}

extension VehicleProfile {
    var rental: RentalGuide? {
        guard let rentalData else { return nil }
        return try? JSONDecoder().decode(RentalGuide.self, from: rentalData)
    }

    func saveRental(_ guide: RentalGuide, in context: ModelContext) throws {
        let data = try JSONEncoder().encode(guide)
        let previous = (rentalData, updatedAt)
        rentalData = data
        updatedAt = .now
        do { try context.save() }
        catch {
            (rentalData, updatedAt) = previous
            throw error
        }
    }
}

struct StartRentalButton: View {
    @Environment(\.modelContext) private var context
    @EnvironmentObject private var store: ActiveVehicleStore
    @EnvironmentObject private var navigation: AppNavigationState
    @State private var failed = false
    @Query private var vehicles: [VehicleProfile]
    var started: () -> Void = {}

    var body: some View {
        Button {
            let base = L("Mietcamper")
            let names = Set(vehicles.map(\.name))
            var name = base
            var number = 1
            while names.contains(name) {
                number += 1
                name = base + " " + String(number)
            }
            let vehicle = VehicleProfile(name: name, vehicleKind: .motorhome, brand: "", model: "")
            context.insert(vehicle)
            do {
                try vehicle.saveRental(RentalGuide(), in: context)
                store.select(vehicle)
                navigation.selectedTab = .home
                started()
            } catch {
                context.delete(vehicle)
                failed = true
            }
        } label: {
            Label(L("Ich miete einen Camper"), systemImage: "key.fill")
                .font(.headline).frame(maxWidth: .infinity, minHeight: 50)
                .foregroundStyle(AppTheme.petrol).background(AppTheme.mintSoft, in: RoundedRectangle(cornerRadius: 16))
        }.buttonStyle(.plain)
        .alert(L("Speichern fehlgeschlagen"), isPresented: $failed) { Button("OK") {} }
    }
}

struct RentalDashboard: View {
    let vehicle: VehicleProfile
    let guide: RentalGuide
    @EnvironmentObject private var navigation: AppNavigationState
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var phase
    @State private var draft: RentalEditor?
    @State private var scan = false
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var failed = false
    @State private var sessionChecks = Set<String>()

    private var done: Set<String> { guide.stage.repeating ? sessionChecks : guide.checked }

    var body: some View {
        Text(L("Dein Mietcamper"))
            .font(.system(.title, design: .rounded, weight: .bold))
        Button { draft = RentalEditor(id: vehicle.id, guide: guide) } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label(L("Maße & Mietvertrag"), systemImage: "ruler")
                    Spacer()
                    Image(systemName: "square.and.pencil")
                }.font(.headline)
                if guide.dimensions.isEmpty && guide.contractSummary.isEmpty {
                    Text(L("Frag nach der Höhe inklusive Dachaufbauten. Hier kannst du auch Kontakt und Rückgabe notieren."))
                        .font(.subheadline)
                } else if !guide.dimensions.isEmpty {
                    Text(guide.dimensions).font(.title3.bold())
                }
                ForEach(Array(guide.contractSummary.enumerated()), id: \.offset) { _, text in
                    Text(verbatim: text).font(.subheadline.bold())
                }
                if !guide.contact.isEmpty { Label(guide.contact, systemImage: "phone") }
                if !guide.returnInfo.isEmpty { Label(guide.returnInfo, systemImage: "flag.checkered") }
            }.multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
                .padding(18).foregroundStyle(.white).background(AppTheme.petrol, in: RoundedRectangle(cornerRadius: 20))
        }.buttonStyle(.plain)
        .sheet(item: $draft) { editor in
            RentalForm(guide: editor.guide) { try vehicle.saveRental($0, in: context) }
        }

        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout()) : AnyLayout(HStackLayout(spacing: 10))
        layout {
            Button { scan = true } label: {
                Label(L("Mietvertrag scannen"), systemImage: "doc.viewfinder")
                    .font(.subheadline.bold()).multilineTextAlignment(.leading).padding(.horizontal, 8)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .foregroundStyle(AppTheme.petrol).background(AppTheme.sunSoft, in: RoundedRectangle(cornerRadius: 16))
            }.buttonStyle(.plain)
            CampHubButton(vehicle: vehicle)
        }
        .sheet(isPresented: $scan) {
            ContractScanView(guide: guide) { try vehicle.saveRental($0, in: context) }
        }

        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: typeSize.isAccessibilitySize ? 1 : 2), spacing: 10) {
            ForEach(RentalGuide.Stage.allCases, id: \.self) { stage in
                let selected = guide.stage == stage
                Button {
                    if !selected {
                        update { $0.select(stage) }
                        sessionChecks = []
                    }
                } label: {
                    Label(stage.title, systemImage: stage.icon)
                        .font(.subheadline.bold()).padding(.horizontal, 6)
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .foregroundStyle(selected ? .white : AppTheme.petrol)
                        .background(selected ? AppTheme.petrol : AppTheme.mintSoft, in: RoundedRectangle(cornerRadius: 14))
                }.buttonStyle(.plain).accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        let tasks = guide.stage.tasks
        HStack {
            Text(guide.stage.title).font(.title2.bold())
            Spacer()
            Text("\(tasks.filter { done.contains($0.id) }.count) / \(tasks.count)").monospacedDigit()
        }
        if guide.stage.repeating {
            Button {
                sessionChecks = []
            } label: {
                Label(L("Neu beginnen"), systemImage: "arrow.counterclockwise")
            }
            Text(L("Nur für diesen Durchgang. Beim Wechsel des Abschnitts oder Verlassen der App beginnt die Liste neu."))
                .font(.footnote).foregroundStyle(AppTheme.mutedInk)
        }
        VStack(spacing: 0) {
            ForEach(tasks, id: \.id) { task in
                let marked = done.contains(task.id)
                Button {
                    if guide.stage.repeating {
                        if !sessionChecks.insert(task.id).inserted { sessionChecks.remove(task.id) }
                    } else { update { $0.toggle(task.id) } }
                } label: {
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: marked ? "checkmark.circle.fill" : "circle")
                            .font(.title2).foregroundStyle(AppTheme.petrol)
                        Text(task.text).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                    }.frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 16).contentShape(Rectangle())
                }.buttonStyle(.plain).accessibilityAddTraits(marked ? .isSelected : [])
                if task.id != tasks.last?.id { Divider() }
            }
        }.padding(.horizontal, 16).background(.white, in: RoundedRectangle(cornerRadius: 20))
        .onChange(of: phase) { _, value in if value == .background { sessionChecks = [] } }
        .alert(L("Speichern fehlgeschlagen"), isPresented: $failed) { Button("OK") {} }
        if !guide.stage.repeating {
            Button { navigation.navigate(for: .documents) } label: {
                Label(L("Fotos & Mietunterlagen"), systemImage: "doc.badge.plus")
                    .font(.headline).frame(maxWidth: .infinity, minHeight: 48)
                    .foregroundStyle(AppTheme.petrol).background(AppTheme.mintSoft, in: RoundedRectangle(cornerRadius: 16))
            }.buttonStyle(.plain)
        }
        if !guide.condition.isEmpty { Label(guide.condition, systemImage: "camera") }
        if !guide.instructions.isEmpty { Label(guide.instructions, systemImage: "note.text") }
    }

    private func update(_ change: (inout RentalGuide) -> Void) {
        var next = guide
        change(&next)
        do { try vehicle.saveRental(next, in: context) }
        catch { failed = true }
    }
}

private struct RentalEditor: Identifiable {
    let id: UUID
    let guide: RentalGuide
}

private struct RentalForm: View {
    @Environment(\.dismiss) private var dismiss
    @State var guide: RentalGuide
    @State private var expanded = false
    let save: (RentalGuide) throws -> Void
    @State private var failed = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    field(L("Höhe mit Dachaufbauten, Breite mit Spiegeln, Länge (m)"), $guide.dimensions)
                    field(L("Vermieter und Pannennummer"), $guide.contact)
                    field(L("Rückgabe – wann, wo, welche Regeln?"), $guide.returnInfo)
                }
                Section {
                    DisclosureGroup(L("Vertragsangaben"), isExpanded: $expanded) {
                        ForEach(ContractField.allCases) { item in
                            field(item.title, Binding(get: { guide.detail(item) }, set: { guide.setDetail($0, for: item) }))
                        }
                    }
                }
                Section {
                    field(L("Kilometer, Kraftstoff, Tankstand und Vorschäden"), $guide.condition)
                    field(L("Was hat der Vermieter gezeigt?"), $guide.instructions)
                }
            }
            .onAppear { expanded = !(guide.contract ?? [:]).isEmpty }
            .navigationTitle(L("Mietnotizen"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(L("Abbrechen")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("Fertig")) {
                        do { try save(guide); dismiss() }
                        catch { failed = true }
                    }
                }
            }
            .interactiveDismissDisabled()
            .alert(L("Speichern fehlgeschlagen"), isPresented: $failed) { Button("OK") {} }
        }
    }

    private func field(_ label: String, _ value: Binding<String>) -> some View {
        VStack(alignment: .leading) {
            Text(label).font(.subheadline.bold()).foregroundStyle(AppTheme.petrol)
            TextField("—", text: value, axis: .vertical).accessibilityLabel(label)
        }.padding(.vertical, 4)
    }
}
