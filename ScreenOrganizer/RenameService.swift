import Cocoa

final class RenameService: NSObject {

    @objc func renameWithDescription(_ pasteboard: NSPasteboard, userData: String?, error: AutoreleasingUnsafeMutablePointer<NSString?>?) {
        let fileURLs = pasteboard.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL] ?? []
        DispatchQueue.global(qos: .userInitiated).async {
            fileURLs.forEach { fileURL in
                guard let rename = DescriptiveRename.proposed(for: fileURL) else {
                    NSLog("No description found for %@", fileURL.lastPathComponent)
                    return
                }
                rename.apply()
            }
        }
    }
}

struct DescriptiveRename {

    private static let budget = DispatchTimeInterval.seconds(30)

    let original: URL
    let target: URL
    let source: NamingSource

    static func proposed(for fileURL: URL) -> DescriptiveRename? {
        guard let chosen = PendingDescription(of: fileURL, within: budget).result else { return nil }
        let baseName = DescribedName.baseName(
            for: FileProcessor.plainName(fileURL),
            describedAs: chosen.description,
            processedSuffix: FileWatcher.processedSuffix
        )
        let target = fileURL.deletingLastPathComponent().appendingPathComponent(baseName).appendingPathExtension(fileURL.pathExtension)
        return DescriptiveRename(original: fileURL, target: target, source: chosen.source)
    }

    func apply() {
        guard target != original else { return }
        let destination = FileProcessor.uniqueURL(for: target)
        guard (try? FileManager.default.moveItem(at: original, to: destination)) != nil else {
            NSLog("Could not rename %@", original.lastPathComponent)
            return
        }
        print("Renamed (\(source.rawValue)): \(original.lastPathComponent) → \(destination.lastPathComponent)")
    }
}
