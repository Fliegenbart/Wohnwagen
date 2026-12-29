import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

struct AttachmentSection: View {
    @Binding var storedPath: String?

    @State private var originalPath: String?
    let title: String
    let helperText: String

    @State private var isImportingFile = false
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var errorMessage: String?

    private let attachmentStore = AttachmentStore()

    init(storedPath: Binding<String?>, title: String = L("Anhang"), helperText: String) {
        self._storedPath = storedPath
        self._originalPath = State(initialValue: storedPath.wrappedValue)
        self.title = title
        self.helperText = helperText
    }

    var body: some View {
        Section {
            if let descriptor = attachmentStore.descriptor(for: storedPath) {
                VStack(alignment: .leading, spacing: 12) {
                    Text(descriptor.fileName)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.ink)
                        .lineLimit(2)

                    HStack(spacing: 12) {
                        if let url = attachmentStore.url(for: descriptor.storedPath) {
                            ShareLink(item: url) {
                                Label(L("Teilen"), systemImage: "square.and.arrow.up")
                            }
                        }

                        Button(role: .destructive) {
                            removeAttachment()
                        } label: {
                            Label(L("Entfernen"), systemImage: "trash")
                        }
                    }.buttonStyle(.borderless)
                }
            }

            PhotosPicker(selection: $selectedPhoto, matching: .images) {
                Label(storedPath == nil ? L("Foto auswählen") : L("Foto ersetzen"), systemImage: "photo")
            }

            Button {
                isImportingFile = true
            } label: {
                Label(storedPath == nil ? L("Datei auswählen") : L("Datei ersetzen"), systemImage: "paperclip")
            }
        } header: {
            Text(title)
        } footer: {
            Text(helperText)
        }
        .fileImporter(isPresented: $isImportingFile, allowedContentTypes: AttachmentStore.allowedContentTypes) { result in
            switch result {
            case .success(let url):
                importFile(from: url)
            case .failure:
                errorMessage = L("Die Datei konnte nicht importiert werden.")
            }
        }
        .onChange(of: selectedPhoto) { _, newValue in
            guard let newValue else { return }
            Task {
                await importPhoto(from: newValue)
            }
        }
        .alert(L("Anhang konnte nicht gespeichert werden"), isPresented: errorBinding) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage ?? L("Versuch es nochmal — manchmal klemmt’s kurz."))
        }
    }

    private var errorBinding: Binding<Bool> {
        Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )
    }

    private func importFile(from url: URL) {
        do {
            storedPath = try attachmentStore.replaceAttachment(currentPath: storedPath == originalPath ? nil : storedPath, withFileAt: url)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func importPhoto(from item: PhotosPickerItem) async {
        do {
            guard let data = try await item.loadTransferable(type: Data.self) else {
                errorMessage = L("Das Foto konnte nicht gelesen werden.")
                return
            }
            let contentType = item.supportedContentTypes.first(where: { $0.conforms(to: .image) }) ?? .jpeg
            let fileExtension = contentType.preferredFilenameExtension ?? "jpg"
            storedPath = try attachmentStore.replaceAttachment(
                currentPath: storedPath == originalPath ? nil : storedPath,
                with: data,
                fileName: "foto.\(fileExtension)",
                contentType: contentType
            )
            selectedPhoto = nil
        } catch {
            errorMessage = L("Das Foto konnte nicht gespeichert werden.")
        }
    }

    private func removeAttachment() {
        do {
            if storedPath != originalPath { try attachmentStore.deleteAttachment(at: storedPath) }
            storedPath = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
