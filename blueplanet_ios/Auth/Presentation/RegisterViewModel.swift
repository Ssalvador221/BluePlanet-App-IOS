import Observation

@MainActor
@Observable
final class RegisterViewModel {
    var email: String = ""
    var password: String = ""
    var confirmPassword: String = ""
    private(set) var state: UiState<Void> = .idle

    private let registerUseCase: RegisterUseCase

    init(registerUseCase: RegisterUseCase) {
        self.registerUseCase = registerUseCase
    }

    private var passwordsMatch: Bool {
        !password.isEmpty && password == confirmPassword
    }

    func register() async {
        guard passwordsMatch else {
            state = .error("As senhas não coincidem.")
            return
        }
        state = .loading
        do {
            try await registerUseCase.execute(email: email, password: password)
            state = .success(())
        } catch {
            state = .error((error as? AppError)?.errorDescription ?? "Erro desconhecido")
        }
    }
}
