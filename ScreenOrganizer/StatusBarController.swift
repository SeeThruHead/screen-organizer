import Cocoa

class StatusBarController: NSObject {
    
    private var statusBarItem: NSStatusItem!
    private var fileWatcher: FileWatcher?
    private var organizeByDateItem: NSMenuItem!
    private var copyToClipboardItem: NSMenuItem!
    private var instantScreenshotsItem: NSMenuItem!
    private var aiNamingItem: NSMenuItem!
    private var launchAtLoginItem: NSMenuItem!
    private let broadcaster = StateBroadcast("io.github.seethruhead.screenorganizer")
    
    override init() {
        super.init()
        setupStatusBar()
        startWatching()
    }
    
    private func setupStatusBar() {
        statusBarItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        
        if let button = statusBarItem.button {
            button.image = NSImage(systemSymbolName: "camera", accessibilityDescription: "Screen Organizer")
            button.image?.isTemplate = true
        }
        
        setupMenu()
    }
    
    private func setupMenu() {
        let menu = NSMenu()
        
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
        menu.addItem(NSMenuItem(title: "Screen Organizer v\(version)", action: nil, keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(menuItem("Open Screenshots Folder", action: #selector(openScreenshotsFolder)))
        menu.addItem(menuItem("Open Recordings Folder", action: #selector(openRecordingsFolder)))
        menu.addItem(NSMenuItem.separator())
        
        organizeByDateItem = menuItem("Organize by Date", action: #selector(toggleOrganizeByDate))
        organizeByDateItem.state = Config.shared.organizeByDate ? .on : .off
        menu.addItem(organizeByDateItem)
        
        copyToClipboardItem = menuItem("Copy to Clipboard", action: #selector(toggleCopyToClipboard))
        copyToClipboardItem.state = Config.shared.copyToClipboard ? .on : .off
        menu.addItem(copyToClipboardItem)

        instantScreenshotsItem = menuItem("Instant Screenshots (skip 5s thumbnail)", action: #selector(toggleInstantScreenshots))
        instantScreenshotsItem.state = ScreenshotThumbnail.isEnabled ? .off : .on
        menu.addItem(instantScreenshotsItem)

        aiNamingItem = menuItem("Name Screenshots with On-Device AI", action: #selector(toggleAINaming))
        aiNamingItem.state = Config.shared.aiNaming ? .on : .off
        menu.addItem(aiNamingItem)

        menu.addItem(NSMenuItem.separator())
        
        launchAtLoginItem = menuItem("Open at Login", action: #selector(toggleLaunchAtLogin))
        launchAtLoginItem.state = isLaunchAgentInstalled() ? .on : .off
        menu.addItem(launchAtLoginItem)
        
        menu.addItem(menuItem("Settings...", action: #selector(showSettings)))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(menuItem("Quit", action: #selector(quit), key: "q"))
        
        statusBarItem.menu = menu
    }
    
    private func menuItem(_ title: String, action: Selector, key: String = "") -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self
        return item
    }
    
    private func startWatching() {
        broadcaster.publish(["state": "idle"])
        fileWatcher = FileWatcher(
            onProcessingStart: { [weak self] in self?.setProcessing(true) },
            onProcessingComplete: { [weak self] in self?.setProcessing(false) }
        )
    }
    
    private func setProcessing(_ isProcessing: Bool) {
        DispatchQueue.main.async {
            self.broadcaster.publish(["state": isProcessing ? "processing" : "idle"])
            if let button = self.statusBarItem.button {
                let name = isProcessing ? "gearshape.fill" : "camera"
                button.image = NSImage(systemSymbolName: name, accessibilityDescription: "Screen Organizer")
                button.image?.isTemplate = true
            }
        }
    }
    
    @objc private func openScreenshotsFolder() {
        NSWorkspace.shared.open(Config.shared.screenshotsFolderURL)
    }
    
    @objc private func openRecordingsFolder() {
        NSWorkspace.shared.open(Config.shared.screenRecordingsFolderURL)
    }
    
    @objc private func toggleOrganizeByDate() {
        let newValue = !Config.shared.organizeByDate
        organizeByDateItem.state = newValue ? .on : .off
        saveCurrentConfig(organizeByDate: newValue)
        
        // If just enabled, organize existing files now
        if newValue {
            setProcessing(true)
            DispatchQueue.global(qos: .userInitiated).async {
                DateOrganizer().organizeFilesByDate()
                DispatchQueue.main.async { self.setProcessing(false) }
            }
        }
    }
    
    @objc private func toggleCopyToClipboard() {
        let newValue = !Config.shared.copyToClipboard
        copyToClipboardItem.state = newValue ? .on : .off
        writeConfig(screenshotsFolder: Config.shared.screenshotsFolder,
                    recordingsFolder: Config.shared.screenRecordingsFolder,
                    videoQuality: Config.shared.videoQuality.rawValue,
                    imageQuality: Config.shared.imageQuality.rawValue,
                    videoCodec: Config.shared.videoCodec.rawValue,
                    organizeByDate: Config.shared.organizeByDate,
                    copyToClipboard: newValue,
                    aiNaming: Config.shared.aiNaming)
    }
    
    @objc private func toggleInstantScreenshots() {
        let instant = ScreenshotThumbnail.isEnabled
        ScreenshotThumbnail.setEnabled(!instant)
        instantScreenshotsItem.state = instant ? .on : .off
    }

    @objc private func toggleAINaming() {
        let newValue = !Config.shared.aiNaming
        aiNamingItem.state = newValue ? .on : .off
        writeConfig(screenshotsFolder: Config.shared.screenshotsFolder,
                    recordingsFolder: Config.shared.screenRecordingsFolder,
                    videoQuality: Config.shared.videoQuality.rawValue,
                    imageQuality: Config.shared.imageQuality.rawValue,
                    videoCodec: Config.shared.videoCodec.rawValue,
                    organizeByDate: Config.shared.organizeByDate,
                    copyToClipboard: Config.shared.copyToClipboard,
                    aiNaming: newValue)
    }

    @objc private func showSettings() {
        NSApp.activate(ignoringOtherApps: true)
        
        let alert = NSAlert()
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
        alert.messageText = "Screen Organizer v\(version) — Settings"
        alert.informativeText = "Folders are relative to your home directory"
        
        let view = NSView(frame: NSRect(x: 0, y: 0, width: 360, height: 190))
        
        let screenshotsLabel = NSTextField(labelWithString: "Screenshots Folder:")
        screenshotsLabel.frame = NSRect(x: 0, y: 160, width: 150, height: 20)
        view.addSubview(screenshotsLabel)
        
        let screenshotsField = NSTextField(frame: NSRect(x: 160, y: 160, width: 190, height: 22))
        screenshotsField.stringValue = Config.shared.screenshotsFolder
        view.addSubview(screenshotsField)
        
        let recordingsLabel = NSTextField(labelWithString: "Recordings Folder:")
        recordingsLabel.frame = NSRect(x: 0, y: 130, width: 150, height: 20)
        view.addSubview(recordingsLabel)
        
        let recordingsField = NSTextField(frame: NSRect(x: 160, y: 130, width: 190, height: 22))
        recordingsField.stringValue = Config.shared.screenRecordingsFolder
        view.addSubview(recordingsField)
        
        let videoLabel = NSTextField(labelWithString: "Video Quality:")
        videoLabel.frame = NSRect(x: 0, y: 95, width: 150, height: 20)
        view.addSubview(videoLabel)
        
        let videoPopup = NSPopUpButton(frame: NSRect(x: 160, y: 93, width: 100, height: 24))
        videoPopup.addItems(withTitles: ["low", "medium", "high"])
        videoPopup.selectItem(withTitle: Config.shared.videoQuality.rawValue)
        view.addSubview(videoPopup)
        
        let codecLabel = NSTextField(labelWithString: "Video Codec:")
        codecLabel.frame = NSRect(x: 0, y: 65, width: 150, height: 20)
        view.addSubview(codecLabel)
        
        let codecPopup = NSPopUpButton(frame: NSRect(x: 160, y: 63, width: 100, height: 24))
        codecPopup.addItems(withTitles: ["h264", "h265"])
        codecPopup.selectItem(withTitle: Config.shared.videoCodec.rawValue)
        view.addSubview(codecPopup)
        
        let imageLabel = NSTextField(labelWithString: "Image Quality:")
        imageLabel.frame = NSRect(x: 0, y: 35, width: 150, height: 20)
        view.addSubview(imageLabel)
        
        let imagePopup = NSPopUpButton(frame: NSRect(x: 160, y: 33, width: 100, height: 24))
        imagePopup.addItems(withTitles: ["low", "medium", "high"])
        imagePopup.selectItem(withTitle: Config.shared.imageQuality.rawValue)
        view.addSubview(imagePopup)
        
        alert.accessoryView = view
        alert.addButton(withTitle: "Save")
        alert.addButton(withTitle: "Cancel")
        
        if alert.runModal() == .alertFirstButtonReturn {
            saveSettings(
                screenshotsFolder: screenshotsField.stringValue,
                recordingsFolder: recordingsField.stringValue,
                videoQuality: videoPopup.selectedItem?.title ?? "medium",
                imageQuality: imagePopup.selectedItem?.title ?? "medium",
                videoCodec: codecPopup.selectedItem?.title ?? "h264"
            )
        }
    }
    
    private func saveSettings(screenshotsFolder: String, recordingsFolder: String,
                              videoQuality: String, imageQuality: String, videoCodec: String) {
        writeConfig(screenshotsFolder: screenshotsFolder, recordingsFolder: recordingsFolder,
                    videoQuality: videoQuality, imageQuality: imageQuality,
                    videoCodec: videoCodec, organizeByDate: Config.shared.organizeByDate,
                    copyToClipboard: Config.shared.copyToClipboard,
                    aiNaming: Config.shared.aiNaming)
    }
    
    private func saveCurrentConfig(organizeByDate: Bool) {
        writeConfig(screenshotsFolder: Config.shared.screenshotsFolder,
                    recordingsFolder: Config.shared.screenRecordingsFolder,
                    videoQuality: Config.shared.videoQuality.rawValue,
                    imageQuality: Config.shared.imageQuality.rawValue,
                    videoCodec: Config.shared.videoCodec.rawValue,
                    organizeByDate: organizeByDate,
                    copyToClipboard: Config.shared.copyToClipboard,
                    aiNaming: Config.shared.aiNaming)
    }
    
    private func writeConfig(screenshotsFolder: String, recordingsFolder: String,
                             videoQuality: String, imageQuality: String,
                             videoCodec: String, organizeByDate: Bool, copyToClipboard: Bool,
                             aiNaming: Bool) {
        let content = """
# Screen Organizer Configuration
screenshotsFolder=\(screenshotsFolder)
screenRecordingsFolder=\(recordingsFolder)

# Quality: low, medium, high
videoQuality=\(videoQuality)
imageQuality=\(imageQuality)

# Video codec: h264 (plays natively on macOS), h265 (smaller files, needs VLC)
videoCodec=\(videoCodec)

# Auto-organize files into YYYY-MM-DD subfolders
organizeByDate=\(organizeByDate)

# Put each processed capture on the clipboard (file, path and image in one item)
copyToClipboard=\(copyToClipboard)

# Add an on-device AI description after the timestamp in screenshot names (nothing leaves the Mac)
aiNaming=\(aiNaming)
"""
        let configPath = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".config/screenorganizer")
        
        do {
            try FileManager.default.createDirectory(at: configPath.deletingLastPathComponent(),
                                                    withIntermediateDirectories: true)
            try content.write(to: configPath, atomically: true, encoding: .utf8)
            Config.reload()
            restartWatching()
        } catch {
            NSLog("Failed to save config: %@", "\(error)")
        }
    }
    
    private func restartWatching() {
        fileWatcher?.stop()
        fileWatcher = FileWatcher(
            onProcessingStart: { [weak self] in self?.setProcessing(true) },
            onProcessingComplete: { [weak self] in self?.setProcessing(false) }
        )
    }
    
    @objc private func toggleLaunchAtLogin() {
        if isLaunchAgentInstalled() {
            removeLaunchAgent()
            launchAtLoginItem.state = .off
        } else {
            installLaunchAgent()
            launchAtLoginItem.state = .on
        }
    }
    
    private var launchAgentPath: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/LaunchAgents/io.github.seethruhead.screenorganizer.plist")
    }
    
    private func isLaunchAgentInstalled() -> Bool {
        FileManager.default.fileExists(atPath: launchAgentPath.path)
    }
    
    private func installLaunchAgent() {
        let appPath = Bundle.main.executablePath ?? "/Applications/Screen Organizer.app/Contents/MacOS/ScreenOrganizer"
        let plist = """
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>io.github.seethruhead.screenorganizer</string>
    <key>ProgramArguments</key>
    <array>
        <string>\(appPath)</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <false/>
</dict>
</plist>
"""
        try? FileManager.default.createDirectory(at: launchAgentPath.deletingLastPathComponent(),
                                                  withIntermediateDirectories: true)
        try? plist.write(to: launchAgentPath, atomically: true, encoding: .utf8)
    }
    
    private func removeLaunchAgent() {
        try? FileManager.default.removeItem(at: launchAgentPath)
    }
    
    @objc private func quit() {
        NSApplication.shared.terminate(nil)
    }
    
    func cleanup() {
        fileWatcher?.stop()
    }
}
