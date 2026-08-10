# BluePlanet iOS — Scaffold MVVM + Clean Architecture (design)

## Contexto

BluePlanet-App já existe em Android (Kotlin + Jetpack Compose + Clean Architecture, Hilt,
Firebase Auth/Firestore/Storage) — projeto de portfólio institucional (curso SESI/SENAI). O
objetivo aqui é recriar o mesmo app nativamente em iOS (Swift + SwiftUI), com a mesma
responsabilidade de features, para o usuário praticar Swift/SwiftUI implementando a lógica ele
mesmo a partir de um scaffold já organizado.

## Objetivo

Montar a estrutura de projeto iOS (pastas, protocolos base, DI, navegação, stubs de feature) e
implementar a `LoginView` (UI) + moldes das classes de login (`AuthRepository`,
`FirebaseAuthRepository`, `LoginUseCase`, `LoginViewModel`) para o usuário preencher a lógica de
integração com Firebase Auth. As demais features (Registro, Feed, Post, Profile, Splash) ficam
como stubs vazios, seguindo o mesmo padrão, para implementação posterior.

## Escopo de features (paridade com o Android)

Splash → Login/Registro → Feed (lista de posts) → Detalhe do Post (deletar se autor) → Criar
Post → Perfil (editar nome/foto, logout). Sem like/comentário (fora de escopo, mesma decisão do
Android).

## Arquitetura

MVVM + Clean Architecture organizada por feature (não por camada no topo), espelhando a
estrutura do repositório Android:

- **Domain** — protocolos de repositório e use cases, sem import de Firebase/SwiftUI.
- **Data** — implementações dos repositórios usando Firebase iOS SDK (Auth, Firestore,
  Storage) via async/await.
- **Presentation** — um `ViewModel` (`@Observable`, framework Observation) por tela expondo um
  `UiState<T>` genérico (`.idle` / `.loading` / `.success(T)` / `.error(String)`), e a `View`
  SwiftUI correspondente.

### Estrutura de pastas

```
blueplanet_ios/
├─ Core/
│  ├─ UiState.swift
│  ├─ AppError.swift
│  └─ Theme/
├─ DI/
│  └─ AppContainer.swift
├─ Navigation/
│  ├─ AppRoute.swift
│  └─ AppNavigationView.swift
├─ Splash/
│  └─ Presentation/
├─ Auth/
│  ├─ Domain/
│  │  ├─ AuthRepository.swift
│  │  └─ LoginUseCase.swift
│  ├─ Data/
│  │  └─ FirebaseAuthRepository.swift
│  └─ Presentation/
│     ├─ LoginViewModel.swift
│     ├─ LoginView.swift
│     └─ RegisterView.swift (stub)
├─ Feed/        (stub — Home + PostDetail)
├─ Post/        (stub — CreatePost)
└─ Profile/     (stub)
```

## Tratamento de erro

Sem `Result<T>` selado customizado (Swift já tem `Result` nativo + `async throws`, que é
idiomático). Um `AppError: Error` enum com casos mapeados a partir dos erros do Firebase (ex:
`.emailAlreadyInUse`, `.invalidCredentials`, `.unknown`), com mensagens em PT-BR reaproveitadas
do app Android atual (ex.: "Email já utilizado, utilize outro email!").

## Injeção de dependência

Sem framework (sem Hilt/Factory/Swinject). Um `AppContainer` único, montado em
`blueplanet_iosApp.swift` e injetado via `.environment()` do SwiftUI, monta manualmente
repositórios e use cases no `init`.

## Navegação

`AppRoute` enum (`.splash`, `.login`, `.register`, `.feed`, `.postDetail(id:)`, `.createPost`,
`.profile`) com um `NavigationStack` raiz controlado por um `AppRouter` `@Observable` simples
(path de rotas) — equivalente ao `BluePlanetNavHost`/`Routes.kt` do Android.

## Divisão de trabalho — feature Auth (Login)

- **Entregue neste scaffold**: `LoginView.swift` completa e funcional na UI (campos de
  email/senha, botão, estado de loading, mensagem de erro, link para Registro), consumindo um
  `LoginViewModel` cujo corpo ainda não existe.
- **Moldes com TODO** (assinatura completa, corpo com `TODO`/`fatalError("not implemented")`):
  `AuthRepository` (protocolo), `FirebaseAuthRepository`, `LoginUseCase`, `LoginViewModel`.
- **A implementar pelo usuário**: a lógica de login de ponta a ponta nessas 4 classes, usando o
  Firebase Auth SDK (`Auth.auth().signIn(withEmail:password:)` etc.), como exercício de
  aprendizado de Swift.
- Demais features (Registro, Feed, Post, Profile, Splash): apenas stubs de pasta/arquivo vazios
  seguindo o mesmo padrão, sem molde de assinatura ainda.

## Backend

Mesmo projeto Firebase do Android (Auth + Firestore + Storage compartilhados entre as duas
plataformas). Adicionar um app iOS ao projeto Firebase existente. `GoogleService-Info.plist`
fica fora do controle de versão (`.gitignore`) — o usuário baixa o arquivo real do Firebase
Console e substitui um placeholder.

Firebase SDK via Swift Package Manager (`firebase-ios-sdk`), módulos: `FirebaseAuth`,
`FirebaseFirestore`, `FirebaseStorage`.

## Testes

Swift Testing (já presente no target `blueplanet_iosTests`, mesmo padrão do template atual).
Neste scaffold: um `LoginViewModelTests.swift` de exemplo, usando um `AuthRepository` fake, para
o usuário seguir o padrão ao testar suas próprias implementações.

## Fora de escopo (deste scaffold inicial)

- Implementação real da lógica de `AuthRepository`/`FirebaseAuthRepository`/`LoginUseCase`/
  `LoginViewModel` (fica com o usuário).
- Implementação de Registro, Feed, Post, Profile (apenas stubs vazios).
- Like/comentário nos posts (fora de escopo também no Android).
- Troca de backend (permanece Firebase).
