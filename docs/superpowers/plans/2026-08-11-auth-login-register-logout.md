# Auth: Login, Register, Logout + Splash Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Finish the Auth feature end-to-end (login, register, logout, session restore) and add a Splash screen and a small decorative orbit animation, per `docs/superpowers/specs/2026-08-11-auth-login-register-logout-design.md`.

**Architecture:** MVVM + Clean Architecture, one new `RegisterUseCase`/`LogoutUseCase` alongside the existing `LoginUseCase`, a new minimal `Home` feature (placeholder screen, no Domain/Data layers), a new `Splash` feature (view-only, no ViewModel), and a reusable `PlanetOrbitView` component shared by Splash and Home. `AppNavigationView` becomes a 3-phase root switch (`.splash` / `.auth` / `.home`) instead of always starting at Login.

**Tech Stack:** Swift 5.0, SwiftUI, Observation framework (`@Observable`), FirebaseAuth (SPM), Swift Testing (`import Testing`, not XCTest).

## Global Constraints

- Swift 5.0, iOS deployment target 26.5, scheme `blueplanet_ios`.
- All user-facing strings (errors, buttons, labels) in PT-BR, matching existing copy style (see `Core/AppError.swift`, `LoginView.swift`).
- Unit tests use Swift Testing (`@Test`, `#expect`, `Issue.record`), never XCTest — match the existing style in `blueplanet_iosTests/Auth/LoginViewModelTests.swift`.
- No third-party DI framework — `AppContainer` stays hand-wired.
- `AuthRepository` is the only seam between Domain and Firebase — Domain/Presentation code never imports `FirebaseAuth` directly.
- Build/test destination: `-destination 'platform=iOS Simulator,name=iPhone 17'` (substitute an available simulator from `xcrun simctl list devices` if that one isn't installed).
- Don't touch `blueplanet_ios.xcodeproj` directly — new files under `blueplanet_ios/`/`blueplanet_iosTests/` are picked up automatically (file-system-synchronized groups).

---

### Task 1: Finish `AuthRepository`/`FirebaseAuthRepository` and fix the broken Login compile error

**Files:**
- Modify: `blueplanet_ios/Auth/Domain/AuthRepository.swift`
- Modify: `blueplanet_ios/Auth/Data/FirebaseAuthRepository.swift`
- Modify: `blueplanet_ios/Auth/Presentation/LoginViewModel.swift`
- Modify: `blueplanet_ios/Auth/Presentation/LoginView.swift` (preview only)
- Modify: `blueplanet_iosTests/Auth/LoginViewModelTests.swift`
- Create: `blueplanet_iosTests/Auth/LoginUseCaseTests.swift`

**Interfaces:**
- Produces: `protocol AuthRepository { func login(email: String, password: String) async throws; func register(email: String, password: String) async throws; func logout() async throws; func currentUserEmail() -> String? }` — every later task's fakes and `FirebaseAuthRepository` conform to this exact shape.
- Produces: `LoginViewModel.login() async` — sets `state` to `.loading`, then `.success(())` or `.error(String)`.

This task touches every conformer of `AuthRepository` at once because changing the protocol breaks the build otherwise — it's one indivisible compile unit.

- [ ] **Step 1: Update the `AuthRepository` protocol**

Replace the full contents of `blueplanet_ios/Auth/Domain/AuthRepository.swift`:

```swift
protocol AuthRepository {
    func login(email: String, password: String) async throws
    func register(email: String, password: String) async throws
    func logout() async throws
    func currentUserEmail() -> String?
}
```

- [ ] **Step 2: Fix the `LoginViewModelTests` fake to conform to the new protocol, and un-disable the tests**

Replace the full contents of `blueplanet_iosTests/Auth/LoginViewModelTests.swift`:

```swift
import Testing
@testable import blueplanet_ios

@MainActor
struct LoginViewModelTests {
    final class FakeAuthRepository: AuthRepository {
        var shouldSucceed = true

        func login(email: String, password: String) async throws {
            if !shouldSucceed {
                throw AppError.invalidCredentials
            }
        }
        func register(email: String, password: String) async throws {}
        func logout() async throws {}
        func currentUserEmail() -> String? { nil }
    }

    @Test func loginSuccessUpdatesStateToSuccess() async {
        let viewModel = LoginViewModel(
            loginUseCase: LoginUseCase(repository: FakeAuthRepository())
        )
        viewModel.email = "user@blueplanet.app"
        viewModel.password = "123456"

        await viewModel.login()

        guard case .success = viewModel.state else {
            Issue.record("Esperava .success, obteve \(viewModel.state)")
            return
        }
    }

    @Test func loginFailureUpdatesStateToError() async {
        let repository = FakeAuthRepository()
        repository.shouldSucceed = false
        let viewModel = LoginViewModel(loginUseCase: LoginUseCase(repository: repository))
        viewModel.email = "user@blueplanet.app"
        viewModel.password = "wrong"

        await viewModel.login()

        guard case .error = viewModel.state else {
            Issue.record("Esperava .error, obteve \(viewModel.state)")
            return
        }
    }
}
```

- [ ] **Step 3: Run the tests to confirm they fail (compile error — `LoginViewModel.login()` is still broken)**

Run: `xcodebuild test -project blueplanet_ios.xcodeproj -scheme blueplanet_ios -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:blueplanet_iosTests/LoginViewModelTests`
Expected: BUILD FAILED (compile error in `LoginViewModel.swift`, the `execute(...) { result, error in ... }` closure doesn't match `LoginUseCase.execute`'s signature).

- [ ] **Step 4: Fix `LoginViewModel.login()`**

Replace the full contents of `blueplanet_ios/Auth/Presentation/LoginViewModel.swift`:

```swift
import Observation

@MainActor
@Observable
final class LoginViewModel {
    var email: String = ""
    var password: String = ""
    private(set) var state: UiState<Void> = .idle

    private let loginUseCase: LoginUseCase

    init(loginUseCase: LoginUseCase) {
        self.loginUseCase = loginUseCase
    }

    func login() async {
        state = .loading
        do {
            try await loginUseCase.execute(email: email, password: password)
            state = .success(())
        } catch {
            state = .error((error as? AppError)?.errorDescription ?? "Erro desconhecido")
        }
    }
}
```

- [ ] **Step 5: Fix the now-broken `LoginView` preview (its inline `PreviewAuthRepository` must conform to the full protocol)**

In `blueplanet_ios/Auth/Presentation/LoginView.swift`, replace the `#Preview` block at the bottom of the file:

```swift
#Preview {
    struct PreviewAuthRepository: AuthRepository {
        func login(email: String, password: String) async throws {}
        func register(email: String, password: String) async throws {}
        func logout() async throws {}
        func currentUserEmail() -> String? { nil }
    }
    return LoginView(
        viewModel: LoginViewModel(loginUseCase: LoginUseCase(repository: PreviewAuthRepository())),
        onNavigateToRegister: {},
        onLoginSuccess: {}
    )
}
```

- [ ] **Step 6: Write the failing `LoginUseCase` test (previously untested directly)**

Create `blueplanet_iosTests/Auth/LoginUseCaseTests.swift`:

```swift
import Testing
@testable import blueplanet_ios

struct LoginUseCaseTests {
    final class FakeAuthRepository: AuthRepository {
        var shouldSucceed = true

        func login(email: String, password: String) async throws {
            if !shouldSucceed {
                throw AppError.invalidCredentials
            }
        }
        func register(email: String, password: String) async throws {}
        func logout() async throws {}
        func currentUserEmail() -> String? { nil }
    }

    @Test func executeCallsRepositoryLoginAndSucceeds() async throws {
        let useCase = LoginUseCase(repository: FakeAuthRepository())
        try await useCase.execute(email: "user@blueplanet.app", password: "123456")
    }

    @Test func executePropagatesRepositoryError() async {
        let repository = FakeAuthRepository()
        repository.shouldSucceed = false
        let useCase = LoginUseCase(repository: repository)

        do {
            try await useCase.execute(email: "user@blueplanet.app", password: "wrong")
            Issue.record("Esperava erro, mas execute() não lançou")
        } catch {
            #expect(error as? AppError == .invalidCredentials)
        }
    }
}
```

This already passes once written — `LoginUseCase.execute` was implemented before this plan started (see `docs/superpowers/specs/2026-08-11-auth-login-register-logout-design.md`). Run it anyway to confirm:

Run: `xcodebuild test -project blueplanet_ios.xcodeproj -scheme blueplanet_ios -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:blueplanet_iosTests/LoginUseCaseTests`
Expected: BUILD SUCCEEDED, both tests PASS.

- [ ] **Step 7: Implement `register`, `logout`, `currentUserEmail`, and real Firebase error mapping in `FirebaseAuthRepository`**

Replace the full contents of `blueplanet_ios/Auth/Data/FirebaseAuthRepository.swift`:

```swift
import FirebaseAuth

final class FirebaseAuthRepository: AuthRepository {

    // LogIn user.
    func login(email: String, password: String) async throws {
        do {
            try await Auth.auth().signIn(withEmail: email, password: password)
        } catch {
            throw Self.mapFirebaseError(error)
        }
    }

    // SignUp a new user.
    func register(email: String, password: String) async throws {
        do {
            try await Auth.auth().createUser(withEmail: email, password: password)
        } catch {
            throw Self.mapFirebaseError(error)
        }
    }

    // Logout user.
    func logout() async throws {
        do {
            try Auth.auth().signOut()
        } catch {
            throw AppError.unknown(error.localizedDescription)
        }
    }

    // Current signed-in user's email, if any (backed by Firebase's locally cached session).
    func currentUserEmail() -> String? {
        Auth.auth().currentUser?.email
    }

    private static func mapFirebaseError(_ error: Error) -> AppError {
        let nsError = error as NSError
        guard let code = AuthErrorCode(rawValue: nsError.code) else {
            return .unknown(error.localizedDescription)
        }
        switch code {
        case .wrongPassword, .userNotFound, .invalidEmail:
            return .invalidCredentials
        case .emailAlreadyInUse:
            return .emailAlreadyInUse
        case .weakPassword:
            return .weakPassword
        case .networkError:
            return .networkError
        default:
            return .unknown(error.localizedDescription)
        }
    }
}
```

- [ ] **Step 8: Run all Login-related tests to confirm everything now passes**

Run: `xcodebuild test -project blueplanet_ios.xcodeproj -scheme blueplanet_ios -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:blueplanet_iosTests/LoginViewModelTests -only-testing:blueplanet_iosTests/LoginUseCaseTests`
Expected: BUILD SUCCEEDED, all tests PASS.

- [ ] **Step 9: Commit**

```bash
git add blueplanet_ios/Auth/Domain/AuthRepository.swift blueplanet_ios/Auth/Data/FirebaseAuthRepository.swift blueplanet_ios/Auth/Presentation/LoginViewModel.swift blueplanet_ios/Auth/Presentation/LoginView.swift blueplanet_iosTests/Auth/LoginViewModelTests.swift blueplanet_iosTests/Auth/LoginUseCaseTests.swift
git commit -m "fix: complete Login flow and extend AuthRepository for register/logout/session"
```

---

### Task 2: `RegisterUseCase`

**Files:**
- Create: `blueplanet_ios/Auth/Domain/RegisterUseCase.swift`
- Test: `blueplanet_iosTests/Auth/RegisterUseCaseTests.swift`

**Interfaces:**
- Consumes: `AuthRepository.register(email: String, password: String) async throws` (Task 1).
- Produces: `RegisterUseCase.execute(email: String, password: String) async throws` — used by `RegisterViewModel` in Task 3.

- [ ] **Step 1: Write the failing test**

Create `blueplanet_iosTests/Auth/RegisterUseCaseTests.swift`:

```swift
import Testing
@testable import blueplanet_ios

struct RegisterUseCaseTests {
    final class FakeAuthRepository: AuthRepository {
        var shouldSucceed = true

        func login(email: String, password: String) async throws {}
        func register(email: String, password: String) async throws {
            if !shouldSucceed {
                throw AppError.emailAlreadyInUse
            }
        }
        func logout() async throws {}
        func currentUserEmail() -> String? { nil }
    }

    @Test func executeCallsRepositoryRegisterAndSucceeds() async throws {
        let useCase = RegisterUseCase(repository: FakeAuthRepository())
        try await useCase.execute(email: "new@blueplanet.app", password: "123456")
    }

    @Test func executePropagatesRepositoryError() async {
        let repository = FakeAuthRepository()
        repository.shouldSucceed = false
        let useCase = RegisterUseCase(repository: repository)

        do {
            try await useCase.execute(email: "new@blueplanet.app", password: "123456")
            Issue.record("Esperava erro, mas execute() não lançou")
        } catch {
            #expect(error as? AppError == .emailAlreadyInUse)
        }
    }
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `xcodebuild test -project blueplanet_ios.xcodeproj -scheme blueplanet_ios -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:blueplanet_iosTests/RegisterUseCaseTests`
Expected: FAIL — "cannot find 'RegisterUseCase' in scope".

- [ ] **Step 3: Implement `RegisterUseCase`**

Create `blueplanet_ios/Auth/Domain/RegisterUseCase.swift`:

```swift
struct RegisterUseCase {
    private let repository: AuthRepository

    init(repository: AuthRepository) {
        self.repository = repository
    }

    func execute(email: String, password: String) async throws {
        try await repository.register(email: email, password: password)
    }
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `xcodebuild test -project blueplanet_ios.xcodeproj -scheme blueplanet_ios -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:blueplanet_iosTests/RegisterUseCaseTests`
Expected: BUILD SUCCEEDED, both tests PASS.

- [ ] **Step 5: Commit**

```bash
git add blueplanet_ios/Auth/Domain/RegisterUseCase.swift blueplanet_iosTests/Auth/RegisterUseCaseTests.swift
git commit -m "feat: add RegisterUseCase"
```

---

### Task 3: `RegisterViewModel`

**Files:**
- Create: `blueplanet_ios/Auth/Presentation/RegisterViewModel.swift`
- Test: `blueplanet_iosTests/Auth/RegisterViewModelTests.swift`

**Interfaces:**
- Consumes: `RegisterUseCase.execute(email:password:) async throws` (Task 2).
- Produces: `RegisterViewModel` with `var email/password/confirmPassword: String`, `private(set) var state: UiState<Void>`, `func register() async` — used by `RegisterView` in Task 4.

- [ ] **Step 1: Write the failing tests**

Create `blueplanet_iosTests/Auth/RegisterViewModelTests.swift`:

```swift
import Testing
@testable import blueplanet_ios

@MainActor
struct RegisterViewModelTests {
    final class FakeAuthRepository: AuthRepository {
        var shouldSucceed = true

        func login(email: String, password: String) async throws {}
        func register(email: String, password: String) async throws {
            if !shouldSucceed {
                throw AppError.emailAlreadyInUse
            }
        }
        func logout() async throws {}
        func currentUserEmail() -> String? { nil }
    }

    @Test func registerSuccessUpdatesStateToSuccess() async {
        let viewModel = RegisterViewModel(
            registerUseCase: RegisterUseCase(repository: FakeAuthRepository())
        )
        viewModel.email = "new@blueplanet.app"
        viewModel.password = "123456"
        viewModel.confirmPassword = "123456"

        await viewModel.register()

        guard case .success = viewModel.state else {
            Issue.record("Esperava .success, obteve \(viewModel.state)")
            return
        }
    }

    @Test func registerFailureUpdatesStateToError() async {
        let repository = FakeAuthRepository()
        repository.shouldSucceed = false
        let viewModel = RegisterViewModel(registerUseCase: RegisterUseCase(repository: repository))
        viewModel.email = "new@blueplanet.app"
        viewModel.password = "123456"
        viewModel.confirmPassword = "123456"

        await viewModel.register()

        guard case .error = viewModel.state else {
            Issue.record("Esperava .error, obteve \(viewModel.state)")
            return
        }
    }

    @Test func mismatchedPasswordsUpdateStateToErrorWithoutCallingRepository() async {
        let viewModel = RegisterViewModel(
            registerUseCase: RegisterUseCase(repository: FakeAuthRepository())
        )
        viewModel.email = "new@blueplanet.app"
        viewModel.password = "123456"
        viewModel.confirmPassword = "654321"

        await viewModel.register()

        guard case .error(let message) = viewModel.state else {
            Issue.record("Esperava .error, obteve \(viewModel.state)")
            return
        }
        #expect(message == "As senhas não coincidem.")
    }
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `xcodebuild test -project blueplanet_ios.xcodeproj -scheme blueplanet_ios -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:blueplanet_iosTests/RegisterViewModelTests`
Expected: FAIL — "cannot find 'RegisterViewModel' in scope".

- [ ] **Step 3: Implement `RegisterViewModel`**

Create `blueplanet_ios/Auth/Presentation/RegisterViewModel.swift`:

```swift
import Observation

@MainActor
@Observable
final class RegisterViewModel {
    var email: String = ""
    var password: String = ""
    var confirmPassword: String = ""
    private(set) var state: UiState<Void> = .idle

    private let registerUseCase: RegisterUseCase

    init(registerUseCase: RegisterUseCase) {
        self.registerUseCase = registerUseCase
    }

    private var passwordsMatch: Bool {
        !password.isEmpty && password == confirmPassword
    }

    func register() async {
        guard passwordsMatch else {
            state = .error("As senhas não coincidem.")
            return
        }
        state = .loading
        do {
            try await registerUseCase.execute(email: email, password: password)
            state = .success(())
        } catch {
            state = .error((error as? AppError)?.errorDescription ?? "Erro desconhecido")
        }
    }
}
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `xcodebuild test -project blueplanet_ios.xcodeproj -scheme blueplanet_ios -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:blueplanet_iosTests/RegisterViewModelTests`
Expected: BUILD SUCCEEDED, all three tests PASS.

- [ ] **Step 5: Commit**

```bash
git add blueplanet_ios/Auth/Presentation/RegisterViewModel.swift blueplanet_iosTests/Auth/RegisterViewModelTests.swift
git commit -m "feat: add RegisterViewModel"
```

---

### Task 4: `RegisterView`

**Files:**
- Create: `blueplanet_ios/Auth/Presentation/RegisterView.swift`

**Interfaces:**
- Consumes: `RegisterViewModel` (Task 3) — reads `$viewModel.email`/`$viewModel.password`/`$viewModel.confirmPassword`/`viewModel.state`, calls `viewModel.register()`.
- Produces: `RegisterView(viewModel: RegisterViewModel, onRegisterSuccess: @escaping () -> Void)` — used by `AppNavigationView` in Task 11.

No unit test for this task — it's a SwiftUI view with no logic of its own (mirrors `LoginView`, which also has no unit test, only a `#Preview`).

- [ ] **Step 1: Implement `RegisterView`**

Create `blueplanet_ios/Auth/Presentation/RegisterView.swift`:

```swift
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
```

- [ ] **Step 2: Build to verify it compiles**

Run: `xcodebuild -project blueplanet_ios.xcodeproj -scheme blueplanet_ios -destination 'platform=iOS Simulator,name=iPhone 17' build`
Expected: BUILD SUCCEEDED.

- [ ] **Step 3: Commit**

```bash
git add blueplanet_ios/Auth/Presentation/RegisterView.swift
git commit -m "feat: add RegisterView"
```

---

### Task 5: `LogoutUseCase`

**Files:**
- Create: `blueplanet_ios/Auth/Domain/LogoutUseCase.swift`
- Test: `blueplanet_iosTests/Auth/LogoutUseCaseTests.swift`

**Interfaces:**
- Consumes: `AuthRepository.logout() async throws` (Task 1).
- Produces: `LogoutUseCase.execute() async throws` — used by `HomeViewModel` in Task 6.

- [ ] **Step 1: Write the failing test**

Create `blueplanet_iosTests/Auth/LogoutUseCaseTests.swift`:

```swift
import Testing
@testable import blueplanet_ios

struct LogoutUseCaseTests {
    final class FakeAuthRepository: AuthRepository {
        var shouldSucceed = true

        func login(email: String, password: String) async throws {}
        func register(email: String, password: String) async throws {}
        func logout() async throws {
            if !shouldSucceed {
                throw AppError.unknown("boom")
            }
        }
        func currentUserEmail() -> String? { nil }
    }

    @Test func executeCallsRepositoryLogoutAndSucceeds() async throws {
        let useCase = LogoutUseCase(repository: FakeAuthRepository())
        try await useCase.execute()
    }

    @Test func executePropagatesRepositoryError() async {
        let repository = FakeAuthRepository()
        repository.shouldSucceed = false
        let useCase = LogoutUseCase(repository: repository)

        do {
            try await useCase.execute()
            Issue.record("Esperava erro, mas execute() não lançou")
        } catch {
            #expect(error as? AppError == .unknown("boom"))
        }
    }
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `xcodebuild test -project blueplanet_ios.xcodeproj -scheme blueplanet_ios -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:blueplanet_iosTests/LogoutUseCaseTests`
Expected: FAIL — "cannot find 'LogoutUseCase' in scope".

- [ ] **Step 3: Implement `LogoutUseCase`**

Create `blueplanet_ios/Auth/Domain/LogoutUseCase.swift`:

```swift
struct LogoutUseCase {
    private let repository: AuthRepository

    init(repository: AuthRepository) {
        self.repository = repository
    }

    func execute() async throws {
        try await repository.logout()
    }
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `xcodebuild test -project blueplanet_ios.xcodeproj -scheme blueplanet_ios -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:blueplanet_iosTests/LogoutUseCaseTests`
Expected: BUILD SUCCEEDED, both tests PASS.

- [ ] **Step 5: Commit**

```bash
git add blueplanet_ios/Auth/Domain/LogoutUseCase.swift blueplanet_iosTests/Auth/LogoutUseCaseTests.swift
git commit -m "feat: add LogoutUseCase"
```

---

### Task 6: `HomeViewModel`

**Files:**
- Create: `blueplanet_ios/Home/Presentation/HomeViewModel.swift`
- Test: `blueplanet_iosTests/Home/HomeViewModelTests.swift`

**Interfaces:**
- Consumes: `LogoutUseCase.execute() async throws` (Task 5).
- Produces: `HomeViewModel(logoutUseCase: LogoutUseCase)` with `private(set) var state: UiState<Void>`, `func logout() async` — used by `HomeView` in Task 8.

- [ ] **Step 1: Write the failing tests**

Create `blueplanet_iosTests/Home/HomeViewModelTests.swift`:

```swift
import Testing
@testable import blueplanet_ios

@MainActor
struct HomeViewModelTests {
    final class FakeAuthRepository: AuthRepository {
        var shouldSucceed = true

        func login(email: String, password: String) async throws {}
        func register(email: String, password: String) async throws {}
        func logout() async throws {
            if !shouldSucceed {
                throw AppError.unknown("boom")
            }
        }
        func currentUserEmail() -> String? { nil }
    }

    @Test func logoutSuccessUpdatesStateToSuccess() async {
        let viewModel = HomeViewModel(logoutUseCase: LogoutUseCase(repository: FakeAuthRepository()))

        await viewModel.logout()

        guard case .success = viewModel.state else {
            Issue.record("Esperava .success, obteve \(viewModel.state)")
            return
        }
    }

    @Test func logoutFailureUpdatesStateToError() async {
        let repository = FakeAuthRepository()
        repository.shouldSucceed = false
        let viewModel = HomeViewModel(logoutUseCase: LogoutUseCase(repository: repository))

        await viewModel.logout()

        guard case .error = viewModel.state else {
            Issue.record("Esperava .error, obteve \(viewModel.state)")
            return
        }
    }
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `xcodebuild test -project blueplanet_ios.xcodeproj -scheme blueplanet_ios -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:blueplanet_iosTests/HomeViewModelTests`
Expected: FAIL — "cannot find 'HomeViewModel' in scope".

- [ ] **Step 3: Implement `HomeViewModel`**

Create `blueplanet_ios/Home/Presentation/HomeViewModel.swift`:

```swift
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
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `xcodebuild test -project blueplanet_ios.xcodeproj -scheme blueplanet_ios -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:blueplanet_iosTests/HomeViewModelTests`
Expected: BUILD SUCCEEDED, both tests PASS.

- [ ] **Step 5: Commit**

```bash
git add blueplanet_ios/Home/Presentation/HomeViewModel.swift blueplanet_iosTests/Home/HomeViewModelTests.swift
git commit -m "feat: add HomeViewModel"
```

---

### Task 7: `PlanetOrbitView` (reusable orbit animation)

**Files:**
- Create: `blueplanet_ios/Core/PlanetOrbitView.swift`

**Interfaces:**
- Produces: `PlanetOrbitView(planetDiameter: CGFloat = 120, rocketSize: CGFloat = 28, orbitGap: CGFloat = 24, orbitDuration: Double = 6)` — a self-contained animated view, used by `HomeView` (Task 8) and `SplashView` (Task 9).

Purely decorative, no logic to unit test — verified visually via its `#Preview`, same as every other View in this codebase.

- [ ] **Step 1: Implement `PlanetOrbitView`**

Create `blueplanet_ios/Core/PlanetOrbitView.swift`:

```swift
import SwiftUI

struct PlanetOrbitView: View {
    var planetDiameter: CGFloat = 120
    var rocketSize: CGFloat = 28
    var orbitGap: CGFloat = 24
    var orbitDuration: Double = 6

    @State private var angle: Double = 0

    private var orbitRadius: CGFloat {
        planetDiameter / 2 + orbitGap
    }

    private var containerSize: CGFloat {
        (orbitRadius + rocketSize / 2) * 2
    }

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [.cyan, .blue, .indigo],
                        center: .topLeading,
                        startRadius: 1,
                        endRadius: planetDiameter
                    )
                )
                .frame(width: planetDiameter, height: planetDiameter)

            Image(systemName: "paperplane.fill")
                .resizable()
                .scaledToFit()
                .frame(width: rocketSize, height: rocketSize)
                .foregroundStyle(.white)
                .rotationEffect(.degrees(45))
                .offset(y: -orbitRadius)
        }
        .frame(width: containerSize, height: containerSize)
        .rotationEffect(.degrees(angle))
        .onAppear {
            withAnimation(.linear(duration: orbitDuration).repeatForever(autoreverses: false)) {
                angle = 360
            }
        }
    }
}

#Preview {
    PlanetOrbitView()
}
```

- [ ] **Step 2: Build to verify it compiles**

Run: `xcodebuild -project blueplanet_ios.xcodeproj -scheme blueplanet_ios -destination 'platform=iOS Simulator,name=iPhone 17' build`
Expected: BUILD SUCCEEDED.

- [ ] **Step 3: Commit**

```bash
git add blueplanet_ios/Core/PlanetOrbitView.swift
git commit -m "feat: add PlanetOrbitView orbit animation component"
```

---

### Task 8: `HomeView`

**Files:**
- Create: `blueplanet_ios/Home/Presentation/HomeView.swift`

**Interfaces:**
- Consumes: `HomeViewModel` (Task 6), `PlanetOrbitView` (Task 7).
- Produces: `HomeView(viewModel: HomeViewModel, email: String, onLogout: @escaping () -> Void)` — used by `AppNavigationView` in Task 11.

- [ ] **Step 1: Implement `HomeView`**

Create `blueplanet_ios/Home/Presentation/HomeView.swift`:

```swift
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
```

- [ ] **Step 2: Build to verify it compiles**

Run: `xcodebuild -project blueplanet_ios.xcodeproj -scheme blueplanet_ios -destination 'platform=iOS Simulator,name=iPhone 17' build`
Expected: BUILD SUCCEEDED.

- [ ] **Step 3: Commit**

```bash
git add blueplanet_ios/Home/Presentation/HomeView.swift
git commit -m "feat: add HomeView"
```

---

### Task 9: `SplashView`

**Files:**
- Create: `blueplanet_ios/Splash/Presentation/SplashView.swift`

**Interfaces:**
- Consumes: `PlanetOrbitView` (Task 7).
- Produces: `SplashView(onFinished: @escaping () -> Void)` — calls `onFinished()` once after ~1.5s. Used by `AppNavigationView` in Task 11.

- [ ] **Step 1: Implement `SplashView`**

Create `blueplanet_ios/Splash/Presentation/SplashView.swift`:

```swift
import SwiftUI

struct SplashView: View {
    private let onFinished: () -> Void

    init(onFinished: @escaping () -> Void) {
        self.onFinished = onFinished
    }

    var body: some View {
        VStack(spacing: 24) {
            PlanetOrbitView(planetDiameter: 140, rocketSize: 32, orbitGap: 28, orbitDuration: 6)

            Text("BluePlanet")
                .font(.largeTitle.bold())
        }
        .task {
            try? await Task.sleep(for: .seconds(1.5))
            onFinished()
        }
    }
}

#Preview {
    SplashView(onFinished: {})
}
```

- [ ] **Step 2: Build to verify it compiles**

Run: `xcodebuild -project blueplanet_ios.xcodeproj -scheme blueplanet_ios -destination 'platform=iOS Simulator,name=iPhone 17' build`
Expected: BUILD SUCCEEDED.

- [ ] **Step 3: Commit**

```bash
git add blueplanet_ios/Splash/Presentation/SplashView.swift
git commit -m "feat: add SplashView"
```

---

### Task 10: Wire `RegisterUseCase`/`LogoutUseCase` into `AppContainer`

**Files:**
- Modify: `blueplanet_ios/DI/AppContainer.swift`

**Interfaces:**
- Consumes: `RegisterUseCase` (Task 2), `LogoutUseCase` (Task 5).
- Produces: `AppContainer.registerUseCase: RegisterUseCase`, `AppContainer.logoutUseCase: LogoutUseCase` — used by `AppNavigationView` in Task 11.

- [ ] **Step 1: Update `AppContainer`**

Replace the full contents of `blueplanet_ios/DI/AppContainer.swift`:

```swift
import Observation

@Observable
final class AppContainer {
    let authRepository: AuthRepository
    let loginUseCase: LoginUseCase
    let registerUseCase: RegisterUseCase
    let logoutUseCase: LogoutUseCase

    init() {
        let authRepository = FirebaseAuthRepository()
        self.authRepository = authRepository
        self.loginUseCase = LoginUseCase(repository: authRepository)
        self.registerUseCase = RegisterUseCase(repository: authRepository)
        self.logoutUseCase = LogoutUseCase(repository: authRepository)
    }
}
```

- [ ] **Step 2: Build to verify it compiles**

Run: `xcodebuild -project blueplanet_ios.xcodeproj -scheme blueplanet_ios -destination 'platform=iOS Simulator,name=iPhone 17' build`
Expected: BUILD SUCCEEDED.

- [ ] **Step 3: Commit**

```bash
git add blueplanet_ios/DI/AppContainer.swift
git commit -m "feat: wire RegisterUseCase and LogoutUseCase into AppContainer"
```

---

### Task 11: `AppRoute`/`AppNavigationView` — splash → auth/home root state machine

**Files:**
- Modify: `blueplanet_ios/Navigation/AppRoute.swift`
- Modify: `blueplanet_ios/Navigation/AppNavigationView.swift`

**Interfaces:**
- Consumes: `SplashView` (Task 9), `LoginView`/`RegisterView` (existing + Task 4), `HomeView` (Task 8), `AppContainer.authRepository/loginUseCase/registerUseCase/logoutUseCase` (Task 10).
- Produces: the app's root view, unchanged public shape (`AppNavigationView`, no params) — this is the final integration task, nothing downstream depends on its internals.

This is the task that makes the whole feature reachable end-to-end: Splash (1.5s) → session check → Home (if already logged in) or Login → Register (push) → Home on success → Logout → back to Login.

- [ ] **Step 1: Simplify `AppRoute`**

Replace the full contents of `blueplanet_ios/Navigation/AppRoute.swift`:

```swift
enum AppRoute: Hashable {
    case register
}
```

- [ ] **Step 2: Rewrite `AppNavigationView` as a 3-phase root switch**

Replace the full contents of `blueplanet_ios/Navigation/AppNavigationView.swift`:

```swift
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
                        phase = .home(container.authRepository.currentUserEmail() ?? "")
                    }
                )
                .navigationDestination(for: AppRoute.self) { route in
                    switch route {
                    case .register:
                        RegisterView(
                            viewModel: RegisterViewModel(registerUseCase: container.registerUseCase),
                            onRegisterSuccess: {
                                phase = .home(container.authRepository.currentUserEmail() ?? "")
                            }
                        )
                    }
                }
            }
        }
    }
}
```

- [ ] **Step 3: Build to verify it compiles**

Run: `xcodebuild -project blueplanet_ios.xcodeproj -scheme blueplanet_ios -destination 'platform=iOS Simulator,name=iPhone 17' build`
Expected: BUILD SUCCEEDED.

- [ ] **Step 4: Commit**

```bash
git add blueplanet_ios/Navigation/AppRoute.swift blueplanet_ios/Navigation/AppNavigationView.swift
git commit -m "feat: wire Splash, Login, Register and Home into a root state machine"
```

---

### Task 12: Full verification pass

**Files:** none (verification only).

- [ ] **Step 1: Run the full unit test suite**

Run: `xcodebuild test -project blueplanet_ios.xcodeproj -scheme blueplanet_ios -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:blueplanet_iosTests`
Expected: BUILD SUCCEEDED, all tests PASS (Login/Register/Logout use case tests, Login/Register/Home view model tests, `AppErrorTests`, the template `example` test).

- [ ] **Step 2: Run a full build of the app target**

Run: `xcodebuild -project blueplanet_ios.xcodeproj -scheme blueplanet_ios -destination 'platform=iOS Simulator,name=iPhone 17' build`
Expected: BUILD SUCCEEDED.

- [ ] **Step 3: Report remaining manual verification to the user**

This plan cannot exercise the real Firebase flows (login/register/logout against a live Firebase project, session restore across app relaunch) or visually confirm the orbit animation without a `GoogleService-Info.plist` and a running simulator session. Tell the user the build/tests are green and that manual verification in the simulator (per the "Firebase setup" section of `CLAUDE.md`) is next, on their side.
