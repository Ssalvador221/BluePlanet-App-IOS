import SwiftUI

struct LoginView: View {
    @State private var viewModel: LoginViewModel
    private let onNavigateToRegister: () -> Void

    init(viewModel: LoginViewModel, onNavigateToRegister: @escaping () -> Void) {
        self._viewModel = State(initialValue: viewModel)
        self.onNavigateToRegister = onNavigateToRegister
    }

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "globe")
                .imageScale(.large)
                .foregroundStyle(.tint)

            Text("BluePlanet")
                .font(.largeTitle.bold())

            TextField("Email", text: $viewModel.email)
                .textInputAutocapitalization(.never)
                .keyboardType(.emailAddress)
                .textFieldStyle(.roundedBorder)

            SecureField("Senha", text: $viewModel.password)
                .textFieldStyle(.roundedBorder)

            if case .error(let message) = viewModel.state {
                Text(message)
                    .foregroundStyle(.red)
                    .font(.footnote)
            }

            Button {
                Task { await viewModel.login() }
            } label: {
                if case .loading = viewModel.state {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                } else {
                    Text("Entrar")
                        .frame(maxWidth: .infinity)
                }
            }
            .buttonStyle(.borderedProminent)
            .disabled(viewModel.email.isEmpty || viewModel.password.isEmpty)

            Button("Criar conta", action: onNavigateToRegister)
                .buttonStyle(.plain)
        }
        .padding()
    }
}

#Preview {
    struct PreviewAuthRepository: AuthRepository {
        func login(email: String, password: String) async throws {}
    }
    return LoginView(
        viewModel: LoginViewModel(loginUseCase: LoginUseCase(repository: PreviewAuthRepository())),
        onNavigateToRegister: {}
    )
}
