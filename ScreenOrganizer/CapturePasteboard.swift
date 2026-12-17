import Cocoa
import ImageIO

enum CapturePasteboard {

    static let sourceType = NSPasteboard.PasteboardType("org.nspasteboard.source")
    static let jpegType = NSPasteboard.PasteboardType("public.jpeg")
    static let imageTypes: [NSPasteboard.PasteboardType] = [jpegType, .png, .tiff]
    static let sourceIdentifier = Bundle.main.bundleIdentifier ?? "io.github.seethruhead.screenorganizer"

    private static var activeProvider: ImageDataProvider?

    static func write(_ fileURL: URL, to pasteboard: NSPasteboard) -> Bool {
        let item = NSPasteboardItem()
        item.setString(fileURL.absoluteString, forType: .fileURL)
        item.setString(fileURL.path, forType: .string)
        item.setString(sourceIdentifier, forType: sourceType)
        promiseImageData(of: fileURL, on: item)
        pasteboard.clearContents()
        return pasteboard.writeObjects([item])
    }

    private static func promiseImageData(of fileURL: URL, on item: NSPasteboardItem) {
        guard SupportedFormats.image.contains(fileURL.pathExtension.lowercased()) else { return }
        let provider = ImageDataProvider(fileURL: fileURL)
        activeProvider = provider
        item.setDataProvider(provider, forTypes: imageTypes)
    }
}

final class ImageDataProvider: NSObject, NSPasteboardItemDataProvider {

    private static let jpegExtensions: Set<String> = ["jpg", "jpeg"]

    private let fileURL: URL

    init(fileURL: URL) {
        self.fileURL = fileURL
    }

    func pasteboard(_ pasteboard: NSPasteboard?, item: NSPasteboardItem, provideDataForType type: NSPasteboard.PasteboardType) {
        guard let data = data(for: type) else { return }
        item.setData(data, forType: type)
    }

    private func data(for type: NSPasteboard.PasteboardType) -> Data? {
        guard type == CapturePasteboard.jpegType, isJPEGFile else { return rendered(as: type.rawValue as CFString) }
        return try? Data(contentsOf: fileURL)
    }

    private var isJPEGFile: Bool {
        ImageDataProvider.jpegExtensions.contains(fileURL.pathExtension.lowercased())
    }

    private func rendered(as uti: CFString) -> Data? {
        guard let source = CGImageSourceCreateWithURL(fileURL as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else { return nil }
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(data, uti, 1, nil) else { return nil }
        CGImageDestinationAddImage(destination, image, nil)
        guard CGImageDestinationFinalize(destination) else { return nil }
        return data as Data
    }
}
