import Foundation

struct CaptureDescription: Equatable {

    static let maximumWords = 6
    static let maximumLength = 60

    private static let keptCharacters = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-&+'"))
    private static let trimmedCharacters = CharacterSet(charactersIn: "-'")
    private static let genericWords: Set<String> = [
        "screenshot", "screen", "shot", "image", "picture", "photo", "untitled",
        "text", "capture", "recording", "file", "document", "page", "title",
    ]
    private static let minorWords: Set<String> = ["a", "an", "and", "at", "for", "in", "of", "on", "or", "the", "to", "with"]

    let text: String

    init?(raw: String) {
        let words = CaptureDescription.words(in: raw).drop(while: CaptureDescription.isFiller)
        guard words.contains(where: CaptureDescription.isMeaningful) else { return nil }
        text = CaptureDescription.fitted(CaptureDescription.titleCased(Array(words.prefix(CaptureDescription.maximumWords))))
    }

    private static func words(in raw: String) -> [String] {
        let scalars = raw.unicodeScalars.map { keptCharacters.contains($0) ? $0 : " " }
        return String(String.UnicodeScalarView(scalars))
            .split(separator: " ")
            .map { $0.trimmingCharacters(in: trimmedCharacters) }
            .filter { $0.rangeOfCharacter(from: .alphanumerics) != nil }
    }

    private static func isMeaningful(_ word: String) -> Bool {
        word.filter(\.isLetter).count >= 2 && !genericWords.contains(word.lowercased())
    }

    private static func isFiller(_ word: String) -> Bool {
        genericWords.contains(word.lowercased()) || minorWords.contains(word.lowercased())
    }

    private static func titleCased(_ words: [String]) -> [String] {
        words.enumerated().map { index, word in
            guard word == word.lowercased() else { return word }
            guard index == 0 || !minorWords.contains(word) else { return word }
            return word.prefix(1).uppercased() + word.dropFirst()
        }
    }

    private static func fitted(_ words: [String]) -> String {
        let fittingPrefixes = words.indices
            .map { words[...$0].joined(separator: " ") }
            .filter { $0.count <= maximumLength }
        return fittingPrefixes.last ?? words.first.map { String($0.prefix(maximumLength)) } ?? ""
    }
}

enum NamingSource: String {
    case foundationModels = "foundation-models"
    case ocrHeuristic = "ocr-heuristic"
}

struct ChosenDescription: Equatable {
    let description: CaptureDescription
    let source: NamingSource

    static func preferred(modelSuggestion: String?, recognizedLines: [RecognizedLine]) -> ChosenDescription? {
        let fromModel = modelSuggestion
            .flatMap(CaptureDescription.init(raw:))
            .map { ChosenDescription(description: $0, source: .foundationModels) }
        let fromText = RecognizedLine.headline(in: recognizedLines)
            .map { ChosenDescription(description: $0, source: .ocrHeuristic) }
        return fromModel ?? fromText
    }
}
