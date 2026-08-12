import Testing
@testable import blueplanet_ios

@MainActor
struct HomeViewModelTests {
    final class FakeAuthRepository: AuthRepository {
        var shouldSucceed = true

        func login(email: String, password: String) async throws {}
        func register(email: String, password: String) async throws {}
        func logout() async throws {
            if !shouldSucceed {
                throw AppError.unknown("boom")
            }
        }
        func currentUserEmail() -> String? { nil }
    }

    @Test func logoutSuccessUpdatesStateToSuccess() async {
        let viewModel = HomeViewModel(logoutUseCase: LogoutUseCase(repository: FakeAuthRepository()))

        await viewModel.logout()

        guard case .success = viewModel.state else {
            Issue.record("Esperava .success, obteve \(viewModel.state)")
            return
        }
    }

    @Test func logoutFailureUpdatesStateToError() async {
        let repository = FakeAuthRepository()
        repository.shouldSucceed = false
        let viewModel = HomeViewModel(logoutUseCase: LogoutUseCase(repository: repository))

        await viewModel.logout()

        guard case .error = viewModel.state else {
            Issue.record("Esperava .error, obteve \(viewModel.state)")
            return
        }
    }
}
