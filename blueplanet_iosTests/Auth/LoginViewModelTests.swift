import Testing
@testable import blueplanet_ios

// NOTE: estes testes vão crashar (fatalError) até LoginViewModel.login() ser
// implementado de verdade — isso é esperado, é o "molde" a ser preenchido.
// Não rode com `xcodebuild test` até implementar login(); até lá, valide o
// scaffold só com `xcodebuild build` (compilação).
struct LoginViewModelTests {
    final class FakeAuthRepository: AuthRepository {
        var shouldSucceed = true

        func login(email: String, password: String) async throws {
            if !shouldSucceed {
                throw AppError.invalidCredentials
            }
        }
    }

    @Test func loginSuccessUpdatesStateToSuccess() async {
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

    @Test func loginFailureUpdatesStateToError() async {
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
