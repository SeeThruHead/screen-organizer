import Cocoa

enum Clipboard {

    static func copyIfEnabled(_ fileURL: URL) {
        guard Config.shared.copyToClipboard else { return }
        copy(fileURL)
    }

    static func copy(_ fileURL: URL) {
        DispatchQueue.main.async {
            guard CapturePasteboard.write(fileURL, to: .general) else {
                NSLog("Failed to copy %@ to the clipboard", fileURL.lastPathComponent)
                return
            }
            print("Copied to clipboard: \(fileURL.lastPathComponent)")
        }
    }
}
