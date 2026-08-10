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
        // TODO: implementar o fluxo real:
        // 1. state = .loading
        // 2. try await loginUseCase.execute(email: email, password: password)
        // 3. sucesso: state = .success(())
        // 4. erro: state = .error((error as? AppError)?.errorDescription ?? "Erro desconhecido")
        fatalError("not implemented")
    }
}
