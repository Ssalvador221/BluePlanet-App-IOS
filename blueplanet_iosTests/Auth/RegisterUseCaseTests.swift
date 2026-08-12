import Testing
@testable import blueplanet_ios

struct RegisterUseCaseTests {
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

    @Test func executeCallsRepositoryRegisterAndSucceeds() async throws {
        let useCase = RegisterUseCase(repository: FakeAuthRepository())
        try await useCase.execute(email: "new@blueplanet.app", password: "123456")
    }

    @Test func executePropagatesRepositoryError() async {
        let repository = FakeAuthRepository()
        repository.shouldSucceed = false
        let useCase = RegisterUseCase(repository: repository)

        do {
            try await useCase.execute(email: "new@blueplanet.app", password: "123456")
            Issue.record("Esperava erro, mas execute() não lançou")
        } catch {
            #expect(error as? AppError == .emailAlreadyInUse)
        }
    }
}
