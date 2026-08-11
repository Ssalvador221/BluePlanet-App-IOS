import SwiftUI

struct RegisterView: View {
    @State private var viewModel: RegisterViewModel
    private let onRegisterSuccess: () -> Void

    init(viewModel: RegisterViewModel, onRegisterSuccess: @escaping () -> Void) {
        self._viewModel = State(initialValue: viewModel)
        self.onRegisterSuccess = onRegisterSuccess
    }

    var body: some View {
        VStack(spacing: 16) {
            Text("Criar conta")
                .font(.largeTitle.bold())

            TextField("Email", text: $viewModel.email)
                .textInputAutocapitalization(.never)
                .keyboardType(.emailAddress)
                .textFieldStyle(.roundedBorder)

            SecureField("Senha", text: $viewModel.password)
                .textFieldStyle(.roundedBorder)

            SecureField("Confirmar senha", text: $viewModel.confirmPassword)
                .textFieldStyle(.roundedBorder)

            if case .error(let message) = viewModel.state {
                Text(message)
                    .foregroundStyle(.red)
                    .font(.footnote)
            }

            Button {
                Task { await viewModel.register() }
            } label: {
                if case .loading = viewModel.state {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                } else {
                    Text("Cadastrar")
                        .frame(maxWidth: .infinity)
                }
            }
            .buttonStyle(.borderedProminent)
            .disabled(
                viewModel.email.isEmpty
                    || viewModel.password.isEmpty
                    || viewModel.confirmPassword.isEmpty
                    || viewModel.state.isLoading
            )
        }
        .padding()
        .onChange(of: viewModel.state.isSuccess) { _, isSuccess in
            if isSuccess {
                onRegisterSuccess()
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
    return RegisterView(
        viewModel: RegisterViewModel(registerUseCase: RegisterUseCase(repository: PreviewAuthRepository())),
        onRegisterSuccess: {}
    )
}
