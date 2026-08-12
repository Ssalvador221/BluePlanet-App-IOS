import FirebaseAuth

final class FirebaseAuthRepository: AuthRepository {

    // LogIn user.
    func login(email: String, password: String) async throws {
        do {
            try await Auth.auth().signIn(withEmail: email, password: password)
        } catch {
            throw Self.mapFirebaseError(error)
        }
    }

    // SignUp a new user.
    func register(email: String, password: String) async throws {
        do {
            try await Auth.auth().createUser(withEmail: email, password: password)
        } catch {
            throw Self.mapFirebaseError(error)
        }
    }

    // Logout user.
    func logout() async throws {
        do {
            try Auth.auth().signOut()
        } catch {
            throw AppError.unknown(error.localizedDescription)
        }
    }

    // Current signed-in user's email, if any (backed by Firebase's locally cached session).
    func currentUserEmail() -> String? {
        Auth.auth().currentUser?.email
    }

    static func mapFirebaseError(_ error: Error) -> AppError {
        let nsError = error as NSError
        guard let code = AuthErrorCode(rawValue: nsError.code) else {
            return .unknown(error.localizedDescription)
        }
        switch code {
        case .wrongPassword, .userNotFound, .invalidEmail, .invalidCredential, .userDisabled:
            return .invalidCredentials
        case .emailAlreadyInUse:
            return .emailAlreadyInUse
        case .weakPassword:
            return .weakPassword
        case .networkError:
            return .networkError
        case .tooManyRequests:
            // Rate-limiting, not connectivity — .networkError's PT-BR copy ("Sem conexão com a
            // internet") would be misleading here, so this is deliberately mapped to .unknown
            // rather than left to fall into the default case unhandled.
            return .unknown(error.localizedDescription)
        default:
            return .unknown(error.localizedDescription)
        }
    }
}
