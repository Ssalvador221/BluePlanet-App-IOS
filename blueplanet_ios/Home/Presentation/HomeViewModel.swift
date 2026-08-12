import Observation

@MainActor
@Observable
final class HomeViewModel {
    private(set) var state: UiState<Void> = .idle

    private let logoutUseCase: LogoutUseCase

    init(logoutUseCase: LogoutUseCase) {
        self.logoutUseCase = logoutUseCase
    }

    func logout() async {
        state = .loading
        do {
            try await logoutUseCase.execute()
            state = .success(())
        } catch {
            state = .error((error as? AppError)?.errorDescription ?? "Erro desconhecido")
        }
    }
}
