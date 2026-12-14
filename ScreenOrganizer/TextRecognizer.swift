import Cocoa
import ImageIO
import PDFKit
import Vision

enum TextRecognizer {

    private static let pdfRenderWidth = 1600.0

    static func lines(in fileURL: URL) -> [RecognizedLine] {
        firstImage(of: fileURL).map(lines(in:)) ?? []
    }

    private static func lines(in image: CGImage) -> [RecognizedLine] {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        guard (try? VNImageRequestHandler(cgImage: image, options: [:]).perform([request])) != nil else { return [] }
        return (request.results ?? []).compactMap(RecognizedLine.init(observation:))
    }

    private static func firstImage(of fileURL: URL) -> CGImage? {
        fileURL.pathExtension.lowercased() == "pdf" ? firstPage(ofPDF: fileURL) : bitmap(at: fileURL)
    }

    private static func bitmap(at fileURL: URL) -> CGImage? {
        CGImageSourceCreateWithURL(fileURL as CFURL, nil).flatMap { CGImageSourceCreateImageAtIndex($0, 0, nil) }
    }

    static func prewarm() {
        let blank = CGContext(data: nil, width: 64, height: 64, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: 0)?.makeImage()
        DispatchQueue.global(qos: .utility).async {
            _ = blank.map(lines(in:))
        }
    }

    private static func firstPage(ofPDF fileURL: URL) -> CGImage? {
        guard let document = PDFDocument(url: fileURL), let page = document.page(at: 0) else { return nil }
        let bounds = page.bounds(for: .mediaBox)
        let scale = pdfRenderWidth / max(bounds.width, 1)
        let size = NSSize(width: bounds.width * scale, height: bounds.height * scale)
        return withExtendedLifetime(document) {
            page.thumbnail(of: size, for: .mediaBox).cgImage(forProposedRect: nil, context: nil, hints: nil)
        }
    }
}

private extension RecognizedLine {
    init?(observation: VNRecognizedTextObservation) {
        guard let candidate = observation.topCandidates(1).first else { return nil }
        self.init(
            text: candidate.string,
            height: Double(observation.boundingBox.height),
            top: Double(1 - observation.boundingBox.maxY)
        )
    }
}
