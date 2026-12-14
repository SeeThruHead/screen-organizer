import Foundation

struct Check {
    let name: String
    let actual: String?
    let expected: String?

    var passed: Bool { actual == expected }
}

func described(_ raw: String) -> String? {
    CaptureDescription(raw: raw)?.text
}

func line(_ text: String, height: Double, top: Double) -> RecognizedLine {
    RecognizedLine(text: text, height: height, top: top)
}

let screenshot = "Screenshot 2026-12-14 at 1.02.03 PM"
let loginPage = CaptureDescription(raw: "login page")
let headlineLines = [
    line("File Edit View Window Help", height: 0.01, top: 0.0),
    line("Quarterly budget review", height: 0.05, top: 0.2),
    line("https://example.com/budget", height: 0.05, top: 0.1),
    line("Totals by month and category", height: 0.02, top: 0.3),
]

let checks = [
    Check(name: "keeps a plain description", actual: described("Pull request review"), expected: "Pull Request Review"),
    Check(name: "drops slashes and colons", actual: described("Build: main/feature failed"), expected: "Build Main Feature Failed"),
    Check(name: "caps the word count", actual: described("one two three four five six seven eight"), expected: "One Two Three Four Five Six"),
    Check(name: "caps the length", actual: described(String(repeating: "abcdefghij ", count: 7)).map { String($0.count) }, expected: "54"),
    Check(name: "cuts a single overlong word", actual: described(String(repeating: "a", count: 80)).map { String($0.count) }, expected: "60"),
    Check(name: "drops leading filler", actual: described("Screenshot of the Xcode build log"), expected: "Xcode Build Log"),
    Check(name: "keeps minor words lowercase", actual: described("list of open tickets"), expected: "List of Open Tickets"),
    Check(name: "keeps acronyms and mixed case", actual: described("macOS PDF export"), expected: "macOS PDF Export"),
    Check(name: "rejects generic words alone", actual: described("Screenshot image"), expected: nil),
    Check(name: "rejects punctuation and digits", actual: described("12:30 / -- 4"), expected: nil),
    Check(name: "turns odd whitespace into plain spaces", actual: described("Release\u{202F}notes\tdraft"), expected: "Release Notes Draft"),
    Check(
        name: "puts the description after the timestamp",
        actual: DescribedName.baseName(for: screenshot + "_opt", describedAs: loginPage, processedSuffix: "_opt"),
        expected: screenshot + " - Login Page_opt"
    ),
    Check(
        name: "replaces an earlier description",
        actual: DescribedName.baseName(for: screenshot + " - Old Name_opt", describedAs: loginPage, processedSuffix: "_opt"),
        expected: screenshot + " - Login Page_opt"
    ),
    Check(
        name: "matches 24 hour timestamps",
        actual: DescribedName.timestampStem(of: "Screenshot 2026-12-14 at 13.02.03 - Old"),
        expected: "Screenshot 2026-12-14 at 13.02.03"
    ),
    Check(
        name: "appends to a name without a timestamp",
        actual: DescribedName.baseName(for: "invoice", describedAs: loginPage, processedSuffix: "_opt"),
        expected: "invoice - Login Page"
    ),
    Check(
        name: "keeps the plain name without a description",
        actual: DescribedName.baseName(for: screenshot + "_opt", describedAs: nil, processedSuffix: "_opt"),
        expected: screenshot + "_opt"
    ),
    Check(
        name: "prefers the model's suggestion",
        actual: ChosenDescription.preferred(modelSuggestion: "Budget spreadsheet", recognizedLines: headlineLines)?.description.text,
        expected: "Budget Spreadsheet"
    ),
    Check(
        name: "falls back to the largest title-like line",
        actual: ChosenDescription.preferred(modelSuggestion: nil, recognizedLines: headlineLines)?.description.text,
        expected: "Quarterly Budget Review"
    ),
    Check(
        name: "falls back when the model's suggestion is unusable",
        actual: ChosenDescription.preferred(modelSuggestion: "Screenshot", recognizedLines: headlineLines)?.source.rawValue,
        expected: NamingSource.ocrHeuristic.rawValue
    ),
    Check(
        name: "takes a one word heading with a number",
        actual: RecognizedLine.headline(in: [line("Invoice #4821", height: 0.04, top: 0.1), line("Billed to Acme", height: 0.02, top: 0.2)])?.text,
        expected: "Invoice 4821"
    ),
    Check(
        name: "gives up without text",
        actual: ChosenDescription.preferred(modelSuggestion: nil, recognizedLines: [])?.description.text,
        expected: nil
    ),
    Check(
        name: "excerpts lines top to bottom",
        actual: RecognizedLine.excerpt(of: headlineLines, limit: 40),
        expected: "File Edit View Window Help\nhttps://examp"
    ),
]

checks.forEach { print(($0.passed ? "ok    " : "FAIL  ") + $0.name + ($0.passed ? "" : ": got \($0.actual ?? "nil"), expected \($0.expected ?? "nil")")) }
let failures = checks.filter { !$0.passed }
print("\(checks.count - failures.count) of \(checks.count) passed")
exit(failures.isEmpty ? 0 : 1)
