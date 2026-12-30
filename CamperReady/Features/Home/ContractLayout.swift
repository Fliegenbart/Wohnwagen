import CoreImage
import PDFKit
import Vision

/// Coordinates use the bottom-left origin of Vision and PDFKit.
struct ContractLine {
    var text: String
    var box: CGRect
    var columns: [Cell]
    struct Cell {
        var text: String
        var box: CGRect
    }

    static func group(_ spans: [Cell], pdf: Bool = false) -> [Self] {
        var rows: [[Cell]] = []
        for span in spans.sorted(by: { $0.box.midY > $1.box.midY }) {
            if let last = rows.last?.first?.box,
               abs(last.midY - span.box.midY) < (pdf ? max(last.height, span.box.height) * 0.49
                                                   : min(last.height, span.box.height) * 0.53) {
                rows[rows.count - 1].append(span)
            } else { rows.append([span]) }
        }
        return rows.map { row in
            var cells: [Cell] = []
            let ordered = row.sorted { $0.box.minX < $1.box.minX }
            for word in ordered {
                if let prev = cells.last, word.box.minX - prev.box.maxX < max(0.018, prev.box.height * 1.15) {
                    cells[cells.count - 1] = Cell(text: prev.text + " " + word.text, box: prev.box.union(word.box))
                } else { cells.append(word) }
            }
            return Self(text: ordered.map(\.text).joined(separator: " "),
                        box: ordered.reduce(CGRect.null) { $0.union($1.box) }, columns: cells)
        }
    }
}

enum ContractImage {
    static let context = CIContext(options: [.cacheIntermediates: false])

    /// Reject inner rectangles such as tables. Apple’s document camera has already
    /// applied its own perspective correction, so this is for imported photos.
    static func corrected(_ original: CGImage) -> CGImage {
        let request = VNDetectDocumentSegmentationRequest()
        guard (try? VNImageRequestHandler(cgImage: original).perform([request])) != nil,
              let quad = request.results?.first, quad.confidence > 0.6,
              quad.boundingBox.width > 0.68, quad.boundingBox.height > 0.68 else { return original }
        let points = [quad.topLeft, quad.topRight, quad.bottomLeft, quad.bottomRight]
        guard points.allSatisfy({ (-0.01...1.01).contains($0.x) && (-0.01...1.01).contains($0.y) }),
              max(abs(quad.topLeft.y - quad.topRight.y), abs(quad.bottomLeft.y - quad.bottomRight.y),
                  abs(quad.topLeft.x - quad.bottomLeft.x), abs(quad.topRight.x - quad.bottomRight.x)) > 0.004
        else { return original }
        let source = CIImage(cgImage: original)
        func point(_ p: CGPoint) -> CIVector { CIVector(x: p.x * source.extent.width, y: p.y * source.extent.height) }
        let result = source.applyingFilter("CIPerspectiveCorrection", parameters: [
            "inputTopLeft": point(quad.topLeft), "inputTopRight": point(quad.topRight),
            "inputBottomLeft": point(quad.bottomLeft), "inputBottomRight": point(quad.bottomRight)
        ])
        guard result.extent.width > 0, result.extent.height > 0,
              max(result.extent.width, result.extent.height) <= 3200 else { return original }
        return context.createCGImage(result, from: result.extent) ?? original
    }

    // Estimate residual baseline tilt from long lines, never from a single short price.
    static func lines(_ observations: [VNRecognizedTextObservation]) -> [ContractLine] {
        let slopes = observations.compactMap { observation -> CGFloat? in
            let dx = observation.bottomRight.x - observation.bottomLeft.x
            guard dx > 0.15 else { return nil }
            let slope = (observation.bottomRight.y - observation.bottomLeft.y) / dx
            return abs(slope) < 0.22 ? slope : nil
        }.sorted()
        let tilt = slopes.count >= 3 ? slopes[slopes.count / 2] : 0
        let spans = observations.compactMap { observation -> ContractLine.Cell? in
            guard let text = observation.topCandidates(1).first?.string else { return nil }
            var box = observation.boundingBox
            box.origin.y -= (box.midX - 0.5) * tilt
            return .init(text: text, box: box)
        }
        var rows = ContractLine.group(spans)
        // Expand the preview to include the true tilted baseline at both margins.
        for i in rows.indices { rows[i].box = rows[i].box.insetBy(dx: 0, dy: -abs(tilt) / 2) }
        return rows
    }
}

/// Ephemeral source. Only the user's confirmed text is passed to RentalGuide.
enum ContractSource {
    case pdf(Data, Int)
    case photo(Data)

    func image() -> CGImage? {
        switch self {
        case .photo(let data): return UIImage(data: data)?.cgImage
        case .pdf(let data, let index):
            guard let doc = PDFDocument(data: data), let page = doc.page(at: index) else { return nil }
            let bounds = page.bounds(for: .cropBox)
            let scale = 2000 / max(1, bounds.width, bounds.height)
            let size = CGSize(width: bounds.width * scale, height: bounds.height * scale)
            return withExtendedLifetime(doc) { page.thumbnail(of: size, for: .cropBox).cgImage }
        }
    }

    static func preview(_ image: CGImage, rows: [ContractLine], item: ContractSuggestion) -> Data? {
        func tokens(_ text: String) -> Set<String> {
            Set(text.lowercased().split { !$0.isLetter && !$0.isNumber }.map(String.init))
        }
        let clue = tokens(item.evidence)
        let value = tokens(item.value)
        let scores = rows.map { row -> Int in
            let words = tokens(row.text)
            return words.intersection(clue).count + 3 * words.intersection(value).count
        }
        var crop = CGRect(x: 0, y: 0, width: image.width, height: image.height)
        if let best = scores.max(), best > 0, let i = scores.firstIndex(of: best) {
            var box = rows[i].box
            let range = max(0, i - 5)..<min(rows.count, i + 6)
            for j in range where scores[j] >= 2 && !tokens(rows[j].text).isDisjoint(with: clue) {
                box = box.union(rows[j].box)
            }
            let padding = max(0.026, rows[i].box.height * 1.5)
            let region = CGRect(x: 0, y: (1 - box.maxY - padding) * crop.height, width: crop.width,
                                height: (box.height + 2 * padding) * crop.height)
            if !region.intersection(crop).isEmpty { crop = region.integral.intersection(crop) }
        }
        return image.cropping(to: crop).flatMap { UIImage(cgImage: $0).jpegData(compressionQuality: 0.86) }
    }
}
