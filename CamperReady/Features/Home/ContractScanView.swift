import AVFoundation
import PhotosUI
import SwiftUI
import VisionKit

extension RentalGuide {
    func detail(_ field: ContractField) -> String { contract?[field.rawValue] ?? "" }

    mutating func setDetail(_ value: String, for field: ContractField) {
        if contract == nil { contract = [:] }
        contract?[field.rawValue] = value.isEmpty ? nil : value
    }

    var contractSummary: [String] {
        let measures = [ContractField.height, .width, .length].compactMap { field -> String? in
            let value = detail(field)
            return value.isEmpty ? nil : field.title + " " + value
        }
        let drop = [detail(.returnTime), detail(.returnPlace)].filter { !$0.isEmpty }
        return [measures.joined(separator: " · "), drop.isEmpty ? "" : L("Rückgabe") + " " + drop.joined(separator: " · "),
                detail(.breakdown).isEmpty ? "" : ContractField.breakdown.title + " " + detail(.breakdown), [ContractField.deposit, .mileage, .fuel].compactMap { field -> String? in
                    let value = detail(field)
                    return value.isEmpty ? nil : field.title + " " + value
                }.joined(separator: " · ")].filter { !$0.isEmpty }
    }
}

struct ContractReview {
    let sessionID = UUID()
    var options: [ContractSuggestion] = []
    private var chosen: [ContractField: (id: String, value: String)] = [:]

    init(options: [ContractSuggestion] = []) {
        self.options = options
    }

    var missing: [ContractField] {
        ContractField.allCases.filter { field in !options.contains { $0.field == field } }
    }

    // A row can outlive its document during a SwiftUI dismissal animation.
    // Always resolve it within the original session, never by a captured index.
    func current(_ id: String, in session: UUID) -> ContractSuggestion? {
        guard session == sessionID else { return nil }
        return options.first { $0.id == id }
    }

    mutating func edit(_ id: String, in session: UUID, value: String) -> Bool {
        guard session == sessionID, let index = options.firstIndex(where: { $0.id == id }),
              options[index].value != value else { return false }
        choose(options[index], enabled: false)
        options[index].value = value
        return true
    }

    mutating func choose(_ option: ContractSuggestion, enabled: Bool) {
        if enabled {
            chosen[option.field] = (option.id, option.value)
        } else if chosen[option.field]?.id == option.id {
            chosen[option.field] = nil
        }
    }

    func isSelected(_ option: ContractSuggestion) -> Bool {
        guard let confirmation = chosen[option.field] else { return false }
        return confirmation.id == option.id && confirmation.value == option.value
    }

    var selected: [ContractSuggestion] { options.filter(isSelected) }
    var fieldCount: Int { ContractField.allCases.count - missing.count }

    var canSave: Bool {
        !selected.isEmpty && selected.allSatisfy { !$0.value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    func applying(to guide: RentalGuide) -> RentalGuide {
        var next = guide
        guard canSave else { return next }
        for item in selected {
            next.setDetail(item.value.trimmingCharacters(in: .whitespacesAndNewlines), for: item.field)
        }
        return next
    }
}

struct ContractScanView: View {
    let guide: RentalGuide
    let save: (RentalGuide) throws -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var review = ContractReview()
    @State private var camera = false
    @State private var importer = false
    @State private var photo: PhotosPickerItem?
    @State private var reading = false
    @State private var example = false
    @State private var message: String?
    @State private var task: Task<Void, Never>?
    @State private var failed = false
    @State private var confirmDiscard = false
    @State private var closeAfterDiscard = false
    @State private var hasEdits = false
    @State private var enlarged: ContractSuggestion?

    var body: some View {
        NavigationStack {
            Form {
                if reading {
                    Section { ProgressView(L("Vertrag wird gelesen …")) }
                } else if review.options.isEmpty {
                    sources
                } else {
                    suggestions
                }
            }
            .scrollDismissesKeyboard(.immediately)
            .scrollContentBackground(.hidden).background(AppTheme.canvas)
            .navigationTitle(L("Mietvertrag"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("Schließen")) { leaveReview(close: true) }
                }
            }
            .safeAreaInset(edge: .bottom) {
                if !review.options.isEmpty {
                    VStack(spacing: 6) {
                        if !example {
                            Text(L("%@ von %@ Angaben ausgewählt", review.selected.count, review.fieldCount))
                                .font(.subheadline.weight(.medium)).monospacedDigit()
                        }
                        Button {
                            if example { reset(); return }
                            do { try save(review.applying(to: guide)); dismiss() }
                            catch { failed = true }
                        } label: {
                            Text(example ? L("Beispiel beenden") : L("Auswahl übernehmen"))
                                .font(.headline).foregroundStyle(.white).frame(maxWidth: .infinity, minHeight: 40)
                        }.buttonStyle(.borderedProminent).disabled(!example && !review.canSave)
                    }.padding().background(.bar)
                }
            }
            .onChange(of: photo) { _, item in
                guard let item else { return }
                read {
                    guard let data = try await item.loadTransferable(type: Data.self) else { throw ContractReader.Failure.unreadable }
                    return try await ContractReader.photo(data)
                }
                photo = nil
            }
            .fileImporter(isPresented: $importer, allowedContentTypes: [.pdf, .image]) { result in
                switch result {
                case .success(let url): read { try await ContractReader.file(url) }
                case .failure(let error): if (error as NSError).code != NSUserCancelledError { message = retry }
                }
            }
            .fullScreenCover(isPresented: $camera) {
                DocumentCamera { result in
                    camera = false
                    switch result {
                    case .success(let scan): if let scan { read { try await ContractReader.camera(scan) } }
                    case .failure: message = retry
                    }
                }.ignoresSafeArea()
            }
            .sheet(item: $enlarged) { item in
                if let data = item.preview, let image = UIImage(data: data) {
                    ContractDetail(image: image, page: item.page)
                }
            }
            .interactiveDismissDisabled(needsConfirmation)
            .confirmationDialog(L("Änderungen verwerfen?"), isPresented: $confirmDiscard, titleVisibility: .visible) {
                Button(L("Verwerfen"), role: .destructive) {
                    reset()
                    if closeAfterDiscard { dismiss() }
                }
                Button(L("Abbrechen"), role: .cancel) {}
            }
            .alert(L("Speichern fehlgeschlagen"), isPresented: $failed) { Button("OK") {} }
        }
        .tint(AppTheme.petrol)
        .onDisappear { if !camera { task?.cancel() } }
    }

    private var sources: some View {
        Group {
            Section {
                Label(L("Nur auf deinem iPhone"), systemImage: "lock.shield")
                    .font(.headline).foregroundStyle(AppTheme.petrol)
                Text(L("Der Scanner liest Maße, Rückgabe und Mietbedingungen. Er speichert nur die Werte, die du bestätigst. Original und erkannter Text bleiben nicht im Scanner."))
                    .font(.subheadline)
            }
            Section {
                Label(L("Lokale KI ordnet Vertragsfelder zu. Prüfe jeden Vorschlag am Original."), systemImage: "text.viewfinder")
                    .font(.subheadline)
                if VNDocumentCameraViewController.isSupported && AVCaptureDevice.default(for: .video) != nil {
                    Button {
                        task = Task {
                            let allowed = await AVCaptureDevice.requestAccess(for: .video)
                            guard !Task.isCancelled else { return }
                            if allowed { camera = true }
                            else { message = L("Erlaube die Kamera in den Einstellungen oder wähle eine Datei.") }
                        }
                    } label: {
                        Label(L("Seiten scannen"), systemImage: "doc.viewfinder")
                    }
                }
                PhotosPicker(selection: $photo, matching: .images) {
                    Label(L("Vertragsfoto wählen"), systemImage: "photo")
                }
                Button { importer = true } label: {
                    Label(L("PDF oder Bild öffnen"), systemImage: "folder")
                }
            } footer: {
                Text(L("PDFs bis 60 Seiten, davon höchstens 12 gescannt. Kamera bis 12 Seiten. Dateien bis 25 MB. iCloud-Dateien müssen eventuell geladen werden."))
            }
            if let message { Text(message).foregroundStyle(AppTheme.red) }
            manual
            Section {
                Button {
                    example = true
                    review = ContractReview(options: ContractParser.parse([L("Fahrzeughöhe 3,04 m•Rückgabe 12.08.2027 10:00•Kaution 1.200 €•Freikilometer 250 km pro Tag").replacingOccurrences(of: "•", with: "\n")]))
                } label: { Label(L("Beispiel ausprobieren"), systemImage: "doc.text.magnifyingglass") }
            }
        }
    }

    private var suggestions: some View {
        Group {
            Section {
                if example {
                    Text(L("Beispiel · wird nicht gespeichert")).bold()
                }
                Text(L("Prüfe Betrag, Währung und Fristen im Original. Allgemeine Bedingungen können von deiner Buchung abweichen. Wähle nur passende Werte aus. Prüfe Dachaufbauten und Spiegel vor der Fahrt.")).font(.subheadline)
                if !example && review.options.contains(where: { $0.page > 0 }) {
                    let gaps = review.missing.filter { guide.detail($0).isEmpty }
                    if !gaps.isEmpty {
                        Label(L("Noch offen: %@", gaps.map(\.title).joined(separator: ", ")), systemImage: "list.bullet")
                            .font(.subheadline.weight(.semibold)).foregroundStyle(AppTheme.petrol)
                    }
                }
                if !guide.dimensions.isEmpty { Text(guide.dimensions).font(.footnote.bold()) }
                if !guide.returnInfo.isEmpty { Text(guide.returnInfo).font(.footnote.bold()) }
            }
            let session = review.sessionID
            ForEach(review.options) { option in
                let id = option.id
                Section {
                    Text(option.field.title).font(.headline)
                    if option.page > 0 && !example {
                        if option.needsReview {
                            Label(L("Unsicher – bitte im Original prüfen"), systemImage: "exclamationmark.triangle.fill")
                                .font(.subheadline.bold()).foregroundStyle(AppTheme.red)
                        }
                        if option.inferred {
                            Label(L("Mit lokaler KI zugeordnet"), systemImage: "cpu").font(.caption)
                        }
                        if let data = option.preview, let image = UIImage(data: data) {
                            Button { enlarged = option } label: {
                                VStack(alignment: .leading) {
                                    Image(uiImage: image).resizable().scaledToFit().frame(maxHeight: 180)
                                    Label(L("Original vergrößern"), systemImage: "plus.magnifyingglass").font(.caption)
                                }
                            }.buttonStyle(.borderless)
                        }
                    }
                    TextField(option.field.title, text: Binding(
                        get: { review.current(id, in: session)?.value ?? "" },
                        set: { if review.edit(id, in: session, value: $0) { hasEdits = true } }
                    ), axis: .vertical)
                    .textFieldStyle(.roundedBorder)
                    if !guide.detail(option.field).isEmpty {
                        Text(L("Bisher: %@", guide.detail(option.field))).font(.footnote.bold())
                    }
                    if option.page > 0 {
                        Text(L("Seite %@", option.page) + " · " + option.evidence)
                            .font(.footnote).foregroundStyle(AppTheme.mutedInk)
                    }
                    Toggle(L("Geprüft und übernehmen"), isOn: Binding(
                        get: { review.current(id, in: session).map(review.isSelected) ?? false },
                        set: { enabled in
                            if let current = review.current(id, in: session) {
                                review.choose(current, enabled: enabled)
                            }
                        }
                    ))
                    .disabled(option.value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            if !example { manual }
            Button(L("Anderes Dokument wählen")) { leaveReview(close: false) }
        }
    }

    private var manual: some View {
        let missing = review.missing
        return Section {
            if !missing.isEmpty {
                Menu {
                    ForEach(missing) { field in
                        Button(field.title) {
                            review.options.append(ContractSuggestion(field: field, page: 0, evidence: "", value: ""))
                        }
                    }
                } label: {
                    Label(L("Angabe von Hand ergänzen"), systemImage: "square.and.pencil")
                }
            }
        }
    }

    private var retry: String {
        L("Keine eindeutigen Angaben gefunden. Versuche ein schärferes Bild oder ergänze die Mietnotizen von Hand.")
    }

    private var needsConfirmation: Bool { !example && (hasEdits || !review.selected.isEmpty) }

    private func leaveReview(close: Bool) {
        if needsConfirmation {
            closeAfterDiscard = close
            confirmDiscard = true
        } else if close {
            task?.cancel()
            dismiss()
        } else {
            reset()
        }
    }

    private func reset() {
        review = ContractReview()
        example = false
        hasEdits = false
        message = nil
    }

    private func read(_ operation: @escaping () async throws -> [ContractPage]) {
        task?.cancel()
        reset()
        reading = true
        task = Task {
            defer { if !Task.isCancelled { reading = false } }
            do {
                let pages = try await operation()
                try Task.checkCancellation()
                let result = await ContractReader.suggestions(in: pages)
                try Task.checkCancellation()
                if result.isEmpty { message = retry }
                review = ContractReview(options: result)
            } catch ContractReader.Failure.tooLarge {
                message = L("Bitte wähle höchstens 60 PDF-Seiten, 12 gescannte Seiten und 25 MB pro Datei.")
            } catch ContractReader.Failure.locked {
                message = L("PDF gesperrt. Wähle eine entsperrte Kopie.")
            } catch { if !Task.isCancelled { message = retry } }
        }
    }
}

private struct DocumentCamera: UIViewControllerRepresentable {
    let completion: (Result<VNDocumentCameraScan?, Error>) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(completion: completion) }
    func makeUIViewController(context: Context) -> VNDocumentCameraViewController {
        let camera = VNDocumentCameraViewController()
        camera.delegate = context.coordinator
        return camera
    }
    func updateUIViewController(_ controller: VNDocumentCameraViewController, context: Context) {}

    final class Coordinator: NSObject, VNDocumentCameraViewControllerDelegate {
        let completion: (Result<VNDocumentCameraScan?, Error>) -> Void
        init(completion: @escaping (Result<VNDocumentCameraScan?, Error>) -> Void) { self.completion = completion }
        func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) { completion(.success(nil)) }
        func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan) {
            completion(.success(scan))
        }
        func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFailWithError error: Error) {
            completion(.failure(error))
        }
    }
}


private struct ContractDetail: View {
    let image: UIImage
    let page: Int
    @Environment(\.dismiss) private var dismiss
    @State private var scale = 1.0

    var body: some View {
        NavigationStack {
            GeometryReader { proxy in
                ScrollView([.horizontal, .vertical]) {
                    Image(uiImage: image).resizable().scaledToFit()
                        .frame(width: proxy.size.width * scale)
                        .frame(minHeight: proxy.size.height)
                }
            }
            .safeAreaInset(edge: .bottom) {
                HStack {
                    Image(systemName: "minus.magnifyingglass")
                    Slider(value: $scale, in: 1...5).accessibilityLabel(L("Original vergrößern"))
                    Image(systemName: "plus.magnifyingglass")
                }.padding().background(.bar)
            }
            .navigationTitle(L("Seite %@", page))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button(L("Schließen")) { dismiss() } }
        }
    }
}
