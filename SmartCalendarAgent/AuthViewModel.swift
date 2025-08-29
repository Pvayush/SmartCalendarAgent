import Foundation
import GoogleSignIn
import GoogleSignInSwift
import UIKit
import Combine

final class AuthViewModel: ObservableObject {
    @Published var user: GIDGoogleUser?
    @Published var accessToken: String?

    // Gmail read-only scope (safe for MVP)
    private let scopes = ["https://www.googleapis.com/auth/gmail.readonly"]

    init() {
        restore()
    }

    func signIn() {
        guard let root = UIApplication.shared.connectedScenes
            .compactMap({ ($0 as? UIWindowScene)?.keyWindow })
            .first?.rootViewController else { return }

        GIDSignIn.sharedInstance.signIn(withPresenting: root, hint: nil, additionalScopes: scopes) { [weak self] result, error in
            if let user = result?.user, error == nil {
                self?.user = user
                self?.accessToken = user.accessToken.tokenString
            } else {
                print("Sign-in error:", error?.localizedDescription ?? "unknown")
            }
        }
    }

    func signOut() {
        GIDSignIn.sharedInstance.signOut()
        self.user = nil
        self.accessToken = nil
    }

    private func restore() {
        GIDSignIn.sharedInstance.restorePreviousSignIn { [weak self] user, error in
            if let user = user, error == nil {
                self?.user = user
                self?.accessToken = user.accessToken.tokenString
            }
        }
    }

    func refreshTokenIfNeeded(completion: @escaping (String?) -> Void) {
        guard let user = user else { completion(nil); return }
        user.refreshTokensIfNeeded { [weak self] usr, err in
            if let token = usr?.accessToken.tokenString, err == nil {
                self?.accessToken = token
                completion(token)
            } else {
                completion(nil)
            }
        }
    }
}
