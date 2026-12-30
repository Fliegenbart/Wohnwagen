import PhotosUI
import SwiftUI
import Vision

enum CamperTextReader {
    static func read(_ data: Data) async throws -> String {
        try Task.checkCancellation()
        // Downsample and apply EXIF orientation before running Vision on the device.
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: 2400
              ] as CFDictionary) else { throw CocoaError(.fileReadCorruptFile) }
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = false
        try VNImageRequestHandler(cgImage: image).perform([request])
        try Task.checkCancellation()
        return (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator: " ")
    }
}

struct CamperFinderView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var query: String
    @State private var photo: PhotosPickerItem?
    @State private var reading = false
    @State private var photoMatches: [CamperModel]?
    @State private var failed = false
    private let select: (CamperModel) -> Void

    init(query: String, select: @escaping (CamperModel) -> Void) {
        _query = State(initialValue: query)
        self.select = select
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    PhotosPicker(selection: $photo, matching: .images) {
                        HStack {
                            Label(L("Modell vom Foto erkennen"), systemImage: "text.viewfinder")
                            if reading { Spacer(); ProgressView() }
                        }
                    }
                    .disabled(reading)
                } footer: {
                    Text(L("Wähle ein Foto mit lesbarem Modellschriftzug. Das Bild wird nur auf deinem iPhone ausgewertet und nicht in der App gespeichert."))
                }
                if !reading {
                    results
                }
            }
            .scrollContentBackground(.hidden)
            .background(AppTheme.canvas)
            .scrollDismissesKeyboard(.immediately)
            .navigationTitle(L("Camper finden"))
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always),
                        prompt: L("Marke oder Modell"))
            .onChange(of: query) { _, _ in
                photoMatches = nil
                failed = false
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("Schließen")) { dismiss() }
                }
            }
            .task(id: photo) {
                guard let photo else { return }
                reading = true
                failed = false
                query = ""
                do {
                    guard let data = try await photo.loadTransferable(type: Data.self) else {
                        throw CocoaError(.fileReadUnknown)
                    }
                    let text = try await CamperTextReader.read(data)
                    guard !Task.isCancelled else { return }
                    photoMatches = CamperCatalog.matches(text, fromPhoto: true)
                } catch {
                    guard !Task.isCancelled else { return }
                    failed = true
                    photoMatches = []
                }
                reading = false
                self.photo = nil
            }
        }
        .tint(AppTheme.petrol)
    }

    @ViewBuilder private var results: some View {
        let browsing = query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && photoMatches == nil
        let models = photoMatches ?? (browsing ? CamperCatalog.all.sorted(by: CamperCatalog.preferred) : CamperCatalog.matches(query))
        if models.isEmpty {
            Section {
                Text(failed ? L("Foto konnte nicht gelesen werden.") : L("Kein passendes Modell gefunden."))
                    .font(.headline)
                Text(L("Suche nach der Marke oder gib die Daten selbst ein."))
                    .foregroundStyle(AppTheme.mutedInk)
                Button(L("Manuell eingeben")) { dismiss() }
            }
        } else {
            Section {
                ForEach(models) { camper in
                    Button {
                        select(camper)
                        dismiss()
                    } label: {
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(verbatim: camper.id).font(.headline).foregroundStyle(AppTheme.ink)
                                Text(camper.kind?.title ?? L("Fahrzeugtyp selbst wählen"))
                                    .font(.subheadline).foregroundStyle(AppTheme.mutedInk)
                            }
                            Spacer()
                            if !VehicleSpecs.options(camper.id).isEmpty {
                                Image(systemName: "list.bullet.clipboard")
                                    .accessibilityLabel(L("Herstellerdaten"))
                            }
                            Image(systemName: "plus.circle").accessibilityHidden(true)
                        }
                        .padding(.vertical, 4)
                        .contentShape(Rectangle())
                    }
                }
            } header: {
                Text(browsing ? L("Modelle (%@)", models.count) : L("Vorschläge prüfen"))
            } footer: {
                Text(L("Quelle: RDW Open Data (NL) und ergänzende Modelle."))
            }
        }
    }
}
