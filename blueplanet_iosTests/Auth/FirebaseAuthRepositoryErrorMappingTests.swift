import FirebaseAuth
import Testing
@testable import blueplanet_ios

struct FirebaseAuthRepositoryErrorMappingTests {
    private func nsError(_ code: Int) -> NSError {
        NSError(domain: AuthErrorDomain, code: code)
    }

    @Test func invalidCredentialMapsToInvalidCredentials() {
        // 17004 — Firebase's Email Enumeration Protection returns this for both wrong-password
        // and unknown-user cases instead of the older specific codes.
        let error = FirebaseAuthRepository.mapFirebaseError(nsError(17004))
        #expect(error == .invalidCredentials)
    }

    @Test func wrongPasswordMapsToInvalidCredentials() {
        let error = FirebaseAuthRepository.mapFirebaseError(nsError(17009))
        #expect(error == .invalidCredentials)
    }

    @Test func userNotFoundMapsToInvalidCredentials() {
        let error = FirebaseAuthRepository.mapFirebaseError(nsError(17011))
        #expect(error == .invalidCredentials)
    }

    @Test func emailAlreadyInUseMapsToEmailAlreadyInUse() {
        let error = FirebaseAuthRepository.mapFirebaseError(nsError(17007))
        #expect(error == .emailAlreadyInUse)
    }

    @Test func weakPasswordMapsToWeakPassword() {
        let error = FirebaseAuthRepository.mapFirebaseError(nsError(17026))
        #expect(error == .weakPassword)
    }

    @Test func networkErrorMapsToNetworkError() {
        let error = FirebaseAuthRepository.mapFirebaseError(nsError(17020))
        #expect(error == .networkError)
    }

    @Test func unrecognizedCodeMapsToUnknown() {
        let error = FirebaseAuthRepository.mapFirebaseError(nsError(99999))
        guard case .unknown = error else {
            Issue.record("Esperava .unknown, obteve \(error)")
            return
        }
    }
}
