import Foundation
import AuthenticationServices
import Observation

/// Authentication via **Sign in with Apple only** — the app never asks for a
/// password, email, or third-party login, which minimises the personal data we
/// handle (GDPR data-minimisation) and meets Apple's requirement that apps using
/// third-party/social login also offer Sign in with Apple.
///
/// The credential's stable `user` identifier is kept in the Keychain so the
/// session survives relaunches; on launch we re-validate it with
/// `getCredentialState` and sign the user out if Apple revoked it.
@MainActor
@Observable
final class AuthenticationService: NSObject {
    enum State: Equatable {
        case unknown        // still checking on launch
        case signedOut
        case signedIn(userID: String)
    }

    private(set) var state: State = .unknown
    private(set) var lastError: String?

    private let keychain: KeychainStore
    private let provider = ASAuthorizationAppleIDProvider()
    private static let userIDKey = "appleUserID"

    /// Surfaced so the sign-in screen can pass profile details (name/email) to
    /// the model when a brand-new user signs in for the first time.
    var onSignIn: ((_ userID: String, _ fullName: PersonNameComponents?, _ email: String?) -> Void)?

    init(keychain: KeychainStore = KeychainStore()) {
        self.keychain = keychain
        super.init()
    }

    var isSignedIn: Bool { if case .signedIn = state { return true } else { return false } }
    var storedUserID: String? { keychain.string(for: Self.userIDKey) }

    /// Re-validates any stored credential on launch. Apple may have revoked it
    /// (e.g. the user removed the app from their Apple ID), in which case we sign out.
    func restoreSession() async {
        guard let userID = storedUserID else { state = .signedOut; return }
        let credentialState = try? await provider.credentialState(forUserID: userID)
        switch credentialState {
        case .authorized:
            state = .signedIn(userID: userID)
        default:
            signOut()
        }
    }

    /// Configures an `ASAuthorizationAppleIDRequest`. Wire to `SignInWithAppleButton`.
    func configureRequest(_ request: ASAuthorizationAppleIDRequest) {
        request.requestedScopes = [.fullName, .email]
    }

    /// Handles the result delivered by `SignInWithAppleButton`'s completion.
    func handle(_ result: Result<ASAuthorization, Error>) {
        switch result {
        case .success(let authorization):
            guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential else {
                lastError = "Unexpected credential type."
                return
            }
            persist(credential)
        case .failure(let error):
            // User cancellation isn't an error worth surfacing.
            if (error as? ASAuthorizationError)?.code != .canceled {
                lastError = error.localizedDescription
            }
        }
    }

    func signOut() {
        keychain.remove(Self.userIDKey)
        state = .signedOut
    }

    /// Full local sign-out used by "Delete account": clears the stored credential.
    /// (Community data is anonymous and unlinkable, so there's nothing user-scoped
    /// to delete server-side; see PRIVACY.md.)
    func deleteCredential() {
        signOut()
    }

    private func persist(_ credential: ASAuthorizationAppleIDCredential) {
        let userID = credential.user
        keychain.set(userID, for: Self.userIDKey)
        state = .signedIn(userID: userID)
        // Name/email are only provided on the *first* authorization — forward them
        // so the profile can capture them once.
        onSignIn?(userID, credential.fullName, credential.email)
    }
}
