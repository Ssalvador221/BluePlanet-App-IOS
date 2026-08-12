import Testing
@testable import blueplanet_ios

struct LoginUseCaseTests {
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

    @Test func executeCallsRepositoryLoginAndSucceeds() async throws {
        let useCase = LoginUseCase(repository: FakeAuthRepository())
        try await useCase.execute(email: "user@blueplanet.app", password: "123456")
    }

    @Test func executePropagatesRepositoryError() async {
        let repository = FakeAuthRepository()
        repository.shouldSucceed = false
        let useCase = LoginUseCase(repository: repository)

        do {
            try await useCase.execute(email: "user@blueplanet.app", password: "wrong")
            Issue.record("Esperava erro, mas execute() não lançou")
        } catch {
            #expect(error as? AppError == .invalidCredentials)
        }
    }
}
