import Foundation

enum CaptureNamer {

    static func describe(_ fileURL: URL) async -> ChosenDescription? {
        let lines = TextRecognizer.lines(in: fileURL)
        let suggestion = await ModelNamer.suggestion(for: lines)
        return ChosenDescription.preferred(modelSuggestion: suggestion, recognizedLines: lines)
    }

    static func prewarm() {
        TextRecognizer.prewarm()
        ModelNamer.prewarm()
    }
}

final class PendingDescription: @unchecked Sendable {

    private let deadline: DispatchTime
    private let finished = DispatchGroup()
    private var described: ChosenDescription?

    init(of fileURL: URL, within budget: DispatchTimeInterval) {
        deadline = .now() + budget
        finished.enter()
        Task.detached(priority: .userInitiated) {
            self.described = await CaptureNamer.describe(fileURL)
            self.finished.leave()
        }
    }

    var result: ChosenDescription? {
        finished.wait(timeout: deadline) == .success ? described : nil
    }
}
