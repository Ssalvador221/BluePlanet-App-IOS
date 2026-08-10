import Foundation

enum AppError: Error, LocalizedError, Equatable {
    case invalidCredentials
    case emailAlreadyInUse
    case weakPassword
    case networkError
    case unknown(String)

    var errorDescription: String? {
        switch self {
        case .invalidCredentials:
            return "Email ou senha inválidos."
        case .emailAlreadyInUse:
            return "Email já utilizado, utilize outro email!"
        case .weakPassword:
            return "A senha deve ter pelo menos 6 caracteres."
        case .networkError:
            return "Sem conexão com a internet. Tente novamente."
        case .unknown(let message):
            return "Algo deu errado: \(message)"
        }
    }
}
