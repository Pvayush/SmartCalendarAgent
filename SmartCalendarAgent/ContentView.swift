import SwiftUI
import GoogleSignInSwift


struct ContentView: View {
    @StateObject private var auth = AuthViewModel()
    @State private var emails: [Email] = []
    @State private var tasks: [TaskCandidate] = []
    private let gmail = GmailService()
    private let nlp = NLPTaskExtractor()
    private let classifier = RelevanceClassifier()
    private let ek = EventKitManager()

    var body: some View {
        NavigationStack {
            if auth.user == nil {
                VStack(spacing: 24) {
                    Text("SmartCalendarAgent")
                        .font(.largeTitle).bold()
                    Text("Sign in with Google to scan your inbox for tasks.")
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)
                    GoogleSignInButton {
                        auth.signIn()
                    }
                    .frame(height: 50)
                    .padding(.horizontal, 24)
                }
            } else {
                List {
                    Section("Suggested Tasks") {
                        ForEach(tasks) { task in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(task.title)
                                    .font(.headline)
                                HStack {
                                    if let due = task.due {
                                        Text("Due: \(due.formatted(date: .abbreviated, time: .shortened))")
                                    }
                                    Spacer()
                                    Text("Conf: \(Int(task.confidence * 100))%")
                                }
                                .font(.caption)
                                Button("Add to Calendar") {
                                    ek.requestWriteAccess { state in
                                        if state == .authorized {
                                            let when = task.due ?? Date().addingTimeInterval(3600) // default in 1h
                                            try? ek.addEvent(title: task.title, when: when)
                                        }
                                    }
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Sign out") { auth.signOut() }
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Refresh") { Task { await refresh() } }
                    }
                }
                .task { await refresh() }
                .navigationTitle("SmartCalendarAgent")
            }
        }
    }

    private func refresh() async {
        guard let token = await withCheckedContinuation({ cont in
            auth.refreshTokenIfNeeded { cont.resume(returning: $0) }
        }) else { return }

        do {
            let ids = try await gmail.listInbox(accessToken: token)
            var newEmails: [Email] = []
            for id in ids {
                let m = try await gmail.getMessage(accessToken: token, id: id)
                let subj = gmail.header("Subject", in: m)
                let from = gmail.header("From", in: m)
                let dateStr = gmail.header("Date", in: m)
                let date = DateFormatter.rfc2822.date(from: dateStr) ?? Date()
                let body = gmail.decodeBody(from: m.payload)
                let email = Email(id: m.id,
                                  subject: subj,
                                  from: from,
                                  date: date,
                                  snippet: m.snippet ?? "",
                                  bodyPreview: String(body.prefix(200)))
                newEmails.append(email)
            }
            emails = newEmails


            var cands: [TaskCandidate] = []
            for e in emails {
              
                let (relevant, baseConf) = classifier.isRelevant([e.subject, e.bodyPreview].joined(separator: "\n"))
                if relevant {
                    let found = nlp.extractTasks(from: [e.subject, e.bodyPreview].joined(separator: ". "), emailID: e.id)
        
                    cands += found.map { TaskCandidate(emailID: $0.emailID, title: $0.title, due: $0.due, confidence: (0.5 * baseConf + 0.5 * $0.confidence)) }
                }
            }

            tasks = Array(Set(cands)).sorted { $0.confidence > $1.confidence }.prefix(20).map { $0 }
        } catch {
            print("Refresh error:", error)
        }
    }
}

fileprivate extension DateFormatter {
    static let rfc2822: DateFormatter = {
        let df = DateFormatter()
        df.locale = Locale(identifier: "en_US_POSIX")
        df.dateFormat = "EEE, dd MMM yyyy HH:mm:ss Z"
        return df
    }()
}
