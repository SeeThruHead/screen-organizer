import Foundation
import FoundationModels

enum ModelNamer {

    private static let excerptLimit = 1500

    static func suggestion(for lines: [RecognizedLine]) async -> String? {
        guard !lines.isEmpty else { return nil }
        guard #available(macOS 26, *) else { return nil }
        return await FoundationModelNamer.suggestion(for: RecognizedLine.excerpt(of: lines, limit: excerptLimit))
    }

    static func prewarm() {
        guard #available(macOS 26, *) else { return }
        FoundationModelNamer.prewarm()
    }
}

@available(macOS 26, *)
private enum FoundationModelNamer {

    private static let instructions = """
        You name screenshots and documents so they are easy to find later. \
        Given the text found in one, reply with a title of 2 to 6 words that says what it shows: \
        the app, page, topic or task. Do not include dates, times, file extensions or quotes.
        """

    private static let nameProperty = "name"

    static func suggestion(for excerpt: String) async -> String? {
        guard SystemLanguageModel.default.isAvailable else { return nil }
        guard let schema = try? nameSchema() else { return nil }
        let session = LanguageModelSession(instructions: instructions)
        let prompt = "Text found in the capture:\n\(excerpt)"
        let response = try? await session.respond(to: prompt, schema: schema, options: GenerationOptions(sampling: .greedy))
        return try? response?.content.value(String.self, forProperty: nameProperty)
    }

    static func prewarm() {
        guard SystemLanguageModel.default.isAvailable else { return }
        LanguageModelSession(instructions: instructions).prewarm()
    }

    private static func nameSchema() throws -> GenerationSchema {
        let name = DynamicGenerationSchema.Property(
            name: nameProperty,
            description: "A title of 2 to 6 words describing what the capture shows",
            schema: DynamicGenerationSchema(type: String.self)
        )
        return try GenerationSchema(root: DynamicGenerationSchema(name: "CaptureName", properties: [name]), dependencies: [])
    }
}
