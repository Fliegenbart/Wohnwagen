import SwiftData
import SwiftUI

struct CostsView: View {
    @EnvironmentObject private var activeVehicleStore: ActiveVehicleStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Query(sort: \VehicleProfile.createdAt) private var vehicles: [VehicleProfile]
    @Query(sort: \Trip.startDate) private var trips: [Trip]
    @Query(sort: \CostEntry.date, order: .reverse) private var costs: [CostEntry]

    @State private var exportFailed = false
    @State private var exportFile: ExportFile?
    @State private var tripFormContext: TripFormContext?
    @State private var costFormContext: CostFormContext?
    @State private var hasAppeared = false

    var body: some View {
        let vehicle = activeVehicleStore.activeVehicle(in: vehicles)
        let trip = AppDataLocator.activeTrip(for: vehicle, trips: trips)
        let vehicleTrips = trips
            .filter { $0.vehicleID == vehicle?.id }
            .sorted(by: { $0.startDate > $1.startDate })
        let vehicleCosts = AppDataLocator.costs(for: vehicle, costs: costs)
        let tripCosts = vehicleCosts.filter { $0.tripID == trip?.id && !$0.isRecurringFixedCost }
        let fixedCosts = vehicleCosts.filter(\.isRecurringFixedCost)
        let tripTotal = tripCosts.reduce(0) { $0 + $1.amountEUR }
        let tripNights = tripCosts.compactMap(\.nights).reduce(0, +)
        let distance = trip?.plannedDistanceKm ?? 0
        let annualFixed = fixedCosts.reduce(0) { $0 + ReadinessEngine.annualizedAmount(for: $1) }
        let annualVariable = vehicleCosts
            .filter { Calendar.current.isDate($0.date, equalTo: .now, toGranularity: .year) && !$0.isRecurringFixedCost }
            .reduce(0) { $0 + $1.amountEUR }
        let annualTotal = annualFixed + annualVariable
        let presentation = CostsPresentation.make(
            tripTotal: tripTotal,
            perNight: tripNights > 0 ? tripTotal / Double(tripNights) : nil,
            perHundredKm: distance > 0 ? (tripTotal / distance * 100) : nil,
            annualTotal: annualTotal
        )

        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if let vehicle {
                    FeatureHeader(
                        eyebrow: vehicle.name,
                        title: L("Kosten"),
                        subtitle: L("Reisekosten und feste Ausgaben für deinen aktiven Camper.")
                    )
                    .opacity(hasAppeared ? 1 : 0.01)
                    .offset(y: hasAppeared ? 0 : 10)

                    summaryBlock(
                        stats: presentation.stats, costs: tripCosts,
                        title: trip?.title ?? L("Reisekosten"),
                        subtitle: trip == nil
                            ? L("Ohne aktive Reise siehst du hier Fixkosten und noch nicht zugeordnete Ausgaben.")
                            : ""
                    )

                    costSection(title: L("Aktive Reise"), subtitle: trip == nil ? L("Leg eine Reise an, damit neue Kosten sauber zugeordnet werden.") : L("Neue variable Kosten landen automatisch bei der aktiven Reise.")) {
                        if let trip {
                            VStack(alignment: .leading, spacing: 12) {
                                Button {
                                    tripFormContext = TripFormContext(trip: trip)
                                } label: {
                                    HStack(alignment: .top, spacing: 12) {
                                        Image(systemName: "map.fill")
                                            .font(.headline)
                                            .foregroundStyle(AppTheme.accent)
                                            .frame(width: 36, height: 36)
                                            .background(AppTheme.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                                        VStack(alignment: .leading, spacing: 6) {
                                            Text(trip.title)
                                                .font(.headline.weight(.semibold))
                                                .foregroundStyle(AppTheme.ink)
                                            if !trip.destinationSummary.isEmpty {
                                                Text(trip.destinationSummary)
                                                    .font(.subheadline)
                                                    .foregroundStyle(AppTheme.mutedInk)
                                            }
                                            Text(L("Start: %@", trip.startDate.shortDateString()))
                                                .font(.footnote)
                                                .foregroundStyle(AppTheme.mutedInk)
                                        }

                                        Spacer()

                                        Image(systemName: "square.and.pencil")
                                            .font(.footnote.weight(.bold))
                                            .foregroundStyle(AppTheme.mutedInk)
                                    }
                                    .padding(.vertical, 6)
                                }
                                .buttonStyle(.plain)

                                Button(L("Neue Reise starten")) {
                                    tripFormContext = TripFormContext(trip: nil)
                                }
                                .buttonStyle(.bordered)
                            }
                        } else {
                            VStack(alignment: .leading, spacing: 12) {
                                Text(L("Gerade keine Reise aktiv."))
                                    .foregroundStyle(AppTheme.mutedInk)
                                Button(L("Neue Reise")) {
                                    tripFormContext = TripFormContext(trip: nil)
                                }
                                .buttonStyle(.borderedProminent)
                            }
                        }
                    }

                    costSection(
                        title: trip == nil ? L("Reisekosten") : L("Kosten dieser Reise"),
                        subtitle: trip == nil
                            ? L("Diese Einträge sind noch keiner aktiven Reise zugeordnet.")
                            : L("Alle Einträge der aktiven Reise.")
                    ) {
                        VStack(alignment: .leading, spacing: 12) {
                            Button(trip == nil ? L("Kosten eintragen") : L("Kosten für diese Reise eintragen")) {
                                costFormContext = CostFormContext(cost: nil)
                            }
                            .buttonStyle(.borderedProminent)

                            if tripCosts.isEmpty {
                                Text(trip == nil ? L("Sobald du etwas einträgst, taucht es hier auf.") : L("Noch keine Kosten für diese Reise."))
                                    .foregroundStyle(AppTheme.mutedInk)
                            } else {
                                ForEach(tripCosts) { cost in
                                    Button {
                                        costFormContext = CostFormContext(cost: cost)
                                    } label: {
                                        CostRow(cost: cost)
                                    }
                                    .buttonStyle(.plain)

                                    if cost.id != tripCosts.last?.id {
                                        Divider()
                                    }
                                }
                            }
                        }
                    }

                    costSection(title: L("Fixkosten"), subtitle: L("Versicherung, Stellplatzmiete und andere wiederkehrende Ausgaben.")) {
                        VStack(alignment: .leading, spacing: 12) {
                            Button(L("Laufende Kosten hinzufügen")) {
                                costFormContext = CostFormContext(cost: nil, startsAsFixedCost: true)
                            }
                            .buttonStyle(.bordered)

                            if fixedCosts.isEmpty {
                                Text(L("Noch keine laufenden Kosten hinterlegt."))
                                    .foregroundStyle(AppTheme.mutedInk)
                            } else {
                                ForEach(fixedCosts) { cost in
                                    Button {
                                        costFormContext = CostFormContext(cost: cost)
                                    } label: {
                                        FixedCostRow(cost: cost)
                                    }
                                    .buttonStyle(.plain)

                                    if cost.id != fixedCosts.last?.id {
                                        Divider()
                                    }
                                }
                            }
                        }
                    }
                } else {
                    ContentUnavailableView(
                        L("Noch kein Camper"),
                        systemImage: "eurosign.circle",
                        description: Text(L("Leg zuerst deinen Camper an — dann behältst du alle Kosten im Blick."))
                    )
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    if vehicle != nil {
                        Button(trip == nil ? L("Neue Reise") : L("Reise bearbeiten")) {
                            tripFormContext = TripFormContext(trip: trip)
                        }

                        Button(L("Kosten eintragen")) {
                            costFormContext = CostFormContext(cost: nil)
                        }

                        Button(L("Laufende Kosten hinzufügen")) {
                            costFormContext = CostFormContext(cost: nil, startsAsFixedCost: true)
                        }

                        if !vehicleCosts.isEmpty {
                            Divider()
                            Button(L("Kosten als CSV exportieren")) {
                                do { exportFile = try ExportService.exportCostsCSV(costs: vehicleCosts) } catch { exportFailed = true }
                            }
                        }
                    }

                } label: {
                    Label(L("Mehr"), systemImage: "ellipsis.circle")
                }
            }
        }

        .sheet(item: $exportFile) { ShareFileSheet(url: $0.url) }
        .alert(L("Export fehlgeschlagen"), isPresented: $exportFailed) { Button("OK") {} }
        .sheet(item: $tripFormContext) { context in
            if let vehicle {
                TripFormView(vehicle: vehicle, existingTrip: context.trip, allTrips: vehicleTrips)
            }
        }
        .sheet(item: $costFormContext) { context in
            if let vehicle {
                CostEntryFormView(vehicle: vehicle, activeTrip: trip, existingCost: context.cost, startsAsFixedCost: context.startsAsFixedCost)
            }
        }
        .task {
            guard !hasAppeared else { return }
            if reduceMotion {
                hasAppeared = true
            } else {
                withAnimation(.easeOut(duration: 0.22)) {
                    hasAppeared = true
                }
            }
        }
    }

    private func costSection<Content: View>(title: String, subtitle: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.system(.title3, design: .rounded, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.mutedInk)
            }
            AlpineSurface(role: .section) {
                content()
            }
        }
        .opacity(hasAppeared ? 1 : 0.01)
        .offset(y: hasAppeared ? 0 : 18)
    }

    private func summaryBlock(stats: [SummaryStat], costs: [CostEntry], title: String, subtitle: String) -> some View {
        let totals = Dictionary(grouping: costs, by: \.category)
            .map { (category: $0.key, amount: $0.value.reduce(0.0) { $0 + $1.amountEUR }) }
            .sorted { $0.amount > $1.amount }
        let total = totals.reduce(0.0) { $0 + $1.amount }
        let colors = [AppTheme.mint, AppTheme.sun, AppTheme.sky, AppTheme.coral, AppTheme.lavender]
        return AlpineSurface(role: .focus) {
            VStack(alignment: .leading, spacing: 14) {
                Text(title).font(.headline)
                Text(total.euroString).font(.system(.largeTitle, design: .rounded, weight: .bold)).monospacedDigit()
                if !subtitle.isEmpty { Text(subtitle).font(.subheadline) }
                if total > 0 {
                    GeometryReader { proxy in
                        HStack(spacing: 0) {
                            ForEach(totals.indices, id: \.self) { i in
                                colors[i % colors.count].frame(width: proxy.size.width * max(0, totals[i].amount / total))
                            }
                        }.clipShape(Capsule())
                    }.frame(height: 12).accessibilityHidden(true)
                    ForEach(totals.indices, id: \.self) { i in
                        HStack {
                            Circle().fill(colors[i % colors.count]).frame(width: 10, height: 10)
                            Text(totals[i].category.title)
                            Spacer()
                            Text(totals[i].amount.euroString).monospacedDigit()
                        }.font(.subheadline).accessibilityElement(children: .combine)
                    }
                }
                Divider().overlay(.white.opacity(0.3))
                ForEach(stats.dropFirst()) { stat in
                    HStack {
                        Text(stat.title)
                        Spacer()
                        Text(stat.value).monospacedDigit()
                    }.font(.subheadline.bold()).accessibilityElement(children: .combine)
                }
            }.foregroundStyle(.white)
        }
    }
}

private struct CostRow: View {
    let cost: CostEntry

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: iconName)
                .font(.headline)
                .foregroundStyle(AppTheme.accent)
                .frame(width: 36, height: 36)
                .background(AppTheme.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            VStack(alignment: .leading, spacing: 6) {
                Text(cost.category.title)
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(AppTheme.ink)
                Text(cost.notes.isEmpty ? cost.date.shortDateString() : cost.notes)
                    .font(.caption)
                    .foregroundStyle(AppTheme.mutedInk)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 6) {
                Text(cost.amountEUR.euroString)
                    .font(.headline.weight(.bold))
                    .foregroundStyle(AppTheme.ink)
                Image(systemName: "square.and.pencil")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.mutedInk)
            }
        }
        .padding(.vertical, 4)
    }

    private var iconName: String {
        switch cost.category {
        case .fuel: "fuelpump.fill"
        case .toll: "road.lanes"
        case .ferry: "ferry.fill"
        case .campsite: "parkingsign.circle.fill"
        case .gas: "flame.fill"
        case .electricity: "bolt.fill"
        case .waterDisposal: "drop.fill"
        case .workshop: "wrench.and.screwdriver.fill"
        case .other: "ellipsis.circle.fill"
        }
    }
}

private struct FixedCostRow: View {
    let cost: CostEntry

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 6) {
                Text(cost.notes.isEmpty ? cost.category.title : cost.notes)
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(AppTheme.ink)
                Text(recurrenceLabel)
                    .font(.caption)
                    .foregroundStyle(AppTheme.mutedInk)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 6) {
                Text(ReadinessEngine.annualizedAmount(for: cost).euroString)
                    .font(.headline.weight(.bold))
                    .foregroundStyle(AppTheme.ink)
                Image(systemName: "square.and.pencil")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.mutedInk)
            }
        }
        .padding(.vertical, 4)
    }

    private var recurrenceLabel: String {
        switch cost.recurrence {
        case .monthly: L("Monatlich")
        case .quarterly: L("Vierteljährlich")
        case .yearly: L("Jährlich")
        case nil: L("Einmalig")
        }
    }
}

struct TripFormContext: Identifiable {
    let id = UUID()
    let trip: Trip?
}

private struct CostFormContext: Identifiable {
    let id = UUID()
    let cost: CostEntry?
    let startsAsFixedCost: Bool

    init(cost: CostEntry?, startsAsFixedCost: Bool? = nil) {
        self.cost = cost
        self.startsAsFixedCost = startsAsFixedCost ?? cost?.isRecurringFixedCost ?? false
    }
}

private struct TripDraft {
    var title: String
    var startDate: Date
    var hasEndDate: Bool
    var endDate: Date
    var destinationSummary: String
    var hasPlannedDistance: Bool
    var plannedDistanceKm: Double
    var isActive: Bool
    var notes: String

    init(trip: Trip?) {
        title = trip?.title ?? ""
        startDate = trip?.startDate ?? .now
        hasEndDate = trip?.endDate != nil
        endDate = trip?.endDate ?? .now
        destinationSummary = trip?.destinationSummary ?? ""
        hasPlannedDistance = trip?.plannedDistanceKm != nil
        plannedDistanceKm = trip?.plannedDistanceKm ?? 0
        isActive = trip?.isActive ?? true
        notes = trip?.notes ?? ""
    }

    var canSave: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        (!hasEndDate || Calendar.current.startOfDay(for: endDate) >= Calendar.current.startOfDay(for: startDate)) &&
        (!hasPlannedDistance || plannedDistanceKm > 0)
    }
}

private struct CostDraft {
    var date: Date
    var category: CostCategory
    var amountEUR: Double
    var notes: String
    var isRecurringFixedCost: Bool
    var recurrence: FixedCostInterval
    var hasOdometer: Bool
    var odometerKm: Double
    var hasNights: Bool
    var nights: Int
    var hasLiters: Bool
    var liters: Double

    init(cost: CostEntry?, startsAsFixedCost: Bool = false) {
        date = cost?.date ?? .now
        category = cost?.category ?? .fuel
        amountEUR = cost?.amountEUR ?? 0
        notes = cost?.notes ?? ""
        isRecurringFixedCost = cost?.isRecurringFixedCost ?? startsAsFixedCost
        recurrence = cost?.recurrence ?? .yearly
        hasOdometer = cost?.odometerKm != nil
        odometerKm = cost?.odometerKm ?? 0
        hasNights = cost?.nights != nil
        nights = cost?.nights ?? 1
        hasLiters = cost?.liters != nil
        liters = cost?.liters ?? 0
    }

    var canSave: Bool { amountEUR > 0 && amountEUR.isFinite && (!hasOdometer || (0...10000000).contains(odometerKm)) && (!hasLiters || liters > 0) }
}

struct TripFormView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let vehicle: VehicleProfile
    let existingTrip: Trip?
    let allTrips: [Trip]

    @State private var draft: TripDraft
    @State private var saveFailed = false
    @State private var showDeleteConfirmation = false

    init(vehicle: VehicleProfile, existingTrip: Trip?, allTrips: [Trip]) {
        self.vehicle = vehicle
        self.existingTrip = existingTrip
        self.allTrips = allTrips
        _draft = State(initialValue: TripDraft(trip: existingTrip))
    }

    var body: some View {
        NavigationStack {
            RoadSheetScaffold(
                eyebrow: L("Kosten"),
                title: existingTrip == nil ? L("Neue Reise") : L("Reise anpassen"),
                subtitle: SheetCopy.tripSubtitle,
                systemImage: "road.lanes"
            ) {
                Form {
                    Section {
                        TextField(L("z. B. Osterwochenende am Chiemsee"), text: $draft.title)
                        TextField(L("Ziel oder Route"), text: $draft.destinationSummary)
                        DatePicker(L("Start"), selection: $draft.startDate, displayedComponents: .date)
                    } header: {
                        Text(L("Reise"))
                    } footer: {
                        Text(L("Gib der Reise einen Namen, den du später sofort wiedererkennst."))
                    }

                    Section {
                        Toggle(L("Enddatum eintragen"), isOn: $draft.hasEndDate.animation())
                            .onChange(of: draft.startDate, initial: true) { _, start in
                                draft.endDate = max(draft.endDate, start)
                            }
                        if draft.hasEndDate {
                            DatePicker(L("Ende"), selection: $draft.endDate, in: Calendar.current.startOfDay(for: draft.startDate)..., displayedComponents: .date)
                        }

                        Toggle(L("Geplante Strecke eintragen"), isOn: $draft.hasPlannedDistance.animation())
                        if draft.hasPlannedDistance {
                            MeasurementRow(L("Kilometer")) {
                                TextField("—", value: $draft.plannedDistanceKm, format: .number.grouping(.never))
                                    .keyboardType(.decimalPad).multilineTextAlignment(.trailing)
                                    .accessibilityLabel(L("Kilometer")).frame(minWidth: 76)
                            }
                        }

                        Toggle(L("Als aktive Reise verwenden"), isOn: $draft.isActive)
                    } header: {
                        Text(L("Planung"))
                    } footer: {
                        Text(L("Es kann immer nur eine Reise gleichzeitig aktiv sein. Wenn du diese aktivierst, wird die andere beendet."))
                    }

                    Section(L("Notizen")) {
                        TextEditor(text: $draft.notes)
                            .frame(minHeight: 120)
                    }

                    if existingTrip != nil {
                        Section {
                            Button(role: .destructive) {
                                showDeleteConfirmation = true
                            } label: {
                                Label(L("Reise löschen"), systemImage: "trash")
                            }
                        } footer: {
                            Text(L("Bisherige Kosten bleiben erhalten — sie werden nur keiner Reise mehr zugeordnet."))
                        }
                    }
                }
            }
            .navigationTitle(existingTrip == nil ? L("Neue Reise starten") : L("Reise anpassen"))
            .navigationBarTitleDisplayMode(.inline)
            .alert(L("Speichern fehlgeschlagen"), isPresented: $saveFailed) { Button("OK") {} }
            .alert(L("Reise wirklich entfernen?"), isPresented: $showDeleteConfirmation) {
                Button(L("Entfernen"), role: .destructive) {
                    deleteTrip()
                }
                Button(L("Abbrechen"), role: .cancel) {}
            } message: {
                Text(L("Personen und Beladungswerte dieser Reise werden gelöscht. Kosten und Listen bleiben ohne Reise erhalten. Packstücke werden deaktiviert."))
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("Abbrechen")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(existingTrip == nil ? L("Speichern") : L("Fertig")) {
                        saveTrip()
                    }
                    .disabled(!draft.canSave)
                }
            }
        }
    }

    private func saveTrip() {
        guard draft.canSave else { return }

        if draft.isActive {
            for trip in allTrips where trip.id != existingTrip?.id {
                trip.isActive = false
            }
        }

        if let existingTrip {
            existingTrip.title = draft.title
            existingTrip.startDate = draft.startDate
            existingTrip.endDate = draft.hasEndDate ? draft.endDate : nil
            existingTrip.destinationSummary = draft.destinationSummary
            existingTrip.plannedDistanceKm = draft.hasPlannedDistance ? draft.plannedDistanceKm : nil
            existingTrip.isActive = draft.isActive
            existingTrip.notes = draft.notes
        } else {
            let trip = Trip(
                vehicleID: vehicle.id,
                title: draft.title,
                startDate: draft.startDate,
                endDate: draft.hasEndDate ? draft.endDate : nil,
                destinationSummary: draft.destinationSummary,
                plannedDistanceKm: draft.hasPlannedDistance ? draft.plannedDistanceKm : nil,
                isActive: draft.isActive,
                notes: draft.notes
            )
            modelContext.insert(trip)
            vehicle.trips.append(trip)
        }

        vehicle.updatedAt = .now
        do { try modelContext.save() } catch {
            modelContext.rollback()
            saveFailed = true
            return
        }
        dismiss()
    }

    private func deleteTrip() {
        guard let existingTrip else { return }

        for cost in vehicle.costs where cost.tripID == existingTrip.id {
            cost.tripID = nil
        }

        for item in vehicle.packingItems where item.tripID == existingTrip.id {
            item.tripID = nil
            if !item.isPersistent { item.includeInCurrentLoad = false }
        }
        for passenger in vehicle.passengers where passenger.tripID == existingTrip.id {
            modelContext.delete(passenger)
        }
        for settings in vehicle.loadSettings where settings.tripID == existingTrip.id {
            modelContext.delete(settings)
        }
        for run in vehicle.checklists where run.tripID == existingTrip.id { run.tripID = nil }
        vehicle.trips.removeAll { $0.id == existingTrip.id }
        vehicle.updatedAt = .now
        modelContext.delete(existingTrip)
        do { try modelContext.save() } catch {
            modelContext.rollback()
            saveFailed = true
            return
        }
        dismiss()
    }
}

private struct CostEntryFormView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let vehicle: VehicleProfile
    let activeTrip: Trip?
    let existingCost: CostEntry?
    let startsAsFixedCost: Bool

    @State private var draft: CostDraft
    @State private var saveFailed = false
    @State private var showDeleteConfirmation = false

    init(vehicle: VehicleProfile, activeTrip: Trip?, existingCost: CostEntry?, startsAsFixedCost: Bool) {
        self.vehicle = vehicle
        self.activeTrip = activeTrip
        self.existingCost = existingCost
        self.startsAsFixedCost = startsAsFixedCost
        _draft = State(initialValue: CostDraft(cost: existingCost, startsAsFixedCost: startsAsFixedCost))
    }

    var body: some View {
        NavigationStack {
            RoadSheetScaffold(
                eyebrow: L("Kosten"),
                title: existingCost == nil ? L("Kosten eintragen") : L("Kosten anpassen"),
                subtitle: SheetCopy.costEntrySubtitle,
                systemImage: "eurosign.circle.fill"
            ) {
                Form {
                    Section {
                        DatePicker(L("Datum"), selection: $draft.date, displayedComponents: .date)
                        Picker(L("Kategorie"), selection: $draft.category) {
                            ForEach(CostCategory.allCases) { category in
                                Text(category.title).tag(category)
                            }
                        }
                        MeasurementRow(L("Betrag in €")) {
                            TextField("—", value: $draft.amountEUR, format: .number.grouping(.never))
                                .keyboardType(.decimalPad).multilineTextAlignment(.trailing)
                                .accessibilityLabel(L("Betrag in €")).frame(minWidth: 76)
                        }
                        TextField(L("Notiz"), text: $draft.notes)
                    } header: {
                        Text(L("Wofür?"))
                    } footer: {
                        Text(L("Tanken, Maut, Stellplatz, Werkstatt …"))
                    }

                    Section {
                        Toggle(L("Als regelmäßige Kosten speichern"), isOn: $draft.isRecurringFixedCost.animation())

                        if draft.isRecurringFixedCost {
                            Picker(L("Intervall"), selection: $draft.recurrence) {
                                Text(L("Monatlich")).tag(FixedCostInterval.monthly)
                                Text(L("Vierteljährlich")).tag(FixedCostInterval.quarterly)
                                Text(L("Jährlich")).tag(FixedCostInterval.yearly)
                            }
                        } else if let activeTrip {
                            LabeledContent(L("Gehört zu"), value: activeTrip.title)
                        } else {
                            Text(L("Wird ohne Reise gespeichert. Sobald eine Reise aktiv ist, ordnest du neue Kosten direkt zu."))
                                .font(.footnote)
                                .foregroundStyle(AppTheme.mutedInk)
                        }
                    } header: {
                        Text(L("Zuordnung"))
                    }

                    Section(L("Noch ein paar Details")) {
                        Toggle(L("Kilometerstand speichern"), isOn: $draft.hasOdometer.animation())
                        if draft.hasOdometer {
                            MeasurementRow(L("Kilometerstand")) {
                                TextField("—", value: $draft.odometerKm, format: .number.grouping(.never))
                                    .keyboardType(.decimalPad).multilineTextAlignment(.trailing)
                                    .accessibilityLabel(L("Kilometerstand")).frame(minWidth: 76)
                            }
                        }

                        Toggle(L("Nächte speichern"), isOn: $draft.hasNights.animation())
                        if draft.hasNights {
                            Stepper(L("Nächte: %@", draft.nights), value: $draft.nights, in: 1...90)
                        }

                        Toggle(L("Liter speichern"), isOn: $draft.hasLiters.animation())
                        if draft.hasLiters {
                            MeasurementRow(L("Liter")) {
                                TextField("—", value: $draft.liters, format: .number.grouping(.never))
                                    .keyboardType(.decimalPad).multilineTextAlignment(.trailing)
                                    .accessibilityLabel(L("Liter")).frame(minWidth: 76)
                            }
                        }
                    }

                    if existingCost != nil {
                        Section {
                            Button(role: .destructive) {
                                showDeleteConfirmation = true
                            } label: {
                                Label(L("Kosten löschen"), systemImage: "trash")
                            }
                        } footer: {
                            Text(L("Der Eintrag verschwindet aus deiner Übersicht."))
                        }
                    }
                }
            }
            .navigationTitle(existingCost == nil ? L("Kosten eintragen") : L("Kosten bearbeiten"))
            .navigationBarTitleDisplayMode(.inline)
            .alert(L("Speichern fehlgeschlagen"), isPresented: $saveFailed) { Button("OK") {} }
            .alert(L("Kosten wirklich entfernen?"), isPresented: $showDeleteConfirmation) {
                Button(L("Entfernen"), role: .destructive) {
                    deleteCost()
                }
                Button(L("Abbrechen"), role: .cancel) {}
            } message: {
                Text(L("Dieser Eintrag wird dauerhaft entfernt."))
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("Abbrechen")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(existingCost == nil ? L("Speichern") : L("Fertig")) {
                        saveCost()
                    }
                    .disabled(!draft.canSave)
                }
            }
        }
    }

    private func saveCost() {
        guard draft.canSave else { return }

        let tripID = draft.isRecurringFixedCost ? nil : (existingCost?.tripID ?? activeTrip?.id)

        if let existingCost {
            existingCost.date = draft.date
            existingCost.category = draft.category
            existingCost.amountEUR = draft.amountEUR
            existingCost.notes = draft.notes
            existingCost.tripID = tripID
            existingCost.isRecurringFixedCost = draft.isRecurringFixedCost
            existingCost.recurrence = draft.isRecurringFixedCost ? draft.recurrence : nil
            existingCost.odometerKm = draft.hasOdometer ? draft.odometerKm : nil
            existingCost.nights = draft.hasNights ? draft.nights : nil
            existingCost.liters = draft.hasLiters ? draft.liters : nil
        } else {
            let cost = CostEntry(
                vehicleID: vehicle.id,
                tripID: tripID,
                date: draft.date,
                category: draft.category,
                amountEUR: draft.amountEUR,
                odometerKm: draft.hasOdometer ? draft.odometerKm : nil,
                nights: draft.hasNights ? draft.nights : nil,
                liters: draft.hasLiters ? draft.liters : nil,
                notes: draft.notes,
                isRecurringFixedCost: draft.isRecurringFixedCost,
                recurrence: draft.isRecurringFixedCost ? draft.recurrence : nil
            )
            modelContext.insert(cost)
            vehicle.costs.append(cost)
        }

        vehicle.updatedAt = .now
        do { try modelContext.save() } catch {
            modelContext.rollback()
            saveFailed = true
            return
        }
        dismiss()
    }

    private func deleteCost() {
        guard let existingCost else { return }
        vehicle.costs.removeAll { $0.id == existingCost.id }
        vehicle.updatedAt = .now
        modelContext.delete(existingCost)
        do { try modelContext.save() } catch {
            modelContext.rollback()
            saveFailed = true
            return
        }
        dismiss()
    }
}

#Preview {
    NavigationStack {
        CostsView()
            .environmentObject(ActiveVehicleStore())
    }
    .modelContainer(PreviewStore.container)
}
