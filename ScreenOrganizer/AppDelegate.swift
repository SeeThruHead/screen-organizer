import Cocoa

class AppDelegate: NSObject, NSApplicationDelegate {
    
    var statusBar: StatusBarController?
    private let renameService = RenameService()

    func applicationDidFinishLaunching(_ aNotification: Notification) {
        NSLog("App launched")
        statusBar = StatusBarController()
        NSApp.setActivationPolicy(.accessory)
        NSApp.servicesProvider = renameService
        NSUpdateDynamicServices()
        if Config.shared.aiNaming {
            CaptureNamer.prewarm()
        }
    }
    
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        statusBar?.cleanup()
        return .terminateNow
    }
}
