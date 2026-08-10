import Observation

@Observable
final class AppContainer {
    let authRepository: AuthRepository
    let loginUseCase: LoginUseCase

    init() {
        let authRepository = FirebaseAuthRepository()
        self.authRepository = authRepository
        self.loginUseCase = LoginUseCase(repository: authRepository)
    }
}
