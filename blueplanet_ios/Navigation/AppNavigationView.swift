import SwiftUI

struct AppNavigationView: View {
    @Environment(AppContainer.self) private var container
    @State private var path: [AppRoute] = []

    var body: some View {
        NavigationStack(path: $path) {
            LoginView(
                viewModel: LoginViewModel(loginUseCase: container.loginUseCase),
                onNavigateToRegister: {
                    // TODO: navegar para RegisterView quando ela existir
                },
                onLoginSuccess: {
                    // TODO: navegar para o Feed quando ele existir
                }
            )
        }
    }
}
