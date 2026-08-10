struct LoginUseCase {
    private let repository: AuthRepository

    init(repository: AuthRepository) {
        self.repository = repository
    }

    func execute(email: String, password: String) async throws {
        // TODO: chamar repository.login(email: email, password: password)
        fatalError("not implemented")
    }
}
