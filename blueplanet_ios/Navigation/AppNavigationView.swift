import SwiftUI

private enum RootPhase: Equatable {
    case splash
    case auth
    case home(String)
}

struct AppNavigationView: View {
    @Environment(AppContainer.self) private var container
    @State private var phase: RootPhase = .splash
    @State private var path: [AppRoute] = []

    var body: some View {
        switch phase {
        case .splash:
            SplashView {
                phase = container.authRepository.currentUserEmail().map { .home($0) } ?? .auth
            }

        case .home(let email):
            HomeView(
                viewModel: HomeViewModel(logoutUseCase: container.logoutUseCase),
                email: email,
                onLogout: {
                    path = []
                    phase = .auth
                }
            )

        case .auth:
            NavigationStack(path: $path) {
                LoginView(
                    viewModel: LoginViewModel(loginUseCase: container.loginUseCase),
                    onNavigateToRegister: {
                        path.append(.register)
                    },
                    onLoginSuccess: {
                        enterHome()
                    }
                )
                .navigationDestination(for: AppRoute.self) { route in
                    switch route {
                    case .register:
                        RegisterView(
                            viewModel: RegisterViewModel(registerUseCase: container.registerUseCase),
                            onRegisterSuccess: {
                                enterHome()
                            }
                        )
                    }
                }
            }
        }
    }

    private func enterHome() {
        path = []
        phase = .home(container.authRepository.currentUserEmail() ?? "")
    }
}
