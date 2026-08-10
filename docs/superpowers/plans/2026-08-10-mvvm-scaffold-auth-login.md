# BluePlanet iOS — MVVM Scaffold + Auth (Login) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Scaffold the iOS app's MVVM + Clean Architecture structure (Core, DI, Navigation) and build the Auth/Login feature — a fully working `LoginView` wired to a `LoginViewModel`/`LoginUseCase`/`FirebaseAuthRepository` mold whose bodies are intentionally left as `TODO`/`fatalError` for the project owner to implement as a learning exercise.

**Architecture:** MVVM + Clean Architecture organized by feature, mirroring the existing Android app (`BluePlanet-App`, Kotlin + Compose). Each feature has `Domain` (protocols/use cases, no Firebase import), `Data` (Firebase SDK implementation), `Presentation` (`@Observable` ViewModel + SwiftUI View). No DI framework — a single hand-wired `AppContainer` injected via SwiftUI `.environment()`.

**Tech Stack:** Swift 5, SwiftUI, Swift Observation (`@Observable`), Swift Testing (`import Testing`), Firebase iOS SDK (Auth) via Swift Package Manager.

## Global Constraints

- iOS deployment target 26.5, Swift 5.0 (existing project settings — do not change).
- Same Firebase project as the Android app (Auth + Firestore + Storage shared) — this plan only touches Auth.
- No DI framework (no Hilt/Factory/Swinject equivalent) — manual wiring via `AppContainer`.
- Error messages shown to the user are in PT-BR, reusing the wording from the Android app (e.g. "Email já utilizado, utilize outro email!").
- `Domain` layer files never import Firebase — only `Data` layer files do.
- Like/comment features are out of scope (same decision as the Android rewrite).
- `GoogleService-Info.plist` is never committed to git.

## Prerequisites (manual — do this before starting Task 1)

These steps require the Xcode GUI and a Firebase Console account, so they must be done by a human, not an agent:

1. In Firebase Console, open the **same Firebase project used by the Android app**, add an iOS app with bundle ID `blueplanet.blueplanet-ios`, and download the generated `GoogleService-Info.plist`.
2. Add the file to the `blueplanet_ios` target in Xcode (drag into the `blueplanet_ios/` folder, ensure "Copy items if needed" and target membership are checked).
3. Add `GoogleService-Info.plist` to `.gitignore` at the repo root.
4. In Xcode: **File → Add Package Dependencies…**, enter `https://github.com/firebase/firebase-ios-sdk`, and add these products to the `blueplanet_ios` target: `FirebaseCore`, `FirebaseAuth`.
5. Confirm the project still builds (`Product → Build`, or `xcodebuild build -project blueplanet_ios.xcodeproj -scheme blueplanet_ios -destination 'platform=iOS Simulator,name=iPhone 17'`) before starting Task 1.

---

### Task 1: Core primitives — `UiState` and `AppError`

**Files:**
- Create: `blueplanet_ios/Core/UiState.swift`
- Create: `blueplanet_ios/Core/AppError.swift`
- Test: `blueplanet_iosTests/Core/AppErrorTests.swift`

**Interfaces:**
- Produces: `enum UiState<T> { case idle, loading, success(T), error(String) }`; `enum AppError: Error, LocalizedError, Equatable { case invalidCredentials, emailAlreadyInUse, weakPassword, networkError, unknown(String) }` with `var errorDescription: String?`.

- [ ] **Step 1: Write the failing test**

```swift
// blueplanet_iosTests/Core/AppErrorTests.swift
import Testing
@testable import blueplanet_ios

struct AppErrorTests {
    @Test func invalidCredentialsHasPortugueseMessage() {
        #expect(AppError.invalidCredentials.errorDescription == "Email ou senha inválidos.")
    }

    @Test func emailAlreadyInUseHasPortugueseMessage() {
        #expect(AppError.emailAlreadyInUse.errorDescription == "Email já utilizado, utilize outro email!")
    }

    @Test func weakPasswordHasPortugueseMessage() {
        #expect(AppError.weakPassword.errorDescription == "A senha deve ter pelo menos 6 caracteres.")
    }

    @Test func unknownWrapsUnderlyingMessage() {
        #expect(AppError.unknown("boom").errorDescription == "Algo deu errado: boom")
    }
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `xcodebuild test -project blueplanet_ios.xcodeproj -scheme blueplanet_ios -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:blueplanet_iosTests/AppErrorTests`
Expected: FAIL — `AppError` doesn't exist yet (compile error).

- [ ] **Step 3: Implement `AppError`**

```swift
// blueplanet_ios/Core/AppError.swift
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
```

- [ ] **Step 4: Implement `UiState`**

```swift
// blueplanet_ios/Core/UiState.swift
enum UiState<T> {
    case idle
    case loading
    case success(T)
    case error(String)
}
```

- [ ] **Step 5: Run test to verify it passes**

Run: `xcodebuild test -project blueplanet_ios.xcodeproj -scheme blueplanet_ios -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:blueplanet_iosTests/AppErrorTests`
Expected: PASS (4 tests)

- [ ] **Step 6: Commit**

```bash
git add blueplanet_ios/Core/UiState.swift blueplanet_ios/Core/AppError.swift blueplanet_iosTests/Core/AppErrorTests.swift
git commit -m "feat: add UiState and AppError core primitives"
```

---

### Task 2: Auth domain + data molds

**Files:**
- Create: `blueplanet_ios/Auth/Domain/AuthRepository.swift`
- Create: `blueplanet_ios/Auth/Domain/LoginUseCase.swift`
- Create: `blueplanet_ios/Auth/Data/FirebaseAuthRepository.swift`

**Interfaces:**
- Consumes: nothing yet (pure molds).
- Produces: `protocol AuthRepository { func login(email: String, password: String) async throws }`; `struct LoginUseCase { init(repository: AuthRepository); func execute(email: String, password: String) async throws }`; `final class FirebaseAuthRepository: AuthRepository`.

No unit test in this task — these are intentionally-unimplemented molds (`fatalError`) for the project owner to fill in; the only thing to verify right now is that they compile. Do not call `login()`/`execute()` from any code path in this task.

- [ ] **Step 1: Create the `AuthRepository` protocol**

```swift
// blueplanet_ios/Auth/Domain/AuthRepository.swift
protocol AuthRepository {
    func login(email: String, password: String) async throws
}
```

- [ ] **Step 2: Create the `LoginUseCase` mold**

```swift
// blueplanet_ios/Auth/Domain/LoginUseCase.swift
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
```

- [ ] **Step 3: Create the `FirebaseAuthRepository` mold**

```swift
// blueplanet_ios/Auth/Data/FirebaseAuthRepository.swift
import FirebaseAuth

final class FirebaseAuthRepository: AuthRepository {
    func login(email: String, password: String) async throws {
        // TODO: usar Auth.auth().signIn(withEmail:password:) (async/await) e mapear
        // os erros do Firebase (AuthErrorCode) para casos de AppError antes de
        // relançar (ex.: .wrongPassword/.userNotFound -> AppError.invalidCredentials).
        fatalError("not implemented")
    }
}
```

- [ ] **Step 4: Build to confirm it compiles**

Run: `xcodebuild build -project blueplanet_ios.xcodeproj -scheme blueplanet_ios -destination 'platform=iOS Simulator,name=iPhone 17'`
Expected: BUILD SUCCEEDED (requires the Firebase package from Prerequisites step 4 to already be added).

- [ ] **Step 5: Commit**

```bash
git add blueplanet_ios/Auth/Domain/AuthRepository.swift blueplanet_ios/Auth/Domain/LoginUseCase.swift blueplanet_ios/Auth/Data/FirebaseAuthRepository.swift
git commit -m "feat: add Auth domain protocol and data mold for login"
```

---

### Task 3: Auth presentation — `LoginViewModel` mold, example test, and `LoginView`

**Files:**
- Create: `blueplanet_ios/Auth/Presentation/LoginViewModel.swift`
- Create: `blueplanet_iosTests/Auth/LoginViewModelTests.swift`
- Create: `blueplanet_ios/Auth/Presentation/LoginView.swift`

**Interfaces:**
- Consumes: `LoginUseCase`, `AuthRepository`, `UiState<Void>`, `AppError` (Task 1 & 2).
- Produces: `@Observable final class LoginViewModel { var email: String; var password: String; private(set) var state: UiState<Void>; init(loginUseCase: LoginUseCase); func login() async }`; `struct LoginView: View { init(viewModel: LoginViewModel, onNavigateToRegister: @escaping () -> Void) }`.

`LoginViewModel.login()` is a mold (`fatalError`) — the example test below documents the expected behavior once it's implemented, but **must not be executed** until then, since `fatalError` aborts the whole test process rather than failing cleanly. Validate this task with `xcodebuild build`, not `xcodebuild test`.

- [ ] **Step 1: Create the `LoginViewModel` mold**

```swift
// blueplanet_ios/Auth/Presentation/LoginViewModel.swift
import Observation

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
        // TODO: implementar o fluxo real:
        // 1. state = .loading
        // 2. try await loginUseCase.execute(email: email, password: password)
        // 3. sucesso: state = .success(())
        // 4. erro: state = .error((error as? AppError)?.errorDescription ?? "Erro desconhecido")
        fatalError("not implemented")
    }
}
```

- [ ] **Step 2: Create the example test (documents expected behavior — do not run yet)**

```swift
// blueplanet_iosTests/Auth/LoginViewModelTests.swift
import Testing
@testable import blueplanet_ios

// NOTE: estes testes vão crashar (fatalError) até LoginViewModel.login() ser
// implementado de verdade — isso é esperado, é o "molde" a ser preenchido.
// Não rode com `xcodebuild test` até implementar login(); até lá, valide o
// scaffold só com `xcodebuild build` (compilação).
struct LoginViewModelTests {
    final class FakeAuthRepository: AuthRepository {
        var shouldSucceed = true

        func login(email: String, password: String) async throws {
            if !shouldSucceed {
                throw AppError.invalidCredentials
            }
        }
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

- [ ] **Step 3: Create `LoginView`**

```swift
// blueplanet_ios/Auth/Presentation/LoginView.swift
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
```

- [ ] **Step 4: Build to confirm it compiles**

Run: `xcodebuild build -project blueplanet_ios.xcodeproj -scheme blueplanet_ios -destination 'platform=iOS Simulator,name=iPhone 17'`
Expected: BUILD SUCCEEDED

- [ ] **Step 5: Commit**

```bash
git add blueplanet_ios/Auth/Presentation/LoginViewModel.swift blueplanet_iosTests/Auth/LoginViewModelTests.swift blueplanet_ios/Auth/Presentation/LoginView.swift
git commit -m "feat: add LoginViewModel mold, example test, and LoginView UI"
```

---

### Task 4: Dependency injection — `AppContainer`

**Files:**
- Create: `blueplanet_ios/DI/AppContainer.swift`

**Interfaces:**
- Consumes: `AuthRepository`, `FirebaseAuthRepository`, `LoginUseCase` (Task 2).
- Produces: `@Observable final class AppContainer { let authRepository: AuthRepository; let loginUseCase: LoginUseCase; init() }`.

- [ ] **Step 1: Create `AppContainer`**

```swift
// blueplanet_ios/DI/AppContainer.swift
import Observation

@Observable
final class AppContainer {
    let authRepository: AuthRepository
    let loginUseCase: LoginUseCase

    init() {
        let authRepository = FirebaseAuthRepository()
        self.authRepository = authRepository
        self.loginUseCase = LoginUseCase(repository: authRepository)
    }
}
```

- [ ] **Step 2: Build to confirm it compiles**

Run: `xcodebuild build -project blueplanet_ios.xcodeproj -scheme blueplanet_ios -destination 'platform=iOS Simulator,name=iPhone 17'`
Expected: BUILD SUCCEEDED

- [ ] **Step 3: Commit**

```bash
git add blueplanet_ios/DI/AppContainer.swift
git commit -m "feat: add AppContainer for manual dependency injection"
```

---

### Task 5: Navigation + app wiring

**Files:**
- Create: `blueplanet_ios/Navigation/AppRoute.swift`
- Create: `blueplanet_ios/Navigation/AppNavigationView.swift`
- Modify: `blueplanet_ios/blueplanet_iosApp.swift`
- Delete: `blueplanet_ios/ContentView.swift`

**Interfaces:**
- Consumes: `AppContainer` (Task 4), `LoginView`, `LoginViewModel` (Task 3).
- Produces: `enum AppRoute: Hashable { case login }`; `struct AppNavigationView: View`.

- [ ] **Step 1: Create `AppRoute`**

```swift
// blueplanet_ios/Navigation/AppRoute.swift
enum AppRoute: Hashable {
    case login
}
```

- [ ] **Step 2: Create `AppNavigationView`**

```swift
// blueplanet_ios/Navigation/AppNavigationView.swift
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
                }
            )
        }
    }
}
```

- [ ] **Step 3: Wire `AppContainer` and `AppNavigationView` into the app entry point**

```swift
// blueplanet_ios/blueplanet_iosApp.swift
import SwiftUI
import FirebaseCore

@main
struct blueplanet_iosApp: App {
    @State private var container = AppContainer()

    init() {
        FirebaseApp.configure()
    }

    var body: some Scene {
        WindowGroup {
            AppNavigationView()
                .environment(container)
        }
    }
}
```

- [ ] **Step 4: Delete the now-unused template `ContentView.swift`**

Run: `rm blueplanet_ios/ContentView.swift`

- [ ] **Step 5: Build the full project to validate the scaffold end-to-end**

Run: `xcodebuild build -project blueplanet_ios.xcodeproj -scheme blueplanet_ios -destination 'platform=iOS Simulator,name=iPhone 17'`
Expected: BUILD SUCCEEDED

- [ ] **Step 6: Commit**

```bash
git add blueplanet_ios/Navigation/AppRoute.swift blueplanet_ios/Navigation/AppNavigationView.swift blueplanet_ios/blueplanet_iosApp.swift
git rm blueplanet_ios/ContentView.swift
git commit -m "feat: wire AppContainer and navigation into app entry point"
```

---

## What's next (not part of this plan)

- Implement the real bodies of `LoginUseCase.execute`, `FirebaseAuthRepository.login`, and `LoginViewModel.login` (the project owner does this by hand, as a Swift/Firebase learning exercise). Once done, run the `LoginViewModelTests` example with `xcodebuild test` to validate.
- Register, Feed, Post, and Profile features follow the same `Domain`/`Data`/`Presentation` pattern established here, each as its own future plan.
