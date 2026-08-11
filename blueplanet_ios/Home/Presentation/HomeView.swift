import SwiftUI

struct HomeView: View {
    @State private var viewModel: HomeViewModel
    private let email: String
    private let onLogout: () -> Void

    init(viewModel: HomeViewModel, email: String, onLogout: @escaping () -> Void) {
        self._viewModel = State(initialValue: viewModel)
        self.email = email
        self.onLogout = onLogout
    }

    var body: some View {
        VStack(spacing: 24) {
            PlanetOrbitView(planetDiameter: 80, rocketSize: 18, orbitGap: 16, orbitDuration: 4)

            Text("Logado como \(email)")
                .font(.headline)

            if case .error(let message) = viewModel.state {
                Text(message)
                    .foregroundStyle(.red)
                    .font(.footnote)
            }

            Button {
                Task { await viewModel.logout() }
            } label: {
                if case .loading = viewModel.state {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                } else {
                    Text("Sair")
                        .frame(maxWidth: .infinity)
                }
            }
            .buttonStyle(.borderedProminent)
            .disabled(viewModel.state.isLoading)
        }
        .padding()
        .onChange(of: viewModel.state.isSuccess) { _, isSuccess in
            if isSuccess {
                onLogout()
            }
        }
    }
}

#Preview {
    struct PreviewAuthRepository: AuthRepository {
        func login(email: String, password: String) async throws {}
        func register(email: String, password: String) async throws {}
        func logout() async throws {}
        func currentUserEmail() -> String? { nil }
    }
    return HomeView(
        viewModel: HomeViewModel(logoutUseCase: LogoutUseCase(repository: PreviewAuthRepository())),
        email: "user@blueplanet.app",
        onLogout: {}
    )
}
