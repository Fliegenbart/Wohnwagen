import MapKit
import SwiftData
import SwiftUI

private enum LogbookSection: String, CaseIterable, Identifiable {
    case maintenance
    case documents
    case places

    var id: String { rawValue }

    var title: String {
        switch self {
        case .maintenance: L("Wartung")
        case .documents: L("Dokumente")
        case .places: L("Orte")
        }
    }
}

enum CalmSummaryRowLayout {
    static func prefersVertical(for dynamicTypeSize: DynamicTypeSize) -> Bool {
        dynamicTypeSize >= .accessibility1
    }
}

struct LogbookView: View {
    @EnvironmentObject private var activeVehicleStore: ActiveVehicleStore
    @EnvironmentObject private var navigation: AppNavigationState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Query(sort: \VehicleProfile.createdAt) private var vehicles: [VehicleProfile]
    @Query(sort: \MaintenanceEntry.date, order: .reverse) private var maintenanceEntries: [MaintenanceEntry]
    @Query(sort: \DocumentRecord.validUntil) private var documents: [DocumentRecord]
    @Query(sort: \PlaceNote.dateLastUsed, order: .reverse) private var placeNotes: [PlaceNote]
    @Query(sort: \CostEntry.date, order: .reverse) private var costs: [CostEntry]

    @State private var selectedSection: LogbookSection = .maintenance
    @State private var exportFile: ExportFile?
    @State private var maintenanceFormContext: MaintenanceFormContext?
    @State private var documentFormContext: DocumentFormContext?
    @State private var placeFormContext: PlaceFormContext?
    @State private var hasAppeared = false

    var body: some View {
        let vehicle = activeVehicleStore.activeVehicle(in: vehicles)
        let vehicleMaintenance = AppDataLocator.maintenance(for: vehicle, entries: maintenanceEntries)
        let vehicleDocuments = AppDataLocator.documents(for: vehicle, documents: documents)
        let vehiclePlaces = AppDataLocator.places(for: vehicle, places: placeNotes)
        let vehicleCosts = AppDataLocator.costs(for: vehicle, costs: costs)
        let currentOdometerKm = AppDataLocator.currentOdometerKm(maintenance: vehicleMaintenance, costs: vehicleCosts)
        let readinessOpenItems = vehicle.map { _ in
            [
                ReadinessEngine.evaluateLegal(documents: vehicleDocuments).status,
                ReadinessEngine.evaluateMaintenance(entries: vehicleMaintenance, currentOdometerKm: currentOdometerKm).status
            ]
            .filter { $0 != .green }
            .count
        }
        let presentation = LogbookPresentation.make(
            totalDistance: currentOdometerKm ?? 0,
            totalSpend: vehicleMaintenance.compactMap(\.costEUR).reduce(0, +),
            readinessOpenItems: readinessOpenItems
        )

        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                FeatureHeader(
                    eyebrow: L("Dein Reiseverlauf"),
                    title: L("Dein Logbuch."),
                    subtitle: L("Wartung, Dokumente und gemerkte Orte für deinen aktiven Camper.")
                )
                .opacity(hasAppeared ? 1 : 0.01)
                .offset(y: hasAppeared ? 0 : 10)

                summaryBlock(
                    stats: presentation.stats,
                    title: L("Überblick"),
                    subtitle: vehicle == nil
                        ? L("Sobald du einen Camper auswählst, siehst du hier den Stand deines Bordbuchs.")
                        : L("Alles Wichtige für %@ auf einen Blick.", vehicle?.name ?? L("Dein Camper"))
                )

                AlpineSurface(role: .section) {
                    Picker(L("Bereich"), selection: $selectedSection) {
                        ForEach(LogbookSection.allCases) { section in
                            Text(section.title).tag(section)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                switch selectedSection {
                case .maintenance:
                    logbookSection(title: L("Wartung"), subtitle: L("Einträge, Kosten und was als Nächstes ansteht.")) {
                        VStack(alignment: .leading, spacing: 12) {
                            if vehicle != nil {
                                Button(L("Wartung eintragen")) {
                                    maintenanceFormContext = MaintenanceFormContext(entry: nil)
                                }
                                .buttonStyle(.borderedProminent)
                            }

                            if vehicleMaintenance.isEmpty {
                                Text(L("Noch keine Wartung eingetragen — sobald du den ersten Service festhaltst, baut sich die Historie von selbst auf."))
                                    .foregroundStyle(AppTheme.mutedInk)
                            } else {
                                ForEach(vehicleMaintenance) { entry in
                                    Button {
                                        maintenanceFormContext = MaintenanceFormContext(entry: entry)
                                    } label: {
                                        MaintenanceRow(entry: entry)
                                    }
                                    .buttonStyle(.plain)

                                    if entry.id != vehicleMaintenance.last?.id {
                                        Divider()
                                    }
                                }
                            }
                        }
                    }

                case .documents:
                    logbookSection(title: L("Dokumente & Fristen"), subtitle: L("Nachweise und Fristen für deinen Camper — mit Erinnerung, wenn’s soweit ist.")) {
                        VStack(alignment: .leading, spacing: 12) {
                            if vehicle != nil {
                                Button(L("Neues Dokument")) {
                                    documentFormContext = DocumentFormContext(document: nil)
                                }
                                .buttonStyle(.borderedProminent)
                            }

                            Text(L("Die Fristen sind deine persönlichen Erinnerungen. Im Zweifel gelten natürlich immer die offiziellen Vorgaben."))
                                .font(.footnote)
                                .foregroundStyle(AppTheme.mutedInk)

                            if vehicleDocuments.isEmpty {
                                Text(L("Noch keine Dokumente oder Fristen hinterlegt."))
                                    .foregroundStyle(AppTheme.mutedInk)
                            } else {
                                ForEach(vehicleDocuments) { document in
                                    Button {
                                        documentFormContext = DocumentFormContext(document: document)
                                    } label: {
                                        DocumentRow(document: document)
                                    }
                                    .buttonStyle(.plain)

                                    if document.id != vehicleDocuments.last?.id {
                                        Divider()
                                    }
                                }
                            }
                        }
                    }

                case .places:
                    logbookSection(title: L("Deine Lieblingsplätze"), subtitle: L("Stellplätze, Wasserstellen und andere Entdeckungen.")) {
                        VStack(alignment: .leading, spacing: 12) {
                            if vehicle != nil {
                                Button(L("Ort merken")) {
                                    placeFormContext = PlaceFormContext(place: nil)
                                }
                                .buttonStyle(.borderedProminent)
                            }

                            if vehiclePlaces.isEmpty {
                                ContentUnavailableView(
                                    L("Noch keine Orte gespeichert"),
                                    systemImage: "map",
                                    description: Text(L("Halt hier fest, was du entdeckt hast — für das nächste Mal."))
                                )
                            } else {
                                Map(initialPosition: .region(region(for: vehiclePlaces))) {
                                    ForEach(vehiclePlaces) { place in
                                        Marker(place.title, coordinate: CLLocationCoordinate2D(latitude: place.latitude, longitude: place.longitude))
                                    }
                                }
                                .frame(height: 220)
                                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

                                ForEach(vehiclePlaces) { place in
                                    Button {
                                        placeFormContext = PlaceFormContext(place: place)
                                    } label: {
                                        PlaceRow(place: place)
                                    }
                                    .buttonStyle(.plain)

                                    if place.id != vehiclePlaces.last?.id {
                                        Divider()
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }

        .sheet(item: $maintenanceFormContext) { context in
            if let vehicle {
                MaintenanceEntryFormView(vehicle: vehicle, existingEntry: context.entry)
            }
        }
        .sheet(item: $documentFormContext) { context in
            if let vehicle {
                DocumentRecordFormView(vehicle: vehicle, existingDocument: context.document)
            }
        }
        .sheet(item: $placeFormContext) { context in
            if let vehicle {
                PlaceNoteFormView(vehicle: vehicle, existingPlace: context.place)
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
        .onAppear {
            handlePendingRoute()
        }
        .onChange(of: navigation.pendingRoute) { _, _ in
            handlePendingRoute()
        }
    }

    private func logbookSection<Content: View>(title: String, subtitle: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.system(size: 22, weight: .semibold, design: .default))
                    .tracking(-0.3)
                    .foregroundStyle(AppTheme.ink)
                Text(subtitle)
                    .font(.callout)
                    .foregroundStyle(AppTheme.mutedInk)
            }
            AlpineSurface(role: .section) {
                content()
            }
        }
        .opacity(hasAppeared ? 1 : 0.01)
        .offset(y: hasAppeared ? 0 : 18)
    }

    private func summaryBlock(stats: [SummaryStat], title: String, subtitle: String) -> some View {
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

                ForEach(Array(stats.enumerated()), id: \.element.id) { index, stat in
                    summaryStatRow(stat)

                    if index < stats.count - 1 {
                        Divider()
                    }
                }
            }
        }
        .opacity(hasAppeared ? 1 : 0.01)
        .offset(y: hasAppeared ? 0 : 14)
    }

    @ViewBuilder
    private func summaryStatRow(_ stat: SummaryStat) -> some View {
        if CalmSummaryRowLayout.prefersVertical(for: dynamicTypeSize) {
            summaryStatRowVertical(stat)
        } else {
            ViewThatFits(in: .horizontal) {
                summaryStatRowHorizontal(stat)
                summaryStatRowVertical(stat)
            }
        }
    }

    private func summaryStatRowHorizontal(_ stat: SummaryStat) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(stat.title)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(AppTheme.mutedInk)

            Spacer(minLength: 12)

            Text(stat.value)
                .font(.headline.weight(.semibold))
                .foregroundStyle(AppTheme.ink)
                .multilineTextAlignment(.trailing)
        }
    }

    private func summaryStatRowVertical(_ stat: SummaryStat) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(stat.title)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(AppTheme.mutedInk)
            Text(stat.value)
                .font(.headline.weight(.semibold))
                .foregroundStyle(AppTheme.ink)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func region(for places: [PlaceNote]) -> MKCoordinateRegion {
        guard let first = places.first else {
            return MKCoordinateRegion(
                center: CLLocationCoordinate2D(latitude: 47.8, longitude: 10.2),
                span: MKCoordinateSpan(latitudeDelta: 2, longitudeDelta: 2)
            )
        }
        return MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: first.latitude, longitude: first.longitude),
            span: MKCoordinateSpan(latitudeDelta: 0.6, longitudeDelta: 0.6)
        )
    }

    private func handlePendingRoute() {
        guard case let .logbook(route)? = navigation.pendingRoute else { return }
        switch route {
        case .maintenance:
            selectedSection = .maintenance
        case .documents:
            selectedSection = .documents
        case .places:
            selectedSection = .places
        }
        navigation.clearPendingRoute()
    }
}

private struct MaintenanceRow: View {
    let entry: MaintenanceEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(entry.title)
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(AppTheme.ink)
                Spacer()
                Text(entry.date.shortDateString())
                    .font(.caption.weight(.medium))
                    .foregroundStyle(AppTheme.mutedInk)
            }

            HStack(spacing: 8) {
                Text(entry.category.title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.accent)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(AppTheme.accent.opacity(0.10), in: Capsule())

                if let cost = entry.costEUR {
                    Text(cost.euroString)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.ink)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.white.opacity(0.64), in: Capsule())
                }
            }

            if let dueDate = entry.nextDueDate {
                Label(L("Wann steht’s wieder an?: %@", dueDate.shortDateString()), systemImage: "calendar.badge.clock")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(AppTheme.mutedInk)
            }

            if !entry.notes.isEmpty {
                Text(entry.notes)
                    .font(.footnote)
                    .foregroundStyle(AppTheme.ink)
            }

            Label(L("Bearbeiten"), systemImage: "square.and.pencil")
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.mutedInk)
        }
        .padding(.vertical, 4)
    }
}

private struct DocumentRow: View {
    let document: DocumentRecord

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(document.title)
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(AppTheme.ink)
                Spacer()
                if let validUntil = document.validUntil {
                    Text(validUntil.shortDateString())
                        .font(.caption.weight(.bold))
                        .foregroundStyle(statusColor)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(statusColor.opacity(0.12), in: Capsule())
                }
            }

            Text(document.sourceLabel)
                .font(.caption)
                .foregroundStyle(AppTheme.mutedInk)

            if !document.notes.isEmpty {
                Text(document.notes)
                    .font(.footnote)
                    .foregroundStyle(AppTheme.ink)
            }

            Label(L("Bearbeiten"), systemImage: "square.and.pencil")
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.mutedInk)
        }
        .padding(.vertical, 4)
    }

    private var statusColor: Color {
        guard let validUntil = document.validUntil else { return AppTheme.mutedInk }
        if Calendar.current.compare(validUntil, to: .now, toGranularity: .day) == .orderedAscending {
            return AppTheme.red
        }
        if let thirtyDaysOut = Calendar.current.date(byAdding: .day, value: 30, to: .now), validUntil < thirtyDaysOut {
            return AppTheme.yellow
        }
        return AppTheme.green
    }
}

private struct PlaceRow: View {
    let place: PlaceNote

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(place.title)
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(AppTheme.ink)
                    Text(place.type.title)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.accent)
                }
                Spacer()
                if let rating = place.personalRating {
                    Text("\(rating) / 5")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(AppTheme.ink)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.white.opacity(0.64), in: Capsule())
                }
            }

            if !place.notes.isEmpty {
                Text(place.notes)
                    .font(.footnote)
                    .foregroundStyle(AppTheme.ink)
            }

            if let lastUsed = place.dateLastUsed {
                Text(L("Zuletzt dort: %@", lastUsed.shortDateString()))
                    .font(.caption)
                    .foregroundStyle(AppTheme.mutedInk)
            }

            Label(L("Bearbeiten"), systemImage: "square.and.pencil")
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.mutedInk)
        }
        .padding(.vertical, 4)
    }
}

private struct MaintenanceFormContext: Identifiable {
    let id = UUID()
    let entry: MaintenanceEntry?
}

private struct DocumentFormContext: Identifiable {
    let id = UUID()
    let document: DocumentRecord?
}

private struct PlaceFormContext: Identifiable {
    let id = UUID()
    let place: PlaceNote?
}

private struct MaintenanceDraft {
    var date: Date
    var category: MaintenanceCategory
    var title: String
    var hasOdometer: Bool
    var odometerKm: Double
    var hasCost: Bool
    var costEUR: Double
    var notes: String
    var hasNextDueDate: Bool
    var nextDueDate: Date
    var hasNextDueKm: Bool
    var nextDueOdometerKm: Double
    var attachmentPath: String?

    init(entry: MaintenanceEntry?) {
        date = entry?.date ?? .now
        category = entry?.category ?? .inspection
        title = entry?.title ?? ""
        hasOdometer = entry?.odometerKm != nil
        odometerKm = entry?.odometerKm ?? 0
        hasCost = entry?.costEUR != nil
        costEUR = entry?.costEUR ?? 0
        notes = entry?.notes ?? ""
        hasNextDueDate = entry?.nextDueDate != nil
        nextDueDate = entry?.nextDueDate ?? .now
        hasNextDueKm = entry?.nextDueOdometerKm != nil
        nextDueOdometerKm = entry?.nextDueOdometerKm ?? 0
        attachmentPath = entry?.attachmentPath
    }

    var canSave: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        (!hasOdometer || (0...10000000).contains(odometerKm)) &&
        (!hasNextDueKm || (1...10000000).contains(nextDueOdometerKm)) &&
        (!hasCost || costEUR >= 0)
    }
}

private struct DocumentDraft {
    var country: CountryPreset
    var category: DocumentCategory
    var title: String
    var hasValidUntil: Bool
    var validUntil: Date
    var remind90Days: Bool
    var remind30Days: Bool
    var remind7Days: Bool
    var sourceLabel: String
    var notes: String
    var isStatusRelevant: Bool
    var isBlockingWhenExpired: Bool
    var attachmentPath: String?

    init(document: DocumentRecord?) {
        country = document?.country ?? .de
        category = document?.category ?? .registration
        title = document?.title ?? ""
        hasValidUntil = document?.validUntil != nil
        validUntil = document?.validUntil ?? .now
        remind90Days = document?.remind90Days ?? true
        remind30Days = document?.remind30Days ?? true
        remind7Days = document?.remind7Days ?? true
        sourceLabel = document?.sourceLabel ?? ""
        notes = document?.notes ?? ""
        isStatusRelevant = document?.isStatusRelevant ?? true
        isBlockingWhenExpired = document?.isBlockingWhenExpired ?? true
        attachmentPath = document?.attachmentPath
    }

    var canSave: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}

struct PlaceDraft {
    var title: String
    var latitude: Double?
    var longitude: Double?
    var type: PlaceType
    var personalRating: Int?
    var notes: String
    var costEUR: Double?
    var dateLastUsed: Date?
    var attachmentPath: String?

    init(place: PlaceNote?) {
        title = place?.title ?? ""
        latitude = place?.latitude
        longitude = place?.longitude
        type = place?.type ?? .stopover
        personalRating = place?.personalRating
        notes = place?.notes ?? ""
        costEUR = place?.costEUR
        dateLastUsed = place?.dateLastUsed
        attachmentPath = place?.attachmentPath
    }

    var canSave: Bool {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let latitude, let longitude else { return false }
        return !trimmedTitle.isEmpty
            && (-90...90).contains(latitude)
            && (-180...180).contains(longitude)
    }

    var normalizedRating: Int? {
        guard let personalRating else { return nil }
        guard personalRating >= 1 else { return nil }
        return min(personalRating, 5)
    }
}

private struct MaintenanceEntryFormView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let vehicle: VehicleProfile
    let existingEntry: MaintenanceEntry?
    @State private var attachmentCommitted = false
    @State private var initialPath: String?
    private let attachmentStore = AttachmentStore()

    @State private var draft: MaintenanceDraft
    @State private var saveFailed = false
    @State private var showDeleteConfirmation = false

    init(vehicle: VehicleProfile, existingEntry: MaintenanceEntry?) {
        self.vehicle = vehicle
        self.existingEntry = existingEntry
        _initialPath = State(initialValue: existingEntry?.attachmentPath)
        _draft = State(initialValue: MaintenanceDraft(entry: existingEntry))
    }

    var body: some View {
        NavigationStack {
            RoadSheetScaffold(
                eyebrow: L("Logbuch"),
                title: existingEntry == nil ? L("Wartung eintragen") : L("Wartung anpassen"),
                subtitle: SheetCopy.maintenanceEntrySubtitle,
                systemImage: "wrench.adjustable.fill"
            ) {
                Form {
                    Section {
                        DatePicker(L("Datum"), selection: $draft.date, displayedComponents: .date)
                        Picker(L("Kategorie"), selection: $draft.category) {
                            ForEach(MaintenanceCategory.allCases) { category in
                                Text(category.title).tag(category)
                            }
                        }
                        TextField(L("Titel"), text: $draft.title)
                    } header: {
                        Text(L("Eintrag"))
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

                        Toggle(L("Kosten speichern"), isOn: $draft.hasCost.animation())
                        if draft.hasCost {
                            MeasurementRow(L("Kosten in €")) {
                                TextField("—", value: $draft.costEUR, format: .number.grouping(.never))
                                    .keyboardType(.decimalPad).multilineTextAlignment(.trailing)
                                    .accessibilityLabel(L("Kosten in €")).frame(minWidth: 76)
                            }
                        }
                    }

                    Section(L("Wann steht’s wieder an?")) {
                        Toggle(L("Nächstes Datum speichern"), isOn: $draft.hasNextDueDate.animation())
                        if draft.hasNextDueDate {
                            DatePicker(L("Nächstes Datum"), selection: $draft.nextDueDate, displayedComponents: .date)
                        }

                        Toggle(L("Nächsten Kilometerstand speichern"), isOn: $draft.hasNextDueKm.animation())
                        if draft.hasNextDueKm {
                            MeasurementRow(L("Nächster Kilometerstand")) {
                                TextField("—", value: $draft.nextDueOdometerKm, format: .number.grouping(.never))
                                    .keyboardType(.decimalPad).multilineTextAlignment(.trailing)
                                    .accessibilityLabel(L("Nächster Kilometerstand")).frame(minWidth: 76)
                            }
                        }
                    }

                    Section(L("Notizen")) {
                        TextEditor(text: $draft.notes)
                            .frame(minHeight: 120)
                    }

                    AttachmentSection(
                        storedPath: $draft.attachmentPath,
                        helperText: L("Hier kannst du Fotos oder Belege zu diesem Eintrag lokal auf dem iPhone ablegen.")
                    )

                    if existingEntry != nil {
                        Section {
                            Button(role: .destructive) {
                                showDeleteConfirmation = true
                            } label: {
                                Label(L("Wartung löschen"), systemImage: "trash")
                            }
                        } footer: {
                            Text(L("Nur löschen, wenn der Eintrag wirklich weg soll."))
                        }
                    }
                }
            }
            .navigationTitle(existingEntry == nil ? L("Wartung eintragen") : L("Wartung bearbeiten"))
            .navigationBarTitleDisplayMode(.inline)
            .onDisappear {
                if !attachmentCommitted && draft.attachmentPath != initialPath {
                    try? attachmentStore.deleteAttachment(at: draft.attachmentPath)
                }
            }
            .alert(L("Speichern fehlgeschlagen"), isPresented: $saveFailed) { Button("OK") {} }
            .alert(L("Wartung wirklich entfernen?"), isPresented: $showDeleteConfirmation) {
                Button(L("Entfernen"), role: .destructive) {
                    deleteEntry()
                }
                Button(L("Abbrechen"), role: .cancel) {}
            } message: {
                Text(L("Der Eintrag verschwindet aus deinem Logbuch."))
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("Abbrechen")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(existingEntry == nil ? L("Speichern") : L("Fertig")) {
                        saveEntry()
                    }
                    .disabled(!draft.canSave)
                }
            }
        }
    }

    private func saveEntry() {
        let oldPath = existingEntry?.attachmentPath
        guard draft.canSave else { return }

        if let existingEntry {
            existingEntry.date = draft.date
            existingEntry.category = draft.category
            existingEntry.title = draft.title
            existingEntry.odometerKm = draft.hasOdometer ? draft.odometerKm : nil
            existingEntry.costEUR = draft.hasCost ? draft.costEUR : nil
            existingEntry.notes = draft.notes
            existingEntry.nextDueDate = draft.hasNextDueDate ? draft.nextDueDate : nil
            existingEntry.nextDueOdometerKm = draft.hasNextDueKm ? draft.nextDueOdometerKm : nil
            existingEntry.attachmentPath = draft.attachmentPath
        } else {
            let entry = MaintenanceEntry(
                vehicleID: vehicle.id,
                date: draft.date,
                odometerKm: draft.hasOdometer ? draft.odometerKm : nil,
                category: draft.category,
                title: draft.title,
                costEUR: draft.hasCost ? draft.costEUR : nil,
                notes: draft.notes,
                nextDueDate: draft.hasNextDueDate ? draft.nextDueDate : nil,
                nextDueOdometerKm: draft.hasNextDueKm ? draft.nextDueOdometerKm : nil,
                attachmentPath: draft.attachmentPath
            )
            modelContext.insert(entry)
            vehicle.maintenanceEntries.append(entry)
        }

        vehicle.updatedAt = .now
        do { try modelContext.save() } catch {
            modelContext.rollback()
            saveFailed = true
            return
        }
        attachmentCommitted = true
        if oldPath != draft.attachmentPath { try? attachmentStore.deleteAttachment(at: oldPath) }
        dismiss()
    }

    private func deleteEntry() {
        guard let existingEntry else { return }
        let oldPath = existingEntry.attachmentPath
        vehicle.maintenanceEntries.removeAll { $0.id == existingEntry.id }
        vehicle.updatedAt = .now
        modelContext.delete(existingEntry)
        do { try modelContext.save() } catch {
            modelContext.rollback()
            saveFailed = true
            return
        }
        try? attachmentStore.deleteAttachment(at: oldPath)
        dismiss()
    }
}

private struct DocumentRecordFormView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let vehicle: VehicleProfile
    let existingDocument: DocumentRecord?
    @State private var attachmentCommitted = false
    @State private var initialPath: String?
    private let attachmentStore = AttachmentStore()

    @State private var draft: DocumentDraft
    @State private var saveFailed = false
    @State private var showDeleteConfirmation = false

    init(vehicle: VehicleProfile, existingDocument: DocumentRecord?) {
        self.vehicle = vehicle
        self.existingDocument = existingDocument
        _initialPath = State(initialValue: existingDocument?.attachmentPath)
        var draft = DocumentDraft(document: existingDocument)
        if existingDocument == nil { draft.country = vehicle.country }
        _draft = State(initialValue: draft)
    }

    var body: some View {
        NavigationStack {
            RoadSheetScaffold(
                eyebrow: L("Logbuch"),
                title: existingDocument == nil ? L("Neues Dokument") : L("Dokument anpassen"),
                subtitle: SheetCopy.documentSubtitle,
                systemImage: "doc.text.fill"
            ) {
                Form {
                    Section {
                        TextField(L("Titel"), text: $draft.title)
                        Picker(L("Kategorie"), selection: $draft.category) {
                            ForEach(DocumentCategory.allCases) { category in
                                Text(category.title).tag(category)
                            }
                        }
                        Picker(L("Zulassungsland"), selection: $draft.country) {
                            ForEach(CountryPreset.allCases) { country in
                                Text(country.title).tag(country)
                            }
                        }
                    } header: {
                        Text(L("Dokument"))
                    }

                    Section(L("Gültig bis")) {
                        Toggle(L("Gültig-bis-Datum speichern"), isOn: $draft.hasValidUntil.animation())
                        if draft.hasValidUntil {
                            DatePicker(L("Gültig bis"), selection: $draft.validUntil, displayedComponents: .date)
                        }

                        Toggle(L("Im Status berücksichtigen"), isOn: $draft.isStatusRelevant)
                        Toggle(L("Bei Ablauf als kritisch markieren"), isOn: $draft.isBlockingWhenExpired)
                    }

                    Section(L("Erinnerungen")) {
                        Toggle(L("90 Tage vorher"), isOn: $draft.remind90Days)
                        Toggle(L("30 Tage vorher"), isOn: $draft.remind30Days)
                        Toggle(L("7 Tage vorher"), isOn: $draft.remind7Days)
                    }

                    Section(L("Quelle & Notizen")) {
                        TextField(L("Quelle oder Hinweis"), text: $draft.sourceLabel)
                        TextEditor(text: $draft.notes)
                            .frame(minHeight: 120)
                    }

                    AttachmentSection(
                        storedPath: $draft.attachmentPath,
                        helperText: L("Hier kannst du einen Nachweis, ein PDF oder ein Foto lokal hinterlegen.")
                    )

                    if existingDocument != nil {
                        Section {
                            Button(role: .destructive) {
                                showDeleteConfirmation = true
                            } label: {
                                Label(L("Dokument löschen"), systemImage: "trash")
                            }
                        } footer: {
                            Text(L("Frist und Nachweis werden entfernt."))
                        }
                    }
                }
            }
            .navigationTitle(existingDocument == nil ? L("Neues Dokument") : L("Dokument bearbeiten"))
            .navigationBarTitleDisplayMode(.inline)
            .onDisappear {
                if !attachmentCommitted && draft.attachmentPath != initialPath {
                    try? attachmentStore.deleteAttachment(at: draft.attachmentPath)
                }
            }
            .alert(L("Speichern fehlgeschlagen"), isPresented: $saveFailed) { Button("OK") {} }
            .alert(L("Dokument wirklich entfernen?"), isPresented: $showDeleteConfirmation) {
                Button(L("Entfernen"), role: .destructive) {
                    deleteDocument()
                }
                Button(L("Abbrechen"), role: .cancel) {}
            } message: {
                Text(L("Das Dokument verschwindet aus deinem Status und den Erinnerungen."))
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("Abbrechen")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(existingDocument == nil ? L("Speichern") : L("Fertig")) {
                        saveDocument()
                    }
                    .disabled(!draft.canSave)
                }
            }
        }
    }

    private func saveDocument() {
        let oldPath = existingDocument?.attachmentPath
        guard draft.canSave else { return }

        if let existingDocument {
            existingDocument.country = draft.country
            existingDocument.category = draft.category
            existingDocument.title = draft.title
            existingDocument.validUntil = draft.hasValidUntil ? draft.validUntil : nil
            existingDocument.remind90Days = draft.remind90Days
            existingDocument.remind30Days = draft.remind30Days
            existingDocument.remind7Days = draft.remind7Days
            existingDocument.sourceLabel = draft.sourceLabel
            existingDocument.notes = draft.notes
            existingDocument.isStatusRelevant = draft.isStatusRelevant
            existingDocument.isBlockingWhenExpired = draft.isBlockingWhenExpired
            existingDocument.attachmentPath = draft.attachmentPath
        } else {
            let document = DocumentRecord(
                vehicleID: vehicle.id,
                country: draft.country,
                category: draft.category,
                title: draft.title,
                validUntil: draft.hasValidUntil ? draft.validUntil : nil,
                remind90Days: draft.remind90Days,
                remind30Days: draft.remind30Days,
                remind7Days: draft.remind7Days,
                sourceLabel: draft.sourceLabel,
                notes: draft.notes,
                attachmentPath: draft.attachmentPath,
                isStatusRelevant: draft.isStatusRelevant,
                isBlockingWhenExpired: draft.isBlockingWhenExpired
            )
            modelContext.insert(document)
            vehicle.documents.append(document)
        }

        vehicle.updatedAt = .now
        do { try modelContext.save() } catch {
            modelContext.rollback()
            saveFailed = true
            return
        }
        attachmentCommitted = true
        if oldPath != draft.attachmentPath { try? attachmentStore.deleteAttachment(at: oldPath) }


        dismiss()
    }

    private func deleteDocument() {
        guard let existingDocument else { return }
        let oldPath = existingDocument.attachmentPath
        vehicle.documents.removeAll { $0.id == existingDocument.id }
        vehicle.updatedAt = .now
        modelContext.delete(existingDocument)
        do { try modelContext.save() } catch {
            modelContext.rollback()
            saveFailed = true
            return
        }
        try? attachmentStore.deleteAttachment(at: oldPath)


        dismiss()
    }
}

private struct PlaceNoteFormView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let vehicle: VehicleProfile
    let existingPlace: PlaceNote?
    @State private var attachmentCommitted = false
    @State private var initialPath: String?
    private let attachmentStore = AttachmentStore()

    @State private var draft: PlaceDraft
    @State private var saveFailed = false
    @State private var showDeleteConfirmation = false

    init(vehicle: VehicleProfile, existingPlace: PlaceNote?) {
        self.vehicle = vehicle
        self.existingPlace = existingPlace
        _initialPath = State(initialValue: existingPlace?.attachmentPath)
        _draft = State(initialValue: PlaceDraft(place: existingPlace))
    }

    var body: some View {
        NavigationStack {
            RoadSheetScaffold(
                eyebrow: L("Logbuch"),
                title: existingPlace == nil ? L("Ort merken") : L("Ort anpassen"),
                subtitle: SheetCopy.placeSubtitle,
                systemImage: "mappin.and.ellipse"
            ) {
                Form {
                    Section {
                        TextField(L("Wie heißt der Ort?"), text: $draft.title)
                        Picker(L("Art"), selection: $draft.type) {
                            ForEach(PlaceType.allCases) { type in
                                Text(type.title).tag(type)
                            }
                        }
                    } header: {
                        Text(L("Ort"))
                    } footer: {
                        Text(L("Stellplatz, Entsorgung, Wasserstelle — oder einfach ein schöner Fleck."))
                    }

                    Section(L("Koordinaten")) {
                        MeasurementRow(L("Breitengrad")) {
                            TextField("—", value: $draft.latitude, format: .number.grouping(.never).precision(.fractionLength(0...7)))
                                .keyboardType(.numbersAndPunctuation).multilineTextAlignment(.trailing)
                                .accessibilityLabel(L("Breitengrad")).frame(minWidth: 76)
                        }
                        MeasurementRow(L("Längengrad")) {
                            TextField("—", value: $draft.longitude, format: .number.grouping(.never).precision(.fractionLength(0...7)))
                                .keyboardType(.numbersAndPunctuation).multilineTextAlignment(.trailing)
                                .accessibilityLabel(L("Längengrad")).frame(minWidth: 76)
                        }
                        Text(L("Einfach aus Apple Maps oder Google Maps kopieren — das reicht."))
                            .font(.footnote)
                            .foregroundStyle(AppTheme.mutedInk)
                    }

                    Section(L("Deine Notizen")) {
                        TextEditor(text: $draft.notes)
                            .frame(minHeight: 120)
                    }

                    AttachmentSection(
                        storedPath: $draft.attachmentPath,
                        helperText: L("Hier kannst du Fotos oder einen Beleg für diesen Ort hinterlegen.")
                    )

                    Section(L("Noch ein paar Details")) {
                        Toggle(L("Bewertung speichern"), isOn: hasRatingBinding)
                        if draft.personalRating != nil {
                            Stepper(L("Deine Bewertung: %@ von 5", draft.normalizedRating ?? 4), value: ratingBinding, in: 1...5)
                        }

                        Toggle(L("Kosten speichern"), isOn: hasCostBinding)
                        if draft.costEUR != nil {
                            MeasurementRow(L("Kosten in €")) {
                                TextField("—", value: costBinding, format: .number.grouping(.never))
                                    .keyboardType(.decimalPad).multilineTextAlignment(.trailing)
                                    .accessibilityLabel(L("Kosten in €")).frame(minWidth: 76)
                            }
                        }

                        Toggle(L("Zuletzt genutzt speichern"), isOn: hasLastUsedBinding)
                        if draft.dateLastUsed != nil {
                            DatePicker(L("Zuletzt genutzt"), selection: lastUsedBinding, displayedComponents: .date)
                        }
                    }

                    if existingPlace != nil {
                        Section {
                            Button(role: .destructive) {
                                showDeleteConfirmation = true
                            } label: {
                                Label(L("Ort löschen"), systemImage: "trash")
                            }
                        } footer: {
                            Text(L("Notiz und Kartenpin werden entfernt."))
                        }
                    }
                }
            }
            .navigationTitle(existingPlace == nil ? L("Ort merken") : L("Ort bearbeiten"))
            .navigationBarTitleDisplayMode(.inline)
            .onDisappear {
                if !attachmentCommitted && draft.attachmentPath != initialPath {
                    try? attachmentStore.deleteAttachment(at: draft.attachmentPath)
                }
            }
            .alert(L("Speichern fehlgeschlagen"), isPresented: $saveFailed) { Button("OK") {} }
            .alert(L("Ort wirklich entfernen?"), isPresented: $showDeleteConfirmation) {
                Button(L("Entfernen"), role: .destructive) {
                    deletePlace()
                }
                Button(L("Abbrechen"), role: .cancel) {}
            } message: {
                Text(L("Der Ort verschwindet aus deinem Logbuch und von der Karte."))
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("Abbrechen")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(existingPlace == nil ? L("Speichern") : L("Fertig")) {
                        savePlace()
                    }
                    .disabled(!draft.canSave)
                }
            }
        }
    }

    private var hasRatingBinding: Binding<Bool> {
        Binding(
            get: { draft.personalRating != nil },
            set: { newValue in
                draft.personalRating = newValue ? (draft.normalizedRating ?? 4) : nil
            }
        )
    }

    private var ratingBinding: Binding<Int> {
        Binding(
            get: { draft.normalizedRating ?? 4 },
            set: { draft.personalRating = $0 }
        )
    }

    private var hasCostBinding: Binding<Bool> {
        Binding(
            get: { draft.costEUR != nil },
            set: { newValue in
                draft.costEUR = newValue ? max(draft.costEUR ?? 0, 0) : nil
            }
        )
    }

    private var costBinding: Binding<Double> {
        Binding(
            get: { draft.costEUR ?? 0 },
            set: { draft.costEUR = $0 }
        )
    }

    private var hasLastUsedBinding: Binding<Bool> {
        Binding(
            get: { draft.dateLastUsed != nil },
            set: { newValue in
                draft.dateLastUsed = newValue ? (draft.dateLastUsed ?? .now) : nil
            }
        )
    }

    private var lastUsedBinding: Binding<Date> {
        Binding(
            get: { draft.dateLastUsed ?? .now },
            set: { draft.dateLastUsed = $0 }
        )
    }

    private func savePlace() {
        guard let latitude = draft.latitude, let longitude = draft.longitude else { return }
        let oldPath = existingPlace?.attachmentPath
        guard draft.canSave else { return }

        if let existingPlace {
            existingPlace.title = draft.title.trimmingCharacters(in: .whitespacesAndNewlines)
            existingPlace.latitude = latitude
            existingPlace.longitude = longitude
            existingPlace.type = draft.type
            existingPlace.personalRating = draft.normalizedRating
            existingPlace.notes = draft.notes
            existingPlace.costEUR = draft.costEUR
            existingPlace.dateLastUsed = draft.dateLastUsed
            existingPlace.attachmentPath = draft.attachmentPath
        } else {
            let place = PlaceNote(
                vehicleID: vehicle.id,
                title: draft.title.trimmingCharacters(in: .whitespacesAndNewlines),
                latitude: latitude,
                longitude: longitude,
                type: draft.type,
                personalRating: draft.normalizedRating,
                notes: draft.notes,
                costEUR: draft.costEUR,
                dateLastUsed: draft.dateLastUsed,
                attachmentPath: draft.attachmentPath
            )
            modelContext.insert(place)
            vehicle.places.append(place)
        }

        vehicle.updatedAt = .now
        do { try modelContext.save() } catch {
            modelContext.rollback()
            saveFailed = true
            return
        }
        attachmentCommitted = true
        if oldPath != draft.attachmentPath { try? attachmentStore.deleteAttachment(at: oldPath) }
        dismiss()
    }

    private func deletePlace() {
        guard let existingPlace else { return }
        let oldPath = existingPlace.attachmentPath
        vehicle.places.removeAll { $0.id == existingPlace.id }
        vehicle.updatedAt = .now
        modelContext.delete(existingPlace)
        do { try modelContext.save() } catch {
            modelContext.rollback()
            saveFailed = true
            return
        }
        try? attachmentStore.deleteAttachment(at: oldPath)
        dismiss()
    }
}

#Preview {
    NavigationStack {
        LogbookView()
            .environmentObject(AppNavigationState())
            .environmentObject(ActiveVehicleStore())
    }
    .modelContainer(PreviewStore.container)
}
