import Cocoa
import ImageIO

struct Check {
    let name: String
    let passed: Bool
}

func jpegFile(in folder: URL) -> URL {
    let fileURL = folder.appendingPathComponent("capture_opt.jpg")
    let context = CGContext(data: nil, width: 4, height: 4, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
    context?.setFillColor(red: 1, green: 0, blue: 0, alpha: 1)
    context?.fill(CGRect(x: 0, y: 0, width: 4, height: 4))
    let destination = context?.makeImage().flatMap { image in
        CGImageDestinationCreateWithURL(fileURL as CFURL, "public.jpeg" as CFString, 1, nil).map { ($0, image) }
    }
    destination.map { CGImageDestinationAddImage($0.0, $0.1, nil) }
    _ = destination.map { CGImageDestinationFinalize($0.0) }
    return fileURL
}

func decodedSize(of data: Data?) -> CGSize? {
    data
        .flatMap { CGImageSourceCreateWithData($0 as CFData, nil) }
        .flatMap { CGImageSourceCreateImageAtIndex($0, 0, nil) }
        .map { CGSize(width: $0.width, height: $0.height) }
}

let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
let capture = jpegFile(in: folder)
let pasteboard = NSPasteboard.withUniqueName()
let written = CapturePasteboard.write(capture, to: pasteboard)
let item = pasteboard.pasteboardItems?.first
let types = Set(item?.types ?? [])
let expectedTypes: Set<NSPasteboard.PasteboardType> = [.fileURL, .string, CapturePasteboard.sourceType, CapturePasteboard.jpegType, .png, .tiff]
let jpegData = item?.data(forType: CapturePasteboard.jpegType)

let checks = [
    Check(name: "writes one item", passed: written && pasteboard.pasteboardItems?.count == 1),
    Check(name: "offers the file, path, source and image types", passed: expectedTypes.isSubset(of: types)),
    Check(name: "offers no concealed or transient marker", passed: types.allSatisfy { !$0.rawValue.hasPrefix("org.nspasteboard.") || $0 == CapturePasteboard.sourceType }),
    Check(name: "names the app as the source", passed: item?.string(forType: CapturePasteboard.sourceType) == CapturePasteboard.sourceIdentifier),
    Check(name: "keeps the file URL", passed: item?.string(forType: .fileURL) == capture.absoluteString),
    Check(name: "hands over the JPEG bytes unchanged", passed: jpegData == (try? Data(contentsOf: capture))),
    Check(name: "the JPEG decodes", passed: decodedSize(of: jpegData) == CGSize(width: 4, height: 4)),
    Check(name: "the PNG still renders on demand", passed: decodedSize(of: item?.data(forType: .png)) == CGSize(width: 4, height: 4)),
]

pasteboard.releaseGlobally()
try? FileManager.default.removeItem(at: folder)
checks.forEach { print(($0.passed ? "ok    " : "FAIL  ") + $0.name) }
let failures = checks.filter { !$0.passed }
print("\(checks.count - failures.count) of \(checks.count) passed")
exit(failures.isEmpty ? 0 : 1)
