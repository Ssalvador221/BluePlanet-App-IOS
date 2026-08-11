# BluePlanet iOS — Implementação completa de Login, Registro e Logout (design)

## Contexto

O scaffold de MVVM + Clean Architecture já existe ([[2026-08-10-mvvm-clean-architecture-scaffold-design]]).
O usuário vinha implementando `LoginUseCase`, `FirebaseAuthRepository.login` e
`LoginViewModel.login` manualmente como exercício de aprendizado, mas o WIP atual não compila:
`LoginViewModel.login()` chama `loginUseCase.execute(...)` passando uma closure de completion que
não existe na assinatura (`execute(email:password:) async throws`). `register`/`logout` continuam
`fatalError("not implemented")`, não existe `RegisterView`, e não há tela pós-login (Feed ainda
não existe). O usuário pediu explicitamente para a Claude implementar tudo agora (login, registro
e logout), abandonando por ora o exercício manual nessas classes.

## Objetivo

Deixar o fluxo de autenticação completo e testável de ponta a ponta: login, registro, logout e
persistência de sessão entre lançamentos do app, seguindo os mesmos padrões (Domain/Data/
Presentation, `UiState<T>`, `AppError`) já estabelecidos pelo scaffold do Login.

## Arquitetura / fluxo de navegação

- `AuthRepository` ganha `func currentUserEmail() -> String?` (leitura síncrona de
  `Auth.auth().currentUser?.email`, sem round-trip de rede).
- Novos use cases: `RegisterUseCase`, `LogoutUseCase` (mesmo molde de `LoginUseCase`).
- `AppContainer` ganha `registerUseCase` e `logoutUseCase`.
- `AppNavigationView` passa a ser o switch de raiz da sessão: no `init`, lê
  `container.authRepository.currentUserEmail()` em `@State private var loggedInEmail: String?`.
  - Se não-nil → mostra `HomeView` diretamente.
  - Se nil → mostra o `NavigationStack` atual com `LoginView`, com push para `RegisterView` via
    `AppRoute.register`.
  - Sucesso de login/registro seta `loggedInEmail`; sucesso de logout limpa `loggedInEmail` e
    reseta o `path` da stack.
  - É uma troca de raiz, não um push — não deve existir "voltar" de Home para Login nem de Login
    para Home.
- `AppRoute` ganha o caso `.register`.

## Componentes

- **Fix do `LoginViewModel.login()`**: remover a chamada com closure inexistente; usar
  `try`/`catch` em volta de `try await loginUseCase.execute(...)`, preenchendo `state` com
  `.success(())` ou `.error(mensagem)`.
- **`RegisterViewModel`/`RegisterView`**: mesmo formato do Login, mais um campo
  `confirmPassword`. Botão desabilitado se algum campo estiver vazio ou se as senhas não
  coincidirem; mensagem de "senhas não coincidem" é validação local (não é um caso de
  `AppError`).
- **`HomeViewModel`/`HomeView`**: tela placeholder mínima — mostra o email logado e um botão
  "Sair" que chama `LogoutUseCase`; sucesso aciona `onLogout()` para a `AppNavigationView` trocar
  a raiz de volta para Login. Existe só para o loop login → home → logout → login ser testável;
  não é a Feed real.
- **`FirebaseAuthRepository`**: implementar `register` (`Auth.auth().createUser(withEmail:
  password:)`), `logout` (`Auth.auth().signOut()` — síncrono/`throws` no SDK, envolvido para
  caber na assinatura `async` do protocolo) e `currentUserEmail()`.

## Tratamento de erro

O código atual de `login` tem `catch let error as AppError` — inalcançável, porque os erros que o
Firebase lança não são `AppError`. Substituir por um mapeamento real de `AuthErrorCode` (via
`NSError.code`) para os casos existentes de `AppError`, reaproveitado por login e registro:

- `.wrongPassword`, `.userNotFound`, `.invalidEmail` → `.invalidCredentials`
- `.emailAlreadyInUse` → `.emailAlreadyInUse`
- `.weakPassword` → `.weakPassword`
- `.networkError` → `.networkError`
- qualquer outro → `.unknown(descrição do erro original)`

Fica como um helper privado em `FirebaseAuthRepository`, chamado pelos dois métodos.

## Testes

- Corrigir o preview de `LoginView` (`PreviewAuthRepository` precisa conformar ao protocolo
  inteiro, incluindo `register`/`logout`/`currentUserEmail`, senão não compila mais).
- Testes unitários (Swift Testing, mesmo padrão do exemplo existente em `blueplanet_iosTests`)
  para `LoginUseCase`, `RegisterUseCase`, `LogoutUseCase` contra repositórios fake, e para as
  transições de estado dos três ViewModels (`idle` → `loading` → `success`/`error`).

## Splash screen + animação de órbita

Adicionado depois da aprovação inicial do spec, a pedido do usuário.

- **`PlanetOrbitView`** (componente reutilizável, sem assets — só SF Symbols/formas): um
  "planeta" (círculo com gradiente radial) com um "foguete" (`Image(systemName:
  "paperplane.fill")` rotacionado) orbitando ao redor, via um container que gira continuamente
  (`rotationEffect` animado com `.linear(duration:).repeatForever(autoreverses: false)`) e o
  foguete deslocado do centro por um raio fixo. Parametrizado por `planetDiameter`,
  `rocketSize` e `orbitDuration` para caber tanto grande (Splash) quanto pequeno (Home).
- **`SplashView`** (novo, `Splash/Presentation/`): `PlanetOrbitView` grande centralizada + título
  "BluePlanet". Sem ViewModel — só um `.task` que aguarda ~1.5s (tempo mínimo pra a animação ser
  percebida) e então sinaliza conclusão.
- **`AppNavigationView`**: a raiz passa a ter 3 fases (`.splash`, `.home(email)`, `.auth`) em vez
  de um bool. Fica em `.splash` até o `.task` da Splash terminar; a partir daí, decide `.home`/
  `.auth` com a mesma checagem de `currentUserEmail()` já desenhada para persistência de sessão.
- **`HomeView`**: ganha uma `PlanetOrbitView` pequena como cabeçalho decorativo, acima do
  email/botão de logout.

## Fora de escopo

- Feed real (a `HomeView` é só um placeholder de teste do fluxo de auth).
- Validação de força de senha no cliente antes de chamar o Firebase (a mensagem de
  `.weakPassword` já cobre isso via erro do backend).
- Recuperação de senha ("esqueci minha senha") — não foi pedido.
- Login social (Google/Apple) — o Android atual também não tem.
