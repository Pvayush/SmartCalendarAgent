import Foundation

struct Email: Identifiable, Hashable {
    let id: String
    let subject: String
    let from: String
    let date: Date
    let snippet: String
    let bodyPreview: String
}

struct TaskCandidate: Identifiable, Hashable {
    let id = UUID()
    let emailID: String
    let title: String
    let due: Date?
    let confidence: Double
}
