import Foundation

final class GmailService {
    struct GmailListResponse: Decodable {
        let messages: [GmailMessageRef]?
        let nextPageToken: String?
        struct GmailMessageRef: Decodable { let id: String; let threadId: String }
    }
    struct GmailMessage: Decodable {
        let id: String
        let snippet: String?
        let payload: Payload?
        struct Payload: Decodable {
            let headers: [Header]?
            let parts: [Part]?
            struct Header: Decodable { let name: String; let value: String }
            struct Part: Decodable {
                let mimeType: String?
                let body: Body?
                let parts: [Part]?
                struct Body: Decodable { let data: String? } 
            }
        }
    }

    private let base = "https://gmail.googleapis.com/gmail/v1/users/me"
    private let json = ["Accept": "application/json"]

    func listInbox(accessToken: String, max: Int = 15, query: String = "label:INBOX newer_than:30d") async throws -> [String] {

        var comps = URLComponents(string: "\(base)/messages")!
        comps.queryItems = [
            .init(name: "maxResults", value: "\(max)"),
            .init(name: "q", value: query)
        ]
        var req = URLRequest(url: comps.url!)
        req.httpMethod = "GET"
        req.allHTTPHeaderFields = json.merging(["Authorization": "Bearer \(accessToken)"]) { $1 }
        let (data, _) = try await URLSession.shared.data(for: req)
        let res = try JSONDecoder().decode(GmailListResponse.self, from: data)
        return res.messages?.map { $0.id } ?? []
    }

    func getMessage(accessToken: String, id: String) async throws -> GmailMessage {
 
        var comps = URLComponents(string: "\(base)/messages/\(id)")!
        comps.queryItems = [ .init(name: "format", value: "full") ]
        var req = URLRequest(url: comps.url!)
        req.httpMethod = "GET"
        req.allHTTPHeaderFields = json.merging(["Authorization": "Bearer \(accessToken)"]) { $1 }
        let (data, _) = try await URLSession.shared.data(for: req)
        return try JSONDecoder().decode(GmailMessage.self, from: data)
    }

    func header(_ name: String, in msg: GmailMessage) -> String {
        msg.payload?.headers?.first(where: { $0.name.caseInsensitiveCompare(name) == .orderedSame })?.value ?? ""
    }

    func decodeBody(from payload: GmailService.GmailMessage.Payload?) -> String {
        guard let payload else { return "" }

        func decode(_ data: String?) -> String {
            guard let data else { return "" }
            let base64 = data
                .replacingOccurrences(of: "-", with: "+")
                .replacingOccurrences(of: "_", with: "/")
            guard let d = Data(base64Encoded: base64, options: .ignoreUnknownCharacters),
                  let s = String(data: d, encoding: .utf8) else { return "" }
            return s
        }
        func findText(_ p: GmailMessage.Payload.Part?) -> String {
            guard let p else { return "" }
            if let mt = p.mimeType, mt.contains("text/plain") { return decode(p.body?.data) }
            for child in p.parts ?? [] {
                let v = findText(child)
                if !v.isEmpty { return v }
            }
            if let mt = p.mimeType, mt.contains("text/html") {
                let html = decode(p.body?.data)
                return html.replacingOccurrences(of: "<[^>]+>", with: " ", options: .regularExpression)
            }
            return ""
        }
        
        
        for part in payload.parts ?? [] {
            let v = findText(part)
            if !v.isEmpty { return v }
        }
        return ""
    }
}
