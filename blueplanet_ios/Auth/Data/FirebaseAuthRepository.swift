import FirebaseAuth

final class FirebaseAuthRepository: AuthRepository {
    func login(email: String, password: String) async throws {
        // TODO: usar Auth.auth().signIn(withEmail:password:) (async/await) e mapear
        // os erros do Firebase (AuthErrorCode) para casos de AppError antes de
        // relançar (ex.: .wrongPassword/.userNotFound -> AppError.invalidCredentials).
        fatalError("not implemented")
    }
}
