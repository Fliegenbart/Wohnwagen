import SwiftData
import SwiftUI

struct WeightView: View {
    @EnvironmentObject private var activeVehicleStore: ActiveVehicleStore
    @EnvironmentObject private var navigation: AppNavigationState
    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Query(sort: \VehicleProfile.createdAt) private var vehicles: [VehicleProfile]
    @Query(sort: \Trip.startDate) private var trips: [Trip]
    @Query(sort: \PackingItem.name) private var packingItems: [PackingItem]
    @Query(sort: \PassengerLoad.name) private var passengers: [PassengerLoad]
    @Query(sort: \TripLoadSettings.id) private var loadSettings: [TripLoadSettings]
    @State private var packingItemFormContext: PackingItemFormContext?
    @State private var passengerFormContext: PassengerFormContext?
    @State private var loadSettingsFormContext: LoadSettingsFormContext?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var hasAppeared = false

    var body: some View {
        let vehicle = activeVehicleStore.activeVehicle(in: vehicles)
        let trip = AppDataLocator.activeTrip(for: vehicle, trips: trips)
        let activeSettings = AppDataLocator.loadSettings(for: vehicle, trip: trip, settings: loadSettings)
        let vehicleItems = AppDataLocator.packingItems(for: vehicle, trip: trip, items: packingItems, includeExcluded: true)
        let vehiclePassengers = AppDataLocator.passengers(for: vehicle, trip: trip, passengers: passengers)
        let assessment = AppDataLocator.weightAssessment(
            vehicle: vehicle,
            trip: trip,
            items: packingItems,
            passengers: passengers,
            settings: activeSettings
        )
        let presentation = WeightPresentation.make(assessment: assessment, tripTitle: trip?.title)
        let topContributors = Array(assessment.contributors.prefix(4))

        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                FeatureHeader(
                    eyebrow: L("Gewicht & Reserve"),
                    title: L("Beladung"),
                    subtitle: L("Gesamtgewicht, Reserve und die wichtigsten Lasten für diese Fahrt.")
                )

                if let vehicle {
                    analysisPanel(
                        vehicle: vehicle,
                        assessment: assessment,
                        presentation: presentation
                    )

                    if let margin = assessment.remainingMarginKg, let capacity = vehicle.freshWaterCapacityL, capacity > 0 {
                        WaterPreview(current: activeSettings?.freshWaterLiters ?? 0, capacity: capacity, margin: margin)
                    }
                    weightSection(title: L("Beladung"), subtitle: L("Wasser, Gas und Zusatzlasten für diese Fahrt anpassen.")) {
                        VStack(alignment: .leading, spacing: 14) {
                            if let activeSettings {
                                LoadSettingsSummaryCard(loadSettings: activeSettings) {
                                    loadSettingsFormContext = LoadSettingsFormContext(settings: activeSettings, trip: trip)
                                }
                            } else {
                                VStack(alignment: .leading, spacing: 12) {
                                    Text(L("Für diese Fahrt ist noch keine Beladung eingetragen. Kein Stress — das geht schnell."))
                                        .foregroundStyle(AppTheme.mutedInk)
                                    Button(L("Beladung eintragen")) {
                                        loadSettingsFormContext = LoadSettingsFormContext(settings: nil, trip: trip)
                                    }
                                    .buttonStyle(.borderedProminent)
                                }
                            }

                            if !topContributors.isEmpty {
                                Divider()

                                VStack(alignment: .leading, spacing: 10) {
                                    Text(L("Größte Lasten"))
                                        .font(.footnote.weight(.semibold))
                                        .foregroundStyle(AppTheme.mutedInk)

                                    ForEach(topContributors) { contributor in
                                        WeightContributorRow(
                                            contributor: contributor,
                                            maxWeightKg: topContributors.first?.weightKg ?? contributor.weightKg
                                        )
                                        if contributor.id != topContributors.last?.id {
                                            Divider()
                                        }
                                    }
                                }
                            }
                        }
                    }

                    weightSection(title: L("Packliste"), subtitle: L("Deine Packstücke und ihr Gewicht für diese Fahrt.")) {
                        Button(L("Neues Packstück")) {
                            packingItemFormContext = PackingItemFormContext(item: nil, trip: trip)
                        }
                        .buttonStyle(.borderedProminent)

                        if vehicleItems.isEmpty {
                            Text(L("Noch keine Packstücke eingetragen."))
                                .foregroundStyle(AppTheme.mutedInk)
                        } else {
                            ForEach(vehicleItems) { item in
                                Button {
                                    packingItemFormContext = PackingItemFormContext(item: item, trip: trip)
                                } label: {
                                    VStack(alignment: .leading) {
                                        PackingItemRow(item: item)
                                        if !item.includeInCurrentLoad {
                                            Label(L("Nicht eingerechnet"), systemImage: "minus.circle").font(.caption)
                                        }
                                    }
                                }
                                .buttonStyle(.plain)

                                if item.id != vehicleItems.last?.id {
                                    Divider()
                                }
                            }
                        }
                    }

                    if vehicle.vehicleKind != .caravan {
                    weightSection(title: L("Mitfahrende"), subtitle: L("Wer fährt mit? Personen und Gewicht für diese Fahrt.")) {
                        Button(L("Person hinzufügen")) {
                            passengerFormContext = PassengerFormContext(passenger: nil, trip: trip)
                        }
                        .buttonStyle(.borderedProminent)

                        if vehiclePassengers.isEmpty {
                            Text(L("Noch niemand eingetragen."))
                                .foregroundStyle(AppTheme.mutedInk)
                        } else {
                            ForEach(vehiclePassengers) { person in
                                Button {
                                    passengerFormContext = PassengerFormContext(passenger: person, trip: trip)
                                } label: {
                                    PassengerRow(person: person)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    } else {
                        Text(L("Beim Wohnwagen zählt nur die Anhängerlast. Personen im Zugfahrzeug sind ausgeschlossen. Stützlast und Zugfahrzeug separat prüfen."))
                            .font(.footnote)
                    }
                    weightSection(title: L("Hinweise"), subtitle: L("Was uns bei deinen Daten auffällt.")) {
                        VStack(alignment: .leading, spacing: 12) {
                            Text(L("Nur erfasste Lasten zählen. Gas wird ohne Flaschengewicht berechnet. Bereits mitgewogene Lasten nicht doppelt eintragen. Achslasten separat wiegen."))
                                .font(.footnote)
                                .foregroundStyle(AppTheme.mutedInk)

                            if assessment.warnings.isEmpty {
                                HStack(spacing: 10) {
                                    Image(systemName: "checkmark.seal.fill")
                                        .foregroundStyle(AppTheme.green)
                                    Text(L("Aktuell sieht alles unproblematisch aus."))
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(AppTheme.ink)
                                }
                            } else {
                                ForEach(assessment.warnings, id: \.self) { warning in
                                    HStack(alignment: .top, spacing: 10) {
                                        Image(systemName: "exclamationmark.triangle.fill")
                                            .foregroundStyle(AppTheme.yellow)
                                        Text(warning)
                                            .font(.subheadline.weight(.medium))
                                            .foregroundStyle(AppTheme.ink)
                                    }
                                    .padding(12)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(AppTheme.yellow.opacity(0.10), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                                }
                            }
                        }
                    }
                } else {
                    ContentUnavailableView(
                        L("Noch kein Camper"),
                        systemImage: "scalemass",
                        description: Text(L("Leg deinen Camper an — dann kannst du Reserve und Beladung prüfen."))
                    )
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }

        .sheet(item: $packingItemFormContext) { context in
            if let vehicle {
                PackingItemFormView(vehicle: vehicle, trip: context.trip, existingItem: context.item)
            }
        }
        .sheet(item: $passengerFormContext) { context in
            if let vehicle {
                PassengerFormView(vehicle: vehicle, trip: context.trip, existingPassenger: context.passenger)
            }
        }
        .sheet(item: $loadSettingsFormContext) { context in
            if let vehicle {
                LoadSettingsFormView(vehicle: vehicle, trip: context.trip, existingSettings: context.settings)
            }
        }
        .onAppear {
            handlePendingRoute(navigation.pendingRoute)
        }
        .onChange(of: navigation.pendingRoute) { _, route in
            handlePendingRoute(route)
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

    private func analysisPanel(
        vehicle: VehicleProfile,
        assessment: WeightAssessmentOutput,
        presentation: WeightPresentation
    ) -> some View {
        let compactSignals = dynamicTypeSize >= .xLarge
        let capacityLabel = assessment.remainingMarginKg.map { "\(Int($0.rounded(.down))) kg" } ?? "—"

        return VStack(alignment: .leading, spacing: 12) {
            AlpineSurface(role: .focus) {
                VStack(alignment: .leading, spacing: 18) {
                    HStack(alignment: .top, spacing: 12) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(L("Beladungsanalyse"))
                                .font(.caption.weight(.bold))
                                .textCase(.uppercase)
                                .tracking(0.8)
                                .foregroundStyle(.white.opacity(0.76))

                            Text(presentation.support)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(.white.opacity(0.82))
                        }

                        Spacer()

                        StatusBadge(status: assessment.status, text: assessment.status.title, surface: .dark)
                    }

                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(weightSummaryValue(for: assessment))
                            .font(.system(.largeTitle, design: .rounded, weight: .bold)).monospacedDigit()
                            .foregroundStyle(.white)
                        Text("kg")
                            .font(.headline.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.85))
                        Spacer()
                    }

                    Text(L("Geschätztes Gesamtgewicht"))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.80))

                    if compactSignals {
                        VStack(spacing: 10) {
                            weightHeroSignalCard(
                                title: L("Reserve"),
                                value: capacityLabel,
                                systemImage: "scalemass.fill",
                                accent: .white.opacity(0.92)
                            )
                            weightHeroSignalCard(
                                title: L("Achslast"),
                                value: presentation.axleRiskLabel,
                                systemImage: "gauge.with.dots.needle.50percent",
                                accent: axleRiskAccent(for: assessment.axleRisk)
                            )
                        }
                    } else {
                        HStack(spacing: 10) {
                            weightHeroSignalCard(
                                title: L("Reserve"),
                                value: capacityLabel,
                                systemImage: "scalemass.fill",
                                accent: .white.opacity(0.92)
                            )
                            weightHeroSignalCard(
                                title: L("Achslast"),
                                value: presentation.axleRiskLabel,
                                systemImage: "gauge.with.dots.needle.50percent",
                                accent: axleRiskAccent(for: assessment.axleRisk)
                            )
                        }
                    }

                    Text(assessment.warnings.first ?? presentation.confidenceNote)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.white.opacity(0.82))
                        .fixedSize(horizontal: false, vertical: true)

                    if assessment.estimatedGrossWeightKg == nil {
                        Button(L("Fahrzeugdaten ergänzen")) { navigation.navigate(for: .vehicleProfile) }
                            .buttonStyle(.borderedProminent).tint(.white).foregroundStyle(AppTheme.petrol)
                    } else if let nextAction = assessment.nextAction, assessment.status == .red || assessment.axleRisk != .elevated && assessment.status == .yellow {
                        Text(nextAction)
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.70))
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    GeometryReader { proxy in
                        RoundedRectangle(cornerRadius: 999, style: .continuous)
                            .fill(.white.opacity(0.18))
                            .overlay(alignment: .leading) {
                                RoundedRectangle(cornerRadius: 999, style: .continuous)
                                    .fill(AppTheme.secondaryFixed)
                                    .frame(width: proxy.size.width * weightProgress(for: assessment, gvwr: vehicle.gvwrKg), height: 10)
                            }
                    }
                    .frame(height: 10)

                    HStack(spacing: 12) {
                        Text(L("zGG %@", vehicle.gvwrKg?.kgString ?? "—"))
                        Spacer()
                        Text(vehicle.vehicleKind.title)
                    }
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.70))
                }
            }
        }
        .opacity(hasAppeared ? 1 : 0.01)
        .offset(y: hasAppeared ? 0 : 16)
    }

    private func weightHeroSignalCard(title: String, value: String, systemImage: String, accent: Color) -> some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: systemImage)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(accent)
                .frame(width: 32, height: 32)
                .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.caption.weight(.bold))
                    .textCase(.uppercase)
                    .tracking(0.8)
                    .foregroundStyle(.white.opacity(0.68))

                Text(value)
                    .font(.headline)
                    .minimumScaleFactor(0.82)
                    .foregroundStyle(.white)
            }

            Spacer()
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 14)
        .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func weightSummaryValue(for assessment: WeightAssessmentOutput) -> String {
        guard let value = assessment.estimatedGrossWeightKg else { return "—" }
        return "\(Int(value.rounded(.up)))"
    }

    private func weightProgress(for assessment: WeightAssessmentOutput, gvwr: Double?) -> Double {
        guard let total = assessment.estimatedGrossWeightKg, let gvwr, gvwr > 0 else {
            return 0.0
        }
        return min(max(total / max(gvwr, 1), 0), 1)
    }

    private func axleRiskAccent(for risk: LoadRiskLevel) -> Color {
        switch risk {
        case .low:
            return .white.opacity(0.92)
        case .elevated:
            return AppTheme.yellow
        case .measured:
            return AppTheme.green
        }
    }

    private func weightSection<Content: View>(title: String, subtitle: String, @ViewBuilder content: () -> Content) -> some View {
        SectionCard(title: title, subtitle: subtitle) {
            content()
        }
        .opacity(hasAppeared ? 1 : 0.01)
        .offset(y: hasAppeared ? 0 : 18)
    }

    private func handlePendingRoute(_ route: AppPendingRoute?) {
        guard route == .weight else { return }
        navigation.clearPendingRoute()
    }
}

private struct PackingItemFormContext: Identifiable {
    let id = UUID()
    let item: PackingItem?
    let trip: Trip?
}

private struct PassengerFormContext: Identifiable {
    let id = UUID()
    let passenger: PassengerLoad?
    let trip: Trip?
}

private struct LoadSettingsFormContext: Identifiable {
    let id = UUID()
    let settings: TripLoadSettings?
    let trip: Trip?
}

private struct LoadSettingsSummaryCard: View {
    let loadSettings: TripLoadSettings
    let onEdit: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            summaryRow(L("Frischwasser"), "\(Int(loadSettings.freshWaterLiters.rounded())) l")
            summaryRow(L("Grauwasser"), "\(Int(loadSettings.greyWaterLiters.rounded())) l")
            summaryRow(L("Gasflaschen"), "\(Int(loadSettings.gasBottleFillPercent.rounded())) %")
            summaryRow(L("Heckträger"), "\(Int(loadSettings.rearCarrierLoadKg.rounded())) kg")
            summaryRow(L("Dachlast"), "\(Int(loadSettings.roofLoadKg.rounded())) kg")
            summaryRow(L("Zusatzlast"), "\(Int(loadSettings.extraLoadKg.rounded())) kg")
            if loadSettings.bikesOnRearCarrier {
                Text(L("Fahrräder am Heck markiert. Ihr Gewicht separat eintragen."))
                    .font(.footnote)
                    .foregroundStyle(AppTheme.mutedInk)
            }
            Button(L("Beladung anpassen"), action: onEdit)
                .buttonStyle(.borderedProminent)
        }
    }

    private func summaryRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
                .foregroundStyle(AppTheme.ink)
            Spacer()
            Text(value)
                .foregroundStyle(AppTheme.mutedInk)
        }
        .font(.subheadline.weight(.medium))
    }
}

private struct WeightContributorRow: View {
    let contributor: WeightContributor
    let maxWeightKg: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(contributor.label)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.ink)
                Spacer()
                Text(contributor.weightKg.kgString)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(AppTheme.mutedInk)
            }

            GeometryReader { proxy in
                RoundedRectangle(cornerRadius: 999, style: .continuous)
                    .fill(AppTheme.accent.opacity(0.12))
                    .overlay(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 999, style: .continuous)
                            .fill(AppTheme.accent)
                            .frame(width: max(proxy.size.width * (contributor.weightKg / max(maxWeightKg, 1)), 16))
                    }
            }
            .frame(height: 8)
        }
    }
}

private struct PackingItemRow: View {
    let item: PackingItem

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(item.name)
                    .foregroundStyle(AppTheme.ink)
                Text(item.category.title)
                    .font(.caption)
                    .foregroundStyle(AppTheme.mutedInk)
            }

            Spacer()

            if item.isPersistent {
                Text(L("Dauerhaft dabei"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.accent)
            }

            Text(item.totalWeightKg.kgString)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(AppTheme.mutedInk)
        }
    }
}

private struct PassengerRow: View {
    let person: PassengerLoad

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(person.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.ink)
                Text(person.isDriver ? L("Fahrer:in") : L("Mitfahrend"))
                    .font(.caption.weight(.medium))
                    .foregroundStyle(AppTheme.mutedInk)
            }

            Spacer()

            Text(person.weightKg.kgString)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(AppTheme.mutedInk)
        }
    }
}

private struct PackingItemFormView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let vehicle: VehicleProfile
    let trip: Trip?
    let existingItem: PackingItem?

    @State private var draft: PackingItemDraftData
    @State private var showDeleteConfirmation = false
    @State private var errorMessage: String?

    init(vehicle: VehicleProfile, trip: Trip?, existingItem: PackingItem?) {
        self.vehicle = vehicle
        self.trip = trip
        self.existingItem = existingItem
        var draft = PackingItemDraftData(item: existingItem)
        if trip == nil { draft.isPersistent = true }
        _draft = State(initialValue: draft)
    }

    var body: some View {
        NavigationStack {
            RoadSheetScaffold(
                eyebrow: L("Gewicht"),
                title: existingItem == nil ? L("Neues Packstück") : L("Packstück anpassen"),
                subtitle: SheetCopy.packingItemSubtitle,
                systemImage: "shippingbox.fill"
            ) {
                Form {
                    Section(L("Packstück")) {
                        TextField(L("Name"), text: $draft.name)
                        Picker(L("Kategorie"), selection: $draft.category) {
                            ForEach(WeightCategory.allCases) { category in
                                Text(category.title).tag(category)
                            }
                        }
                        MeasurementRow(L("Menge")) {
                            TextField("—", value: $draft.quantity, format: .number.grouping(.never))
                                .keyboardType(.numberPad).multilineTextAlignment(.trailing)
                                .accessibilityLabel(L("Menge")).frame(minWidth: 76)
                        }
                        MeasurementRow(L("Gewicht pro Stück in kg")) {
                            TextField("—", value: $draft.unitWeightKg, format: .number.grouping(.never))
                                .keyboardType(.decimalPad).multilineTextAlignment(.trailing)
                                .accessibilityLabel(L("Gewicht pro Stück in kg")).frame(minWidth: 76)
                        }
                    }

                    Section(L("Mitfahrt-Typ")) {
                        Toggle(L("Für alle Reisen merken"), isOn: $draft.isPersistent).disabled(trip == nil)
                        Toggle(L("Bei dieser Beladung berücksichtigen"), isOn: $draft.includeInCurrentLoad)
                    }

                    if existingItem != nil {
                        Section {
                            Button(role: .destructive) {
                                showDeleteConfirmation = true
                            } label: {
                                Label(L("Packstück entfernen"), systemImage: "trash")
                            }
                        }
                    }
                }
            }
            .navigationTitle(existingItem == nil ? L("Neues Packstück") : L("Packstück bearbeiten"))
            .navigationBarTitleDisplayMode(.inline)
            .alert(L("Packstück wirklich entfernen?"), isPresented: $showDeleteConfirmation) {
                Button(L("Entfernen"), role: .destructive) {
                    deleteItem()
                }
                Button(L("Abbrechen"), role: .cancel) {}
            } message: {
                Text(L("Das Packstück verschwindet aus deiner Liste."))
            }
            .alert(L("Das hat leider nicht geklappt"), isPresented: errorBinding) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage ?? L("Bitte schau nochmal über deine Eingaben."))
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("Abbrechen")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(existingItem == nil ? L("Speichern") : L("Fertig")) {
                        saveItem()
                    }
                    .disabled(!draft.canSave)
                }
            }
        }
    }

    private var errorBinding: Binding<Bool> {
        Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )
    }

    private func saveItem() {
        do {
            _ = try WeightEditorService.savePackingItem(
                draft: draft,
                existingItem: existingItem,
                vehicle: vehicle,
                trip: trip,
                context: modelContext
            )
            dismiss()
        } catch {
            errorMessage = L("Das hat leider nicht geklappt.")
        }
    }

    private func deleteItem() {
        guard let existingItem else { return }
        do {
            try WeightEditorService.deletePackingItem(existingItem, from: vehicle, context: modelContext)
            dismiss()
        } catch {
            errorMessage = L("Das Packstück konnte nicht gelöscht werden.")
        }
    }
}

private struct PassengerFormView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let vehicle: VehicleProfile
    let trip: Trip?
    let existingPassenger: PassengerLoad?

    @State private var draft: PassengerDraftData
    @State private var showDeleteConfirmation = false
    @State private var errorMessage: String?

    init(vehicle: VehicleProfile, trip: Trip?, existingPassenger: PassengerLoad?) {
        self.vehicle = vehicle
        self.trip = trip
        self.existingPassenger = existingPassenger
        var draft = PassengerDraftData(passenger: existingPassenger)
        if trip == nil { draft.isPersistent = true }
        _draft = State(initialValue: draft)
    }

    var body: some View {
        NavigationStack {
            RoadSheetScaffold(
                eyebrow: L("Gewicht"),
                title: existingPassenger == nil ? L("Person hinzufügen") : L("Person anpassen"),
                subtitle: SheetCopy.passengerSubtitle,
                systemImage: "person.2.fill"
            ) {
                Form {
                    Section(L("Wer fährt mit?")) {
                        TextField(L("Name"), text: $draft.name)
                        MeasurementRow(L("Gewicht in kg")) {
                            TextField("—", value: $draft.weightKg, format: .number.grouping(.never))
                                .keyboardType(.decimalPad).multilineTextAlignment(.trailing)
                                .accessibilityLabel(L("Gewicht in kg")).frame(minWidth: 76)
                        }
                        Toggle(L("Fahrer:in"), isOn: $draft.isDriver)
                        Toggle(L("Für alle Reisen merken"), isOn: $draft.isPersistent).disabled(trip == nil)
                    }

                    if existingPassenger != nil {
                        Section {
                            Button(role: .destructive) {
                                showDeleteConfirmation = true
                            } label: {
                                Label(L("Person entfernen"), systemImage: "trash")
                            }
                        }
                    }
                }
            }
            .navigationTitle(existingPassenger == nil ? L("Person hinzufügen") : L("Person anpassen"))
            .navigationBarTitleDisplayMode(.inline)
            .alert(L("Wirklich entfernen?"), isPresented: $showDeleteConfirmation) {
                Button(L("Entfernen"), role: .destructive) {
                    deletePassenger()
                }
                Button(L("Abbrechen"), role: .cancel) {}
            }
            .alert(L("Das hat leider nicht geklappt"), isPresented: errorBinding) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage ?? L("Bitte prüf Name und Gewicht nochmal."))
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("Abbrechen")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(existingPassenger == nil ? L("Speichern") : L("Fertig")) {
                        savePassenger()
                    }
                    .disabled(!draft.canSave)
                }
            }
        }
    }

    private var errorBinding: Binding<Bool> {
        Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )
    }

    private func savePassenger() {
        do {
            _ = try WeightEditorService.savePassenger(
                draft: draft,
                existingPassenger: existingPassenger,
                vehicle: vehicle,
                trip: trip,
                context: modelContext
            )
            dismiss()
        } catch {
            errorMessage = L("Die mitfahrende Person konnte nicht gespeichert werden.")
        }
    }

    private func deletePassenger() {
        guard let existingPassenger else { return }
        do {
            try WeightEditorService.deletePassenger(existingPassenger, from: vehicle, context: modelContext)
            dismiss()
        } catch {
            errorMessage = L("Der Eintrag konnte nicht gelöscht werden.")
        }
    }
}

private struct LoadSettingsFormView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let vehicle: VehicleProfile
    let trip: Trip?
    let existingSettings: TripLoadSettings?

    @State private var draft: LoadSettingsDraftData
    @State private var errorMessage: String?

    init(vehicle: VehicleProfile, trip: Trip?, existingSettings: TripLoadSettings?) {
        self.vehicle = vehicle
        self.trip = trip
        self.existingSettings = existingSettings
        _draft = State(initialValue: LoadSettingsDraftData(settings: existingSettings))
    }

    var body: some View {
        NavigationStack {
            RoadSheetScaffold(
                eyebrow: L("Gewicht"),
                title: L("Beladung für die Fahrt"),
                subtitle: SheetCopy.loadSettingsSubtitle,
                systemImage: "gauge.with.needle.fill"
            ) {
                Form {
                    Section(L("Frischwasser & Gas")) {
                        Stepper(L("Frischwasser: %@ Liter", Int(draft.freshWaterLiters.rounded())), value: $draft.freshWaterLiters, in: 0...(vehicle.freshWaterCapacityL ?? 120), step: 5)
                        Stepper(L("Grauwasser: %@ Liter", Int(draft.greyWaterLiters.rounded())), value: $draft.greyWaterLiters, in: 0...(vehicle.greyWaterCapacityL ?? 120), step: 5)
                        Stepper(L("Gas: ca. %@ % gefüllt", Int(draft.gasBottleFillPercent.rounded())), value: $draft.gasBottleFillPercent, in: 0...100, step: 10)
                    }

                    Section(L("Zusatzlasten")) {
                        Stepper(L("Heckträger: %@ kg", Int(draft.rearCarrierLoadKg.rounded())), value: $draft.rearCarrierLoadKg, in: 0...150, step: 2)
                        Stepper(L("Dachlast: %@ kg", Int(draft.roofLoadKg.rounded())), value: $draft.roofLoadKg, in: 0...150, step: 2)
                        Stepper(L("Sonstiges obendrauf: %@ kg", Int(draft.extraLoadKg.rounded())), value: $draft.extraLoadKg, in: 0...200, step: 2)
                        Toggle(L("Fahrräder am Heckträger"), isOn: $draft.bikesOnRearCarrier)
                    }

                    Section(L("Notiz")) {
                        TextEditor(text: $draft.notes)
                            .frame(minHeight: 120)
                    }
                }
            }
            .navigationTitle(L("Beladung anpassen"))
            .navigationBarTitleDisplayMode(.inline)
            .alert(L("Das hat leider nicht geklappt"), isPresented: errorBinding) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage ?? L("Versuch es nochmal — manchmal klemmt’s kurz."))
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("Abbrechen")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("Speichern")) {
                        saveSettings()
                    }
                }
            }
        }
    }

    private var errorBinding: Binding<Bool> {
        Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )
    }

    private func saveSettings() {
        do {
            _ = try WeightEditorService.saveLoadSettings(
                draft: draft,
                existingSettings: existingSettings,
                vehicle: vehicle,
                trip: trip,
                context: modelContext
            )
            dismiss()
        } catch {
            errorMessage = L("Das hat leider nicht geklappt.")
        }
    }
}

#Preview {
    NavigationStack {
        WeightView()
            .environmentObject(AppNavigationState())
            .environmentObject(ActiveVehicleStore())
    }
    .modelContainer(PreviewStore.container)
}

private struct WaterPreview: View {
    let current: Double
    let capacity: Double
    let margin: Double
    @State private var preview: Double?

    var body: some View {
        let liters = preview ?? min(current, capacity)
        let reserve = margin + current - liters
        AlpineSurface {
            VStack(alignment: .leading, spacing: 12) {
                Label(L("Wasser simulieren"), systemImage: "drop.fill").font(.headline)
                HStack {
                    Text(liters.literString)
                    Spacer()
                    Text(reserve < 0 ? L("%@ kg zu viel", Int((-reserve).rounded(.up))) : L("%@ kg Reserve", Int(reserve.rounded(.down))))
                        .foregroundStyle(reserve < 0 ? AppTheme.red : AppTheme.petrol)
                }.font(.headline).monospacedDigit()
                Slider(value: Binding(get: { liters }, set: { preview = $0 }), in: 0...capacity, step: min(1, capacity))
                    .accessibilityLabel(L("Frischwasser")).accessibilityValue(liters.literString)
                Text(L("Vorschau ohne Speichern. Aktuell eingetragen: %@", current.literString))
                    .font(.footnote).foregroundStyle(AppTheme.mutedInk)
                if preview != nil { Button(L("Zurücksetzen")) { preview = nil } }
            }
        }
        .onChange(of: current) { preview = nil }
        .onChange(of: capacity) { preview = nil }
    }
}
