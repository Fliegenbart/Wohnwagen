import SwiftData
import SwiftUI

private struct VehicleEditorContext: Identifiable {
    let id = UUID()
    let vehicle: VehicleProfile?
}

enum GarageRowLayout {
    static func prefersStackedMetadata(for dynamicTypeSize: DynamicTypeSize) -> Bool {
        dynamicTypeSize >= .accessibility1
    }
}

private enum GarageVehicleRowMode {
    case selector
    case manager(onSelect: () -> Void, onEdit: () -> Void)
}

struct GarageView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var showDelete = false
    @State private var saveFailed = false
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var activeVehicleStore: ActiveVehicleStore
    @Query(sort: \VehicleProfile.createdAt) private var vehicles: [VehicleProfile]

    @State private var editorContext: VehicleEditorContext?

    private var activeVehicle: VehicleProfile? {
        activeVehicleStore.activeVehicle(in: vehicles)
    }

    private var orderedVehicles: [VehicleProfile] {
        let presentation = GaragePresentation.make(
            vehicles: vehicles,
            activeVehicleID: activeVehicleStore.selectedVehicleID
        )
        let lookup = Dictionary(uniqueKeysWithValues: vehicles.map { ($0.id, $0) })
        return presentation.orderedVehicleIDs.compactMap { lookup[$0] }
    }

    var body: some View {
        NavigationStack {
            AppCanvas {
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        FeatureHeader(
                            eyebrow: L("Dein Camper, dein Startpunkt"),
                            title: L("Garage"),
                            subtitle: L("Wähl deinen Camper und halt die Basisdaten aktuell.")
                        )
                        .padding(.top, 8)

                        StartRentalButton { dismiss() }
                        if vehicles.isEmpty {
                            GarageEmptyState {
                                editorContext = VehicleEditorContext(vehicle: nil)
                            }
                        } else {
                            if let activeVehicle {
                                GarageCurrentVehicleCard(
                                    vehicle: activeVehicle,
                                    onEdit: {
                                        editorContext = VehicleEditorContext(vehicle: activeVehicle)
                                    },
                                    onAddVehicle: {
                                        editorContext = VehicleEditorContext(vehicle: nil)
                                    }
                                )
                            }

                            GarageFleetSection(
                                vehicles: orderedVehicles,
                                activeVehicleID: activeVehicle?.id,
                                onSelect: { vehicle in
                                    activeVehicleStore.select(vehicle)
                                },
                                onEdit: { vehicle in
                                    editorContext = VehicleEditorContext(vehicle: vehicle)
                                },
                                onAddVehicle: {
                                    editorContext = VehicleEditorContext(vehicle: nil)
                                }
                            )

                            if let activeVehicle {
                                GarageDetailSection(
                                    title: L("Basisdaten"),
                                    subtitle: L("Damit kennt die App deinen Camper.")
                                ) {
                                    GarageInfoRow(label: L("Name"), value: activeVehicle.name)
                                    GarageInfoRow(label: L("Marke"), value: joinedValue(activeVehicle.brand, activeVehicle.model))
                                    if let year = activeVehicle.year {
                                        GarageInfoRow(label: L("Baujahr"), value: String(year))
                                    }
                                    if let modelYear = activeVehicle.modelYear {
                                        GarageInfoRow(label: L("Modelljahr"), value: String(modelYear))
                                    }
                                    if let spec = VehicleDraft(vehicle: activeVehicle).selectedSpec {
                                        GarageInfoRow(label: L("Variante"), value: spec.variant)
                                    }
                                    if let mass = activeVehicle.runningOrderKg {
                                        GarageInfoRow(label: SpecField.running.title, value: SpecField.running.format(mass))
                                    }
                                    GarageInfoRow(label: L("Kennzeichen"), value: activeVehicle.licensePlate.fallback(L("Noch offen")))
                                    GarageInfoRow(label: L("Zulassungsland"), value: activeVehicle.country.title)
                                    GarageInfoRow(label: L("Fahrzeugtyp"), value: activeVehicle.vehicleKind.title)
                                }

                                GarageDetailSection(
                                    title: L("Gewicht & Tanks"),
                                    subtitle: L("Mit diesen Werten rechnet die App bei Gewicht, Wasser und Gas.")
                                ) {
                                    GarageInfoRow(label: L("Zulässiges Gesamtgewicht"), value: numberValue(activeVehicle.gvwrKg, suffix: "kg"))
                                    GarageInfoRow(label: L("Leergewicht (gemessen)"), value: numberValue(activeVehicle.preferredBaseWeightKg, suffix: "kg"))
                                    GarageInfoRow(label: L("Frischwasser"), value: numberValue(activeVehicle.freshWaterCapacityL, suffix: "l"))
                                    GarageInfoRow(label: L("Grauwasser"), value: numberValue(activeVehicle.greyWaterCapacityL, suffix: "l"))
                                    GarageInfoRow(label: L("Gas"), value: gasSummary(for: activeVehicle))
                                }

                                GarageDetailSection(
                                    title: L("Service-Intervalle"),
                                    subtitle: L("Damit Wartung und Fristen immer zum richtigen Camper gehören.")
                                ) {
                                    GarageInfoRow(label: L("Service alle … Monate"), value: activeVehicle.serviceIntervalMonths.map { L("%@ Monate", $0) } ?? L("Noch offen"))
                                    GarageInfoRow(label: L("Service alle … km"), value: activeVehicle.serviceIntervalKm.map { "\($0.formatted()) km" } ?? L("Noch offen"))

                                    if !activeVehicle.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                        VStack(alignment: .leading, spacing: 6) {
                                            Text(L("Notizen"))
                                                .font(.footnote.weight(.bold))
                                                .foregroundStyle(AppTheme.mutedInk)
                                            Text(activeVehicle.notes)
                                                .font(.subheadline)
                                                .foregroundStyle(AppTheme.ink)
                                                .fixedSize(horizontal: false, vertical: true)
                                        }
                                        .padding(.top, 4)
                                    }
                                }
                                Button(role: .destructive) { showDelete = true } label: {
                                    Label(L("Fahrzeug löschen"), systemImage: "trash")
                                }.padding(.vertical, 12)
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 24)
                }
            }
            .alert(L("Fahrzeug löschen"), isPresented: $showDelete, presenting: activeVehicle) { vehicle in
                Button(L("Entfernen"), role: .destructive) {
                    do {
                        let nextID = vehicles.first { $0.id != vehicle.id }?.id
                        try VehicleDeletion.remove(vehicle, in: modelContext)
                        activeVehicleStore.select(nextID)
                        dismiss()
                    } catch { saveFailed = true }
                }
                Button(L("Abbrechen"), role: .cancel) {}
            } message: { vehicle in
                Text(L("%@ und alle zugehörigen Reisen, Einträge und Anhänge werden dauerhaft gelöscht.", vehicle.name))
            }
            .alert(L("Speichern fehlgeschlagen"), isPresented: $saveFailed) { Button("OK") {} }
            .navigationTitle(L("Garage"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("Schließen")) { dismiss() }
                }
            }
        }
        .sheet(item: $editorContext) { context in
            VehicleProfileView(vehicle: context.vehicle) { savedVehicle in
                activeVehicleStore.select(savedVehicle)
            }
        }
        .onAppear {
            activeVehicleStore.reconcile(with: vehicles)
        }
    }

    private func numberValue(_ value: Double?, suffix: String) -> String {
        guard let value else { return L("Noch offen") }
        return "\(Int(value.rounded())) \(suffix)"
    }

    private func joinedValue(_ first: String, _ second: String) -> String {
        let values = [first, second].filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        return values.isEmpty ? L("Noch offen") : values.joined(separator: " ")
    }

    private func gasSummary(for vehicle: VehicleProfile) -> String {
        guard let count = vehicle.gasBottleCount, count > 0 else {
            return L("Noch offen")
        }

        let size = vehicle.gasBottleSizeKg.map { " × \(Int($0.rounded())) kg" } ?? ""
        return L("%@ Flaschen%@", count, size)
    }
}

struct VehicleSelectionView: View {
    @EnvironmentObject private var activeVehicleStore: ActiveVehicleStore
    @Query(sort: \VehicleProfile.createdAt) private var vehicles: [VehicleProfile]

    @State private var editorContext: VehicleEditorContext?

    private var orderedVehicles: [VehicleProfile] {
        let presentation = GaragePresentation.make(
            vehicles: vehicles,
            activeVehicleID: activeVehicleStore.selectedVehicleID
        )
        let lookup = Dictionary(uniqueKeysWithValues: vehicles.map { ($0.id, $0) })
        return presentation.orderedVehicleIDs.compactMap { lookup[$0] }
    }

    var body: some View {
        NavigationStack {
            AppCanvas {
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        FeatureHeader(
                            eyebrow: L("Dein Camper, dein Startpunkt"),
                            title: L("Deine Camper."),
                            subtitle: L("Wähl den Camper, mit dem du gerade unterwegs bist.")
                        )
                        .padding(.top, 20)

                        if vehicles.isEmpty {
                            GarageEmptyState {
                                editorContext = VehicleEditorContext(vehicle: nil)
                            }
                        } else {
                            AlpineSurface(role: .section) {
                                VStack(alignment: .leading, spacing: 0) {
                                    ForEach(Array(orderedVehicles.enumerated()), id: \.element.id) { index, vehicle in
                                        Button {
                                            activeVehicleStore.select(vehicle)
                                        } label: {
                                            GarageVehicleRow(
                                                vehicle: vehicle,
                                                isActive: vehicle.id == activeVehicleStore.selectedVehicleID,
                                                mode: .selector
                                            )
                                        }
                                        .buttonStyle(.plain)

                                        if index < orderedVehicles.count - 1 {
                                            Divider()
                                                .padding(.leading, 36)
                                        }
                                    }
                                }
                            }

                            Button(L("Neuen Camper anlegen")) {
                                editorContext = VehicleEditorContext(vehicle: nil)
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 24)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
        .interactiveDismissDisabled()
        .sheet(item: $editorContext) { context in
            VehicleProfileView(vehicle: context.vehicle) { savedVehicle in
                activeVehicleStore.select(savedVehicle)
            }
        }
        .onAppear {
            activeVehicleStore.reconcile(with: vehicles)
        }
    }
}

private struct GarageEmptyState: View {
    let onCreateVehicle: () -> Void

    var body: some View {
        AlpineSurface(role: .section) {
            VStack(alignment: .leading, spacing: 14) {
                Text(L("Noch kein Camper angelegt"))
                    .font(.system(size: 22, weight: .semibold, design: .default))
                    .tracking(-0.3)
                    .foregroundStyle(AppTheme.ink)

                Text(L("Leg deinen ersten Camper an — danach läuft alles automatisch."))
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.mutedInk)
                    .fixedSize(horizontal: false, vertical: true)

                Button(L("Camper anlegen"), action: onCreateVehicle)
                    .buttonStyle(.borderedProminent)
            }
        }
    }
}

private struct GarageCurrentVehicleCard: View {
    let vehicle: VehicleProfile
    let onEdit: () -> Void
    let onAddVehicle: () -> Void

    var body: some View {
        AlpineSurface(role: .focus) {
            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(L("Aktiver Camper"))
                            .font(.caption.weight(.bold))
                            .textCase(.uppercase)
                            .tracking(1.1)
                            .foregroundStyle(AppTheme.sand.opacity(0.86))

                        Text(vehicle.name)
                            .font(.system(size: 30, weight: .semibold))
                            .foregroundStyle(.white)

                        Text(vehicleHeadline(vehicle))
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.82))
                    }

                    Spacer()

                    GarageTag(title: L("Aktiv"), isHighlighted: false)
                }

                HStack(spacing: 10) {
                    GarageTag(title: vehicle.vehicleKind.title, isHighlighted: false)
                    GarageTag(title: vehicle.country.title, isHighlighted: false)
                    GarageTag(title: vehicle.licensePlate.fallback(L("Kennzeichen noch offen")), isHighlighted: false)
                }

                HStack(spacing: 12) {
                    Button(L("Basisdaten bearbeiten"), action: onEdit)
                        .buttonStyle(.borderedProminent)
                        .tint(AppTheme.sand)
                        .foregroundStyle(AppTheme.ink)

                    Button(L("Neuer Camper"), action: onAddVehicle)
                        .buttonStyle(.bordered)
                        .tint(.white.opacity(0.82))
                }
            }
        }
    }
}

private struct GarageFleetSection: View {
    let vehicles: [VehicleProfile]
    let activeVehicleID: UUID?
    let onSelect: (VehicleProfile) -> Void
    let onEdit: (VehicleProfile) -> Void
    let onAddVehicle: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(L("Deine Camper"))
                        .font(.system(size: 22, weight: .semibold, design: .default))
                        .tracking(-0.3)
                        .foregroundStyle(AppTheme.ink)
                    Text(L("Der aktive Camper steht immer oben."))
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.mutedInk)
                }

                Spacer()

                Button(L("Neu"), action: onAddVehicle)
                    .buttonStyle(.bordered)
            }

            AlpineSurface(role: .section) {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(vehicles.enumerated()), id: \.element.id) { index, vehicle in
                        GarageVehicleRow(
                            vehicle: vehicle,
                            isActive: vehicle.id == activeVehicleID,
                            mode: .manager(
                                onSelect: { onSelect(vehicle) },
                                onEdit: { onEdit(vehicle) }
                            )
                        )

                        if index < vehicles.count - 1 {
                            Divider()
                                .padding(.leading, 36)
                        }
                    }
                }
            }
        }
    }
}

private struct GarageVehicleRow: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let vehicle: VehicleProfile
    let isActive: Bool
    let mode: GarageVehicleRowMode

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: isActive ? "checkmark.circle.fill" : "circle")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(isActive ? AppTheme.accent : AppTheme.mutedInk)
                    .padding(.top, 2)

                VStack(alignment: .leading, spacing: 6) {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 8) {
                            rowTitle
                            activeBadge
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            rowTitle
                            activeBadge
                        }
                    }

                    Text(vehicleHeadline(vehicle))
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.mutedInk)
                        .fixedSize(horizontal: false, vertical: true)

                    GarageMetadataTags(vehicle: vehicle)
                }

                Spacer()

                if case .selector = mode {
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(AppTheme.mutedInk)
                }
            }

            if case let .manager(onSelect, onEdit) = mode {
                ViewThatFits(in: .horizontal) {
                    actionRow(onSelect: onSelect, onEdit: onEdit)
                    VStack(alignment: .leading, spacing: 10) {
                        selectionStatus(onSelect: onSelect)
                        Button(L("Bearbeiten"), action: onEdit)
                            .buttonStyle(.bordered)
                    }
                }
            }
        }
        .padding(.vertical, 14)
    }

    private var rowTitle: some View {
        Text(vehicle.name)
            .font(.headline.weight(.semibold))
            .foregroundStyle(AppTheme.ink)
    }

    @ViewBuilder
    private var activeBadge: some View {
        if isActive {
            GarageTag(title: L("Aktiv"), isHighlighted: true)
        }
    }

    private func actionRow(onSelect: @escaping () -> Void, onEdit: @escaping () -> Void) -> some View {
        HStack(spacing: 12) {
            selectionStatus(onSelect: onSelect)

            Button(L("Bearbeiten"), action: onEdit)
                .buttonStyle(.bordered)
        }
    }

    @ViewBuilder
    private func selectionStatus(onSelect: @escaping () -> Void) -> some View {
        if isActive {
            Text(L("Ausgewählt"))
                .font(.footnote.weight(.semibold))
                .foregroundStyle(AppTheme.petrol)
        } else {
            Button(L("Auswählen"), action: onSelect)
                .buttonStyle(.borderedProminent)
        }
    }
}

private struct GarageMetadataTags: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let vehicle: VehicleProfile

    var body: some View {
        if GarageRowLayout.prefersStackedMetadata(for: dynamicTypeSize) {
            stackedMetadata(singleColumn: true)
        } else {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) {
                    GarageTag(title: vehicle.vehicleKind.title, isHighlighted: false)
                    GarageTag(title: vehicle.country.shortLabel, isHighlighted: false)
                    GarageTag(title: vehicle.licensePlate.fallback(L("Kennzeichen offen")), isHighlighted: false)
                }

                stackedMetadata(singleColumn: false)
            }
        }
    }

    @ViewBuilder
    private func stackedMetadata(singleColumn: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            if singleColumn {
                GarageTag(title: vehicle.vehicleKind.title, isHighlighted: false)
                GarageTag(title: vehicle.country.shortLabel, isHighlighted: false)
            } else {
                HStack(spacing: 8) {
                    GarageTag(title: vehicle.vehicleKind.title, isHighlighted: false)
                    GarageTag(title: vehicle.country.shortLabel, isHighlighted: false)
                }
            }

            GarageTag(title: vehicle.licensePlate.fallback(L("Kennzeichen offen")), isHighlighted: false)
        }
    }
}

private struct GarageDetailSection<Content: View>: View {
    let title: String
    let subtitle: String
    let content: Content

    init(title: String, subtitle: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.subtitle = subtitle
        self.content = content()
    }

    var body: some View {
        AlpineSurface(role: .section) {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.system(size: 22, weight: .semibold, design: .default))
                        .tracking(-0.3)
                        .foregroundStyle(AppTheme.ink)

                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.mutedInk)
                        .fixedSize(horizontal: false, vertical: true)
                }

                content
            }
        }
    }
}

private struct GarageTag: View {
    let title: String
    let isHighlighted: Bool

    var body: some View {
        Text(title)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(isHighlighted ? AppTheme.petrol : AppTheme.mutedInk)
            .lineLimit(1)
            .minimumScaleFactor(0.78)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                isHighlighted ? AppTheme.sand : AppTheme.surfaceRaised,
                in: Capsule()
            )
    }
}

private struct GarageInfoRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(label)
                .font(.footnote.weight(.bold))
                .foregroundStyle(AppTheme.mutedInk)
            Spacer()
            Text(value)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(AppTheme.ink)
                .multilineTextAlignment(.trailing)
        }
    }
}

private func vehicleHeadline(_ vehicle: VehicleProfile) -> String {
    [vehicle.brand, vehicle.model]
        .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        .joined(separator: " ")
        .fallback(L("Camperdaten ergänzen"))
}

private extension String {
    func fallback(_ replacement: String) -> String {
        trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? replacement : self
    }
}
