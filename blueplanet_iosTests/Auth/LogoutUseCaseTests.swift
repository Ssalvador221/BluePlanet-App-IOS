import Testing
@testable import blueplanet_ios

struct LogoutUseCaseTests {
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

    @Test func executeCallsRepositoryLogoutAndSucceeds() async throws {
        let useCase = LogoutUseCase(repository: FakeAuthRepository())
        try await useCase.execute()
    }

    @Test func executePropagatesRepositoryError() async {
        let repository = FakeAuthRepository()
        repository.shouldSucceed = false
        let useCase = LogoutUseCase(repository: repository)

        do {
            try await useCase.execute()
            Issue.record("Esperava erro, mas execute() não lançou")
        } catch {
            #expect(error as? AppError == .unknown("boom"))
        }
    }
}
