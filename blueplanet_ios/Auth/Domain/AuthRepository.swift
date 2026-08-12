protocol AuthRepository {
    func login(email: String, password: String) async throws
    func register(email: String, password: String) async throws
    func logout() async throws
    func currentUserEmail() -> String?
}
