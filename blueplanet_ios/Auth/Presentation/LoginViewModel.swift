import Observation

@MainActor
@Observable
final class LoginViewModel {
    var email: String = ""
    var password: String = ""
    private(set) var state: UiState<Void> = .idle

    private let loginUseCase: LoginUseCase

    init(loginUseCase: LoginUseCase) {
        self.loginUseCase = loginUseCase
    }

    func login() async {
        state = .loading
        do {
            try await loginUseCase.execute(email: email, password: password)
            state = .success(())
        } catch {
            state = .error((error as? AppError)?.errorDescription ?? "Erro desconhecido")
        }
    }
}
