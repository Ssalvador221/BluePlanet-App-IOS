import Observation

@Observable
final class AppContainer {
    let authRepository: AuthRepository
    let loginUseCase: LoginUseCase
    let registerUseCase: RegisterUseCase
    let logoutUseCase: LogoutUseCase

    init() {
        let authRepository = FirebaseAuthRepository()
        self.authRepository = authRepository
        self.loginUseCase = LoginUseCase(repository: authRepository)
        self.registerUseCase = RegisterUseCase(repository: authRepository)
        self.logoutUseCase = LogoutUseCase(repository: authRepository)
    }
}
