import Foundation

class FileProcessor {

    static let namingBudget = DispatchTimeInterval.seconds(3)

    private let ffmpegPath: String
    private let magickPath: String
    private let dateFormatter: DateFormatter
    
    init() {
        let searchPaths = ["/usr/local/bin", "/opt/homebrew/bin", "/usr/bin"]
        
        ffmpegPath = searchPaths.map { "\($0)/ffmpeg" }.first { FileManager.default.fileExists(atPath: $0) } ?? "ffmpeg"
        magickPath = searchPaths.map { "\($0)/magick" }.first { FileManager.default.fileExists(atPath: $0) } ?? "magick"
        
        dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd"
        
        print("Using ffmpeg: \(ffmpegPath)")
        print("Using magick: \(magickPath)")
    }
    
    /// Returns the output directory for a file, creating a date subfolder if needed.
    private func outputDir(for sourceURL: URL, in baseDir: URL) -> URL {
        guard Config.shared.organizeByDate else { return baseDir }
        
        let date: Date
        if let values = try? sourceURL.resourceValues(forKeys: [.creationDateKey]),
           let created = values.creationDate {
            date = created
        } else {
            date = Date()
        }
        
        let dateFolder = baseDir.appendingPathComponent(dateFormatter.string(from: date))
        try? FileManager.default.createDirectory(at: dateFolder, withIntermediateDirectories: true)
        return dateFolder
    }
    
    /// The file's base name with macOS's narrow no-break space (before AM/PM) and any
    /// other non-ASCII whitespace turned into a plain space, so typed paths match.
    static func plainName(_ fileURL: URL) -> String {
        let scalars = fileURL.deletingPathExtension().lastPathComponent.unicodeScalars.map { scalar -> Unicode.Scalar in
            CharacterSet.whitespaces.contains(scalar) && !scalar.isASCII ? " " : scalar
        }
        return String(String.UnicodeScalarView(scalars))
    }

    func processVideoFile(_ fileURL: URL) {
        let dir = outputDir(for: fileURL, in: Config.shared.screenRecordingsFolderURL)
        let baseName = FileProcessor.plainName(fileURL) + FileWatcher.processedSuffix + ".mp4"
        let outputURL = FileProcessor.uniqueURL(for: dir.appendingPathComponent(baseName))
        
        print("Compressing video: \(fileURL.lastPathComponent) → \(outputURL.lastPathComponent)")
        
        let codec = Config.shared.videoCodec
        let args = [
            ffmpegPath, "-y",
            "-i", fileURL.path,
            "-c:v", codec.ffmpegLib,
            "-crf", Config.shared.videoQuality.videoCRF,
            "-preset", "medium",
            "-c:a", "aac",
            "-b:a", "64k",
            outputURL.path
        ]
        
        if runCommand(args) {
            try? FileManager.default.removeItem(at: fileURL)
            Clipboard.copyIfEnabled(outputURL)
            print("Done: \(outputURL.lastPathComponent)")
        } else {
            let fallbackURL = FileProcessor.uniqueURL(for: dir.appendingPathComponent(FileProcessor.plainName(fileURL) + "." + fileURL.pathExtension))
            try? FileManager.default.moveItem(at: fileURL, to: fallbackURL)
            Clipboard.copyIfEnabled(fallbackURL)
            print("Moved (no compression): \(fileURL.lastPathComponent)")
        }
    }
    
    func processImageFile(_ fileURL: URL) {
        let dir = outputDir(for: fileURL, in: Config.shared.screenshotsFolderURL)
        let pendingDescription = Config.shared.aiNaming ? PendingDescription(of: fileURL, within: FileProcessor.namingBudget) : nil

        let plainTargetName = FileProcessor.plainName(fileURL) + FileWatcher.processedSuffix
        let tempURL = fileURL.deletingLastPathComponent().appendingPathComponent(".\(plainTargetName).jpg.tmp")

        print("Compressing image: \(fileURL.lastPathComponent)")

        let args = [
            magickPath, fileURL.path,
            "-strip",
            "-quality", Config.shared.imageQuality.jpegQuality,
            "jpg:" + tempURL.path
        ]

        if runCommand(args) {
            let chosen = pendingDescription?.result
            let targetName = DescribedName.baseName(for: plainTargetName, describedAs: chosen?.description, processedSuffix: FileWatcher.processedSuffix)
            let finalURL = FileProcessor.uniqueURL(for: dir.appendingPathComponent(targetName + ".jpg"))
            try? FileManager.default.removeItem(at: fileURL)
            try? FileManager.default.moveItem(at: tempURL, to: finalURL)
            Clipboard.copyIfEnabled(finalURL)
            print("Compressed (\(chosen?.source.rawValue ?? "plain name")): \(finalURL.lastPathComponent)")
        } else {
            try? FileManager.default.removeItem(at: tempURL)
            print("Image compression failed: \(fileURL.lastPathComponent)")
        }
    }
    
    static func uniqueURL(for url: URL) -> URL {
        let fm = FileManager.default
        guard fm.fileExists(atPath: url.path) else { return url }
        
        let dir = url.deletingLastPathComponent()
        let base = url.deletingPathExtension().lastPathComponent
        let ext = url.pathExtension
        var counter = 1
        var candidate: URL
        repeat {
            candidate = dir.appendingPathComponent("\(base) (\(counter)).\(ext)")
            counter += 1
        } while fm.fileExists(atPath: candidate.path)
        return candidate
    }
    
    private func runCommand(_ arguments: [String]) -> Bool {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/bash")
        process.arguments = ["-c", arguments.map { "'\($0)'" }.joined(separator: " ")]
        process.standardOutput = Pipe()
        process.standardError = Pipe()
        process.standardInput = FileHandle.nullDevice
        process.qualityOfService = .userInitiated
        
        do {
            try process.run()
            process.waitUntilExit()
            let status = process.terminationStatus
            if status != 0 {
                let errPipe = process.standardError as! Pipe
                let errData = errPipe.fileHandleForReading.readDataToEndOfFile()
                let errMsg = String(data: errData, encoding: .utf8) ?? ""
                NSLog("Command failed (exit %d): %@", status, errMsg)
            }
            return status == 0
        } catch {
            NSLog("Command error: %@", "\(error)")
            return false
        }
    }
}
