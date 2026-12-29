import SwiftData
import SwiftUI

struct ChecklistsView: View {
    @EnvironmentObject private var activeVehicleStore: ActiveVehicleStore
    @EnvironmentObject private var navigation: AppNavigationState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \VehicleProfile.createdAt) private var vehicles: [VehicleProfile]
    @Query(sort: \Trip.startDate) private var trips: [Trip]
    @Query(sort: \ChecklistRun.updatedAt, order: .reverse) private var checklists: [ChecklistRun]
    @Query(sort: \ChecklistItemRecord.sortOrder) private var items: [ChecklistItemRecord]
    @State private var selectedChecklistID: UUID?
    @State private var checklistItemFormContext: ChecklistItemFormContext?
    @State private var checklistToDelete: ChecklistRun?
    @State private var errorMessage: String?
    @State private var confirmReset = false
    @State private var hasAppeared = false

    var body: some View {
        let vehicle = activeVehicleStore.activeVehicle(in: vehicles)
        let trip = AppDataLocator.activeTrip(for: vehicle, trips: trips)
        let vehicleChecklists = AppDataLocator.checklists(for: vehicle, checklists: checklists)
            .filter { $0.tripID == trip?.id }
            .sorted { $0.isPinned && !$1.isPinned }
        let selectedChecklist = vehicleChecklists.first(where: { $0.id == selectedChecklistID }) ?? vehicleChecklists.first
        let selectedItems = AppDataLocator.checklistItems(for: selectedChecklist, items: items)
        let workflowSections = ChecklistWorkflowSections.make(items: selectedItems)
        let requiredItems = selectedItems.filter { $0.isRequired || ($0.contributesToReadiness && selectedChecklist?.mode == .departure) }
        let completedRequired = requiredItems.filter(\.isCompleted).count
        let nextRequiredItem = requiredItems.first(where: { !$0.isCompleted })
        let progress = requiredItems.isEmpty
            ? ((selectedChecklist?.state == .complete) ? 1 : 0)
            : Double(completedRequired) / Double(requiredItems.count)
        let presentation = ChecklistPresentation.make(
            title: selectedChecklist?.title ?? L("Checklisten"),
            state: selectedChecklist?.state ?? .notStarted,
            completedRequired: completedRequired,
            requiredCount: requiredItems.count,
            nextRequiredTitle: nextRequiredItem?.title
        )
        let heroStatus = selectedChecklist.map(status(for:)) ?? .yellow

        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                FeatureHeader(
                    eyebrow: L("Aktiver Ablauf"),
                    title: L("Checklisten"),
                    subtitle: vehicleChecklists.isEmpty
                        ? L("Starte einen Modus und arbeite die Punkte ruhig nacheinander ab.")
                        : L("Wähle einen Modus und hake die offenen Pflichtpunkte nacheinander ab.")
                )
                .opacity(hasAppeared ? 1 : 0.01)
                .offset(y: hasAppeared ? 0 : 10)

                if vehicleChecklists.isEmpty {
                    SectionCard(title: L("Neue Checkliste starten"), subtitle: L("Wähl einen Modus. Die passende Liste wird direkt angelegt.")) {
                        VStack(alignment: .leading, spacing: 16) {
                            if vehicle == nil {
                                Button(L("Garage öffnen")) { navigation.navigate(for: .vehicleProfile) }
                                    .buttonStyle(.borderedProminent)
                            }

                            if let vehicle {
                                LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 10)], spacing: 10) {
                                    ForEach(ChecklistMode.allCases) { mode in
                                        Button {
                                            startChecklist(mode: mode, vehicle: vehicle, trip: trip)
                                        } label: {
                                            Label(mode.title, systemImage: mode.iconName)
                                                .frame(maxWidth: .infinity, alignment: .leading)
                                        }
                                        .buttonStyle(.bordered)
                                    }
                                }
                            }
                        }
                    }
                    .opacity(hasAppeared ? 1 : 0.01)
                    .offset(y: hasAppeared ? 0 : 16)
                } else {
                    AlpineSurface(role: .focus) {
                        VStack(alignment: .leading, spacing: 16) {
                            HStack(alignment: .top, spacing: 12) {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(presentation.title)
                                        .font(.system(size: 28, weight: .semibold, design: .default))
                                        .foregroundStyle(.white)
                                        .fixedSize(horizontal: false, vertical: true)

                                    Text(presentation.progressText)
                                        .font(.subheadline.weight(.medium))
                                        .foregroundStyle(.white.opacity(0.82))
                                        .fixedSize(horizontal: false, vertical: true)
                                }

                                Spacer()

                                StatusBadge(status: heroStatus, text: presentation.stateText, surface: .dark)
                            }

                            ProgressView(value: progress)
                                .progressViewStyle(.linear)
                                .tint(.white.opacity(0.88))

                            VStack(alignment: .leading, spacing: 6) {
                                Text(presentation.focusText)
                                    .font(.headline.weight(.semibold))
                                    .foregroundStyle(.white)
                                    .fixedSize(horizontal: false, vertical: true)
                            }

                            Button {
                                guard let selectedChecklist else { return }
                                checklistItemFormContext = ChecklistItemFormContext(checklist: selectedChecklist, item: nil)
                            } label: {
                                Label(L("Neuer Punkt"), systemImage: "plus")
                            }
                            .buttonStyle(.borderedProminent).tint(.white).foregroundStyle(AppTheme.petrol)
                        }
                    }

                    if vehicleChecklists.count > 1 {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack {
                                ForEach(vehicleChecklists) { checklist in
                                    Button { selectedChecklistID = checklist.id } label: {
                                        HStack {
                                            if checklist.isPinned { Image(systemName: "pin.fill") }
                                            Text(checklist.title)
                                            if checklist.state == .complete { Image(systemName: "checkmark") }
                                        }.font(.subheadline.bold()).padding(12)
                                            .background(checklist.id == selectedChecklist?.id ? AppTheme.mint : .white, in: Capsule())
                                    }
                                }
                            }
                        }
                    }

                    if let selectedChecklist {
                        SectionCard(
                            title: L("Offene Punkte"),
                            subtitle: nextRequiredItem == nil ? L("Im Moment ist nichts Dringendes offen.") : L("Arbeite mit dem nächsten offenen Pflichtpunkt weiter.")
                        ) {
                            VStack(alignment: .leading, spacing: 14) {
                                if selectedItems.isEmpty {
                                    Text(L("Diese Liste ist noch leer — füg einfach Punkte hinzu."))
                                        .foregroundStyle(AppTheme.mutedInk)
                                } else if workflowSections.openItems.isEmpty {
                                    Text(L("Alle Punkte dieser Liste sind gerade erledigt."))
                                        .foregroundStyle(AppTheme.mutedInk)
                                } else {
                                    ForEach(workflowSections.openItems) { item in
                                        let index = selectedItems.firstIndex(where: { $0.id == item.id }) ?? 0
                                        ChecklistItemRow(
                                            item: item,
                                            onToggle: {
                                                refreshState(for: selectedChecklist)
                                            },
                                            onEdit: {
                                                checklistItemFormContext = ChecklistItemFormContext(checklist: selectedChecklist, item: item)
                                            },
                                            onMoveUp: {
                                                moveItem(item, in: selectedChecklist, direction: -1)
                                            },
                                            onMoveDown: {
                                                moveItem(item, in: selectedChecklist, direction: 1)
                                            },
                                            onDelete: {
                                                deleteItem(item, from: selectedChecklist)
                                            },
                                            canMoveUp: index > 0,
                                            canMoveDown: index < selectedItems.count - 1
                                        )
                                    }
                                }
                            }
                        }
                        .opacity(hasAppeared ? 1 : 0.01)
                        .offset(y: hasAppeared ? 0 : 18)

                        if !workflowSections.completedItems.isEmpty {
                            SectionCard(
                                title: L("Erledigt"),
                                subtitle: L("Bereits abgehakt. Bei Bedarf kannst du Punkte weiter bearbeiten.")
                            ) {
                                VStack(alignment: .leading, spacing: 14) {
                                    ForEach(workflowSections.completedItems) { item in
                                        let index = selectedItems.firstIndex(where: { $0.id == item.id }) ?? 0
                                        ChecklistItemRow(
                                            item: item,
                                            onToggle: {
                                                refreshState(for: selectedChecklist)
                                            },
                                            onEdit: {
                                                checklistItemFormContext = ChecklistItemFormContext(checklist: selectedChecklist, item: item)
                                            },
                                            onMoveUp: {
                                                moveItem(item, in: selectedChecklist, direction: -1)
                                            },
                                            onMoveDown: {
                                                moveItem(item, in: selectedChecklist, direction: 1)
                                            },
                                            onDelete: {
                                                deleteItem(item, from: selectedChecklist)
                                            },
                                            canMoveUp: index > 0,
                                            canMoveDown: index < selectedItems.count - 1
                                        )
                                    }
                                }
                            }
                            .opacity(hasAppeared ? 1 : 0.01)
                            .offset(y: hasAppeared ? 0 : 18)
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }

        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    if let vehicle {
                        ForEach(ChecklistMode.allCases) { mode in
                            Button(mode.title) {
                                startChecklist(mode: mode, vehicle: vehicle, trip: trip)
                            }
                        }
                    }

                    if let selectedChecklist {
                        Divider()

                        Button(selectedChecklist.isPinned ? L("Nicht mehr oben halten") : L("Anheften")) {
                            togglePinned(selectedChecklist)
                        }

                        Button(L("Zurücksetzen")) {
                            confirmReset = true
                        }

                        Button(role: .destructive) {
                            checklistToDelete = selectedChecklist
                        } label: {
                            Text(L("Checkliste entfernen"))
                        }
                    }
                } label: {
                    Label(L("Neue Checkliste"), systemImage: "plus.circle")
                }
            }
        }

        .sheet(item: $checklistItemFormContext) { context in
            ChecklistItemFormView(checklist: context.checklist, existingItem: context.item)
        }
        .confirmationDialog(L("Alle Häkchen entfernen?"), isPresented: $confirmReset) {
            Button(L("Zurücksetzen"), role: .destructive) {
                if let selectedChecklist { resetChecklist(selectedChecklist) }
            }
        }
        .alert(L("Diese Checkliste wirklich entfernen?"), isPresented: deleteChecklistBinding) {
            Button(L("Entfernen"), role: .destructive) {
                if let checklistToDelete {
                    deleteChecklist(checklistToDelete, vehicle: vehicle)
                }
            }
            Button(L("Abbrechen"), role: .cancel) {}
        } message: {
            Text(L("Die Checkliste und alle Punkte darin gehen verloren."))
        }
        .alert(L("Das hat leider nicht geklappt"), isPresented: errorBinding) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage ?? L("Versuch es nochmal — manchmal klemmt’s kurz."))
        }
        .onAppear {
            selectedChecklistID = selectedChecklistID ?? vehicleChecklists.first?.id
            handlePendingRoute(vehicle: vehicle, trip: trip)
        }
        .onChange(of: vehicleChecklists.count) { _, _ in
            selectedChecklistID = selectedChecklistID ?? vehicleChecklists.first?.id
        }
        .onChange(of: navigation.pendingRoute) { _, _ in
            handlePendingRoute(vehicle: vehicle, trip: trip)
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

    private var deleteChecklistBinding: Binding<Bool> {
        Binding(
            get: { checklistToDelete != nil },
            set: { if !$0 { checklistToDelete = nil } }
        )
    }

    private var errorBinding: Binding<Bool> {
        Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )
    }

    private func startChecklist(mode: ChecklistMode, vehicle: VehicleProfile, trip: Trip?) {
        do {
            let checklist = try ChecklistEditorService.startChecklist(mode: mode, vehicle: vehicle, trip: trip, context: modelContext)
            selectedChecklistID = checklist.id
        } catch {
            errorMessage = L("Die Checkliste konnte nicht gestartet werden.")
        }
    }

    private func refreshState(for checklist: ChecklistRun) {
        ChecklistEditorService.refreshState(for: checklist)
        do { try modelContext.save() } catch {
            modelContext.rollback()
            errorMessage = L("Speichern fehlgeschlagen")
        }
    }

    private func status(for checklist: ChecklistRun) -> ReadinessStatus {
        switch checklist.state {
        case .complete: .green
        case .inProgress: .yellow
        case .notStarted: .yellow
        }
    }

    private func chipStateText(for state: ChecklistState) -> String {
        switch state {
        case .notStarted: L("Offen")
        case .inProgress: L("Läuft")
        case .complete: L("Fertig")
        }
    }

    private func togglePinned(_ checklist: ChecklistRun) {
        do {
            try ChecklistEditorService.togglePinned(checklist: checklist, context: modelContext)
        } catch {
            errorMessage = L("Die Anheftung konnte nicht geändert werden.")
        }
    }

    private func markChecklistComplete(_ checklist: ChecklistRun) {
        do {
            try ChecklistEditorService.markComplete(checklist: checklist, context: modelContext)
        } catch {
            errorMessage = L("Die Checkliste konnte nicht abgeschlossen werden.")
        }
    }

    private func resetChecklist(_ checklist: ChecklistRun) {
        do {
            try ChecklistEditorService.reset(checklist: checklist, context: modelContext)
        } catch {
            errorMessage = L("Die Checkliste konnte nicht zurückgesetzt werden.")
        }
    }

    private func deleteChecklist(_ checklist: ChecklistRun, vehicle: VehicleProfile?) {
        guard let vehicle else { return }
        do {
            try ChecklistEditorService.deleteChecklist(checklist, from: vehicle, context: modelContext)
            selectedChecklistID = AppDataLocator.checklists(for: vehicle, checklists: checklists)
                .first(where: { $0.id != checklist.id })?.id
            checklistToDelete = nil
        } catch {
            errorMessage = L("Die Checkliste konnte nicht gelöscht werden.")
        }
    }

    private func deleteItem(_ item: ChecklistItemRecord, from checklist: ChecklistRun) {
        do {
            try ChecklistEditorService.deleteItem(item, from: checklist, context: modelContext)
        } catch {
            errorMessage = L("Der Punkt konnte nicht gelöscht werden.")
        }
    }

    private func moveItem(_ item: ChecklistItemRecord, in checklist: ChecklistRun, direction: Int) {
        do {
            try ChecklistEditorService.moveItem(item, in: checklist, direction: direction, context: modelContext)
        } catch {
            errorMessage = L("Die Reihenfolge konnte nicht geändert werden.")
        }
    }

    private func handlePendingRoute(vehicle: VehicleProfile?, trip: Trip?) {
        guard case let .checklist(mode)? = navigation.pendingRoute else { return }

        if let existing = AppDataLocator.checklists(for: vehicle, checklists: checklists).first(where: { $0.mode == mode && $0.tripID == trip?.id }) {
            selectedChecklistID = existing.id
        } else if let vehicle {
            startChecklist(mode: mode, vehicle: vehicle, trip: trip)
        }

        navigation.clearPendingRoute()
    }
}

private struct ChecklistItemFormContext: Identifiable {
    let id = UUID()
    let checklist: ChecklistRun
    let item: ChecklistItemRecord?
}

private struct ChecklistItemRow: View {
    @Bindable var item: ChecklistItemRecord
    let onToggle: () -> Void
    let onEdit: () -> Void
    let onMoveUp: () -> Void
    let onMoveDown: () -> Void
    let onDelete: () -> Void
    let canMoveUp: Bool
    let canMoveDown: Bool

    @State private var confirmDelete = false

    var body: some View {
        HStack(spacing: 12) {
            Button {
                item.isCompleted.toggle()
                onToggle()
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                        .font(.title2).foregroundStyle(AppTheme.petrol)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.title).font(.body.weight(.medium)).foregroundStyle(AppTheme.ink)
                        if !item.details.isEmpty { Text(item.details).font(.footnote) }
                        if (item.isRequired || item.contributesToReadiness) && !item.isCompleted {
                            Text(L("Pflichtpunkt")).font(.caption).foregroundStyle(AppTheme.mutedInk)
                        }
                    }
                    Spacer(minLength: 0)
                }.frame(minHeight: 44).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(item.isCompleted ? L("Erledigt") : L("Offen"))
            Menu {
                Button(L("Bearbeiten"), systemImage: "pencil", action: onEdit)
                Button(L("Nach oben"), systemImage: "arrow.up", action: onMoveUp).disabled(!canMoveUp)
                Button(L("Nach unten"), systemImage: "arrow.down", action: onMoveDown).disabled(!canMoveDown)
                Button(L("Entfernen"), systemImage: "trash", role: .destructive) { confirmDelete = true }
            } label: {
                Image(systemName: "ellipsis").frame(width: 44, height: 44).contentShape(Rectangle())
            }.accessibilityLabel(L("Mehr"))
            .confirmationDialog(item.title, isPresented: $confirmDelete, titleVisibility: .visible) {
                Button(L("Entfernen"), role: .destructive, action: onDelete)
            }
        }
    }
}

private struct ChecklistItemFormView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let checklist: ChecklistRun
    let existingItem: ChecklistItemRecord?

    @State private var draft: ChecklistItemDraftData
    @State private var errorMessage: String?

    init(checklist: ChecklistRun, existingItem: ChecklistItemRecord?) {
        self.checklist = checklist
        self.existingItem = existingItem
        _draft = State(initialValue: ChecklistItemDraftData(item: existingItem))
    }

    var body: some View {
        NavigationStack {
            RoadSheetScaffold(
                eyebrow: L("Checkliste"),
                title: existingItem == nil ? L("Neuer Punkt") : L("Punkt anpassen"),
                subtitle: SheetCopy.checklistItemSubtitle,
                systemImage: "checklist.checked"
            ) {
                Form {
                    Section(L("Was soll geprüft werden?")) {
                        TextField(L("Titel"), text: $draft.title)
                        TextField(L("Details"), text: $draft.details, axis: .vertical)
                            .lineLimit(3, reservesSpace: true)
                        Toggle(L("Pflichtpunkt"), isOn: $draft.isRequired)
                        Toggle(L("Für Status relevant"), isOn: $draft.contributesToReadiness)
                    }
                }
            }
            .navigationTitle(existingItem == nil ? L("Punkt hinzufügen") : L("Punkt bearbeiten"))
            .navigationBarTitleDisplayMode(.inline)
            .alert(L("Das hat leider nicht geklappt"), isPresented: errorBinding) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage ?? L("Gib dem Punkt mindestens einen kurzen Namen."))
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
            _ = try ChecklistEditorService.saveItem(
                draft: draft,
                to: checklist,
                existingItem: existingItem,
                context: modelContext
            )
            dismiss()
        } catch {
            errorMessage = L("Das hat leider nicht geklappt.")
        }
    }
}

private extension ChecklistMode {
    var iconName: String {
        switch self {
        case .departure: "play.circle.fill"
        case .arrival: "parkingsign.circle.fill"
        case .shortStop: "pause.circle.fill"
        case .storage: "archivebox.circle.fill"
        case .winterize: "snowflake.circle.fill"
        case .deWinterize: "sun.max.circle.fill"
        }
    }
}

#Preview {
    NavigationStack {
        ChecklistsView()
            .environmentObject(AppNavigationState())
            .environmentObject(ActiveVehicleStore())
    }
    .modelContainer(PreviewStore.container)
}
