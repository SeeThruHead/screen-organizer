import Foundation

struct DescribedName: Equatable {

    static let separator = " - "

    private static let timestampPattern = #"\d{4}-\d{2}-\d{2} at \d{1,2}\.\d{2}\.\d{2}(\s[AP]M)?"#

    let stem: String
    let description: CaptureDescription
    let processedSuffix: String

    init(originalBaseName: String, description: CaptureDescription, processedSuffix: String) {
        let hasSuffix = originalBaseName.hasSuffix(processedSuffix)
        let unsuffixed = hasSuffix ? String(originalBaseName.dropLast(processedSuffix.count)) : originalBaseName
        self.stem = DescribedName.timestampStem(of: unsuffixed) ?? unsuffixed
        self.description = description
        self.processedSuffix = hasSuffix ? processedSuffix : ""
    }

    var baseName: String {
        stem + DescribedName.separator + description.text + processedSuffix
    }

    static func baseName(for originalBaseName: String, describedAs description: CaptureDescription?, processedSuffix: String) -> String {
        description
            .map { DescribedName(originalBaseName: originalBaseName, description: $0, processedSuffix: processedSuffix).baseName }
            ?? originalBaseName
    }

    static func timestampStem(of baseName: String) -> String? {
        baseName
            .range(of: timestampPattern, options: .regularExpression)
            .map { String(baseName[..<$0.upperBound]) }
    }
}
