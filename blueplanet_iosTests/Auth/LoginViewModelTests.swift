import Testing
@testable import blueplanet_ios

// Estes testes ficam desabilitados (.disabled) até LoginUseCase.execute() e
// LoginViewModel.login() serem implementados de verdade — hoje ambos são
// "moldes" com fatalError. Remova o trait .disabled de cada teste conforme
// for preenchendo a lógica real.
@MainActor
struct LoginViewModelTests {
    final class FakeAuthRepository: AuthRepository {
        var shouldSucceed = true

        func login(email: String, password: String) async throws {
            if !shouldSucceed {
                throw AppError.invalidCredentials
            }
        }
    }

    @Test(.disabled("LoginUseCase.execute() e LoginViewModel.login() ainda são moldes (fatalError) — habilite depois de implementá-los"))
    func loginSuccessUpdatesStateToSuccess() async {
        let viewModel = LoginViewModel(
            loginUseCase: LoginUseCase(repository: FakeAuthRepository())
        )
        viewModel.email = "user@blueplanet.app"
        viewModel.password = "123456"

        await viewModel.login()

        guard case .success = viewModel.state else {
            Issue.record("Esperava .success, obteve \(viewModel.state)")
            return
        }
    }

    @Test(.disabled("LoginUseCase.execute() e LoginViewModel.login() ainda são moldes (fatalError) — habilite depois de implementá-los"))
    func loginFailureUpdatesStateToError() async {
        let repository = FakeAuthRepository()
        repository.shouldSucceed = false
        let viewModel = LoginViewModel(loginUseCase: LoginUseCase(repository: repository))
        viewModel.email = "user@blueplanet.app"
        viewModel.password = "wrong"

        await viewModel.login()

        guard case .error = viewModel.state else {
            Issue.record("Esperava .error, obteve \(viewModel.state)")
            return
        }
    }
}
