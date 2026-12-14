import Cocoa

if let paths = DescribeCommand.paths(in: CommandLine.arguments) {
    DescribeCommand.run(paths)
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
