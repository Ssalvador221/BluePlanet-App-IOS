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

    private static func mapFirebaseError(_ error: Error) -> AppError {
        let nsError = error as NSError
        guard let code = AuthErrorCode(rawValue: nsError.code) else {
            return .unknown(error.localizedDescription)
        }
        switch code {
        case .wrongPassword, .userNotFound, .invalidEmail:
            return .invalidCredentials
        case .emailAlreadyInUse:
            return .emailAlreadyInUse
        case .weakPassword:
            return .weakPassword
        case .networkError:
            return .networkError
        default:
            return .unknown(error.localizedDescription)
        }
    }
}
