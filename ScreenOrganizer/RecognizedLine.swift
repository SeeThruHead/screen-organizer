import Foundation

struct RecognizedLine: Equatable {

    private static let maximumTitleLength = 80
    private static let minimumLetterShare = 0.5
    private static let heightSteps = 200.0

    let text: String
    let height: Double
    let top: Double

    static func headline(in lines: [RecognizedLine]) -> CaptureDescription? {
        lines
            .filter(\.readsLikeTitle)
            .sorted { $0.prominence > $1.prominence }
            .lazy
            .compactMap { CaptureDescription(raw: $0.text) }
            .first
    }

    static func excerpt(of lines: [RecognizedLine], limit: Int) -> String {
        String(lines.sorted { $0.top < $1.top }.map(\.text).joined(separator: "\n").prefix(limit))
    }

    private var prominence: (Double, Double) {
        ((height * RecognizedLine.heightSteps).rounded(), -top)
    }

    private var readsLikeTitle: Bool {
        guard !text.contains("://") else { return false }
        guard text.count <= RecognizedLine.maximumTitleLength else { return false }
        guard letterShare >= RecognizedLine.minimumLetterShare else { return false }
        return hasSubstantialWord
    }

    private var letterShare: Double {
        Double(text.filter(\.isLetter).count) / Double(max(text.count, 1))
    }

    private var hasSubstantialWord: Bool {
        text.split(whereSeparator: { !$0.isLetter }).contains { $0.count >= 3 }
    }
}
