import Testing
@testable import blueplanet_ios

@MainActor
struct LoginViewModelTests {
    final class FakeAuthRepository: AuthRepository {
        var shouldSucceed = true

        func login(email: String, password: String) async throws {
            if !shouldSucceed {
                throw AppError.invalidCredentials
            }
        }
        func register(email: String, password: String) async throws {}
        func logout() async throws {}
        func currentUserEmail() -> String? { nil }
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
