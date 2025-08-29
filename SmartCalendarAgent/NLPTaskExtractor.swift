import Foundation
import NaturalLanguage

enum TaskHeuristic {

    static let cues = [
        "please", "action required", "reminder", "due", "by eod", "by end of day",
        "asap", "review", "submit", "schedule", "follow up", "complete", "approve"
    ]
}

final class NLPTaskExtractor {
  
    func extractTasks(from text: String, emailID: String) -> [TaskCandidate] {
    
        let tokenizer = NLTokenizer(unit: .sentence)
        tokenizer.string = text
        var results: [TaskCandidate] = []

        tokenizer.enumerateTokens(in: text.startIndex..<text.endIndex) { range, _ in
            let sentence = String(text[range]).trimmingCharacters(in: .whitespacesAndNewlines)
            guard sentence.count >= 6 else { return true }


            let likelyVerbStart = startsWithVerb(sentence)

            let hasCue = TaskHeuristic.cues.contains { sentence.lowercased().contains($0) }

   
            let score = (likelyVerbStart ? 0.6 : 0.0) + (hasCue ? 0.4 : 0.0)

            let due = detectDate(in: sentence)

            if score >= 0.5 {
                results.append(TaskCandidate(emailID: emailID, title: sentence, due: due, confidence: min(score, 1.0)))
            }
            return true
        }
        return results
    }

    private func startsWithVerb(_ sentence: String) -> Bool {
        let tagger = NLTagger(tagSchemes: [.lexicalClass, .nameType])
        tagger.string = sentence
        let range = sentence.startIndex..<sentence.endIndex
        let (tag, _) = tagger.tag(at: range.lowerBound, unit: .word, scheme: .lexicalClass)
        return tag == .verb
    }

    private func detectDate(in sentence: String) -> Date? {
        guard let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.date.rawValue) else { return nil }
        let range = NSRange(sentence.startIndex..<sentence.endIndex, in: sentence)
        let match = detector.firstMatch(in: sentence, options: [], range: range)
        return match?.date
    }
}
