import Testing
@testable import blueplanet_ios

@MainActor
struct RegisterViewModelTests {
    final class FakeAuthRepository: AuthRepository {
        var shouldSucceed = true

        func login(email: String, password: String) async throws {}
        func register(email: String, password: String) async throws {
            if !shouldSucceed {
                throw AppError.emailAlreadyInUse
            }
        }
        func logout() async throws {}
        func currentUserEmail() -> String? { nil }
    }

    @Test func registerSuccessUpdatesStateToSuccess() async {
        let viewModel = RegisterViewModel(
            registerUseCase: RegisterUseCase(repository: FakeAuthRepository())
        )
        viewModel.email = "new@blueplanet.app"
        viewModel.password = "123456"
        viewModel.confirmPassword = "123456"

        await viewModel.register()

        guard case .success = viewModel.state else {
            Issue.record("Esperava .success, obteve \(viewModel.state)")
            return
        }
    }

    @Test func registerFailureUpdatesStateToError() async {
        let repository = FakeAuthRepository()
        repository.shouldSucceed = false
        let viewModel = RegisterViewModel(registerUseCase: RegisterUseCase(repository: repository))
        viewModel.email = "new@blueplanet.app"
        viewModel.password = "123456"
        viewModel.confirmPassword = "123456"

        await viewModel.register()

        guard case .error = viewModel.state else {
            Issue.record("Esperava .error, obteve \(viewModel.state)")
            return
        }
    }

    @Test func mismatchedPasswordsUpdateStateToErrorWithoutCallingRepository() async {
        let viewModel = RegisterViewModel(
            registerUseCase: RegisterUseCase(repository: FakeAuthRepository())
        )
        viewModel.email = "new@blueplanet.app"
        viewModel.password = "123456"
        viewModel.confirmPassword = "654321"

        await viewModel.register()

        guard case .error(let message) = viewModel.state else {
            Issue.record("Esperava .error, obteve \(viewModel.state)")
            return
        }
        #expect(message == "As senhas não coincidem.")
    }
}
