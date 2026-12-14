import Foundation

enum DescribeCommand {

    private static let flag = "--describe"

    static func paths(in arguments: [String]) -> [String]? {
        arguments.firstIndex(of: flag).map { Array(arguments[($0 + 1)...]) }
    }

    static func run(_ paths: [String]) -> Never {
        paths.map { URL(fileURLWithPath: $0) }.forEach { print(report(for: $0)) }
        exit(0)
    }

    private static func report(for fileURL: URL) -> String {
        let start = Date()
        let rename = DescriptiveRename.proposed(for: fileURL)
        let seconds = String(format: "%.2fs", Date().timeIntervalSince(start))
        let source = rename?.source.rawValue ?? "plain"
        let name = rename?.target.lastPathComponent ?? fileURL.lastPathComponent
        return [source, seconds, fileURL.lastPathComponent, name].joined(separator: "\t")
    }
}
