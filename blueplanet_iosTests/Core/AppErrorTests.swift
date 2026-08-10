import Testing
@testable import blueplanet_ios

struct AppErrorTests {
    @Test func invalidCredentialsHasPortugueseMessage() {
        #expect(AppError.invalidCredentials.errorDescription == "Email ou senha inválidos.")
    }

    @Test func emailAlreadyInUseHasPortugueseMessage() {
        #expect(AppError.emailAlreadyInUse.errorDescription == "Email já utilizado, utilize outro email!")
    }

    @Test func weakPasswordHasPortugueseMessage() {
        #expect(AppError.weakPassword.errorDescription == "A senha deve ter pelo menos 6 caracteres.")
    }

    @Test func unknownWrapsUnderlyingMessage() {
        #expect(AppError.unknown("boom").errorDescription == "Algo deu errado: boom")
    }

    @Test func networkErrorHasPortugueseMessage() {
        #expect(AppError.networkError.errorDescription == "Sem conexão com a internet. Tente novamente.")
    }
}
