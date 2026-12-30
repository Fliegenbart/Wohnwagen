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
                detail(.breakdown), [ContractField.deposit, .mileage, .fuel].compactMap { field -> String? in
                    let value = detail(field)
                    return value.isEmpty ? nil : field.title + " " + value
                }.joined(separator: " · ")].filter { !$0.isEmpty }
    }
}

struct ContractReview {
    var options: [ContractSuggestion] = []
    private(set) var chosen: [ContractField: String] = [:]

    mutating func choose(_ option: ContractSuggestion, enabled: Bool) {
        chosen[option.field] = enabled ? option.id : nil
    }

    var selected: [ContractSuggestion] { options.filter { chosen[$0.field] == $0.id } }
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
                    Button(L("Schließen")) { task?.cancel(); dismiss() }
                }
            }
            .safeAreaInset(edge: .bottom) {
                if !review.options.isEmpty {
                    Button {
                        if example { reset(); return }
                        do { try save(review.applying(to: guide)); dismiss() }
                        catch { failed = true }
                    } label: {
                        Text(example ? L("Beispiel beenden") : L("Auswahl übernehmen"))
                            .font(.headline).foregroundStyle(.white).frame(maxWidth: .infinity, minHeight: 40)
                    }.buttonStyle(.borderedProminent).disabled(!example && !review.canSave)
                        .padding().background(.bar)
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
                if !guide.dimensions.isEmpty { Text(guide.dimensions).font(.footnote.bold()) }
                if !guide.returnInfo.isEmpty { Text(guide.returnInfo).font(.footnote.bold()) }
            }
            ForEach($review.options) { $option in
                Section {
                    Toggle(option.field.title, isOn: Binding(get: { review.chosen[option.field] == option.id },
                        set: { review.choose(option, enabled: $0) })).font(.headline)
                    TextField(option.field.title, text: $option.value, axis: .vertical)
                        .textFieldStyle(.roundedBorder)
                    if !guide.detail(option.field).isEmpty {
                        Text(L("Bisher: %@", guide.detail(option.field))).font(.footnote.bold())
                    }
                    Text(L("Seite %@", option.page) + " · " + option.evidence)
                        .font(.footnote).foregroundStyle(AppTheme.mutedInk)
                }
            }
            Button(L("Anderes Dokument wählen"), action: reset)
        }
    }

    private var retry: String {
        L("Keine eindeutigen Angaben gefunden. Versuche ein schärferes Bild oder ergänze die Mietnotizen von Hand.")
    }

    private func reset() { review = ContractReview(); example = false; message = nil }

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
