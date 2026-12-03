# ☕ Coffee Shop — Design System + Sample App (Flutter · MVVM)

Projeto da disciplina **Mobile II**. Tem um Design System próprio em Flutter, que **mora no git**
(`packages/design_system`) e segue a **prévia 04** (`/visual-nao-implementado-04`), o padrão do
visual, das animações e dos sons do projeto (constitution 2.0.0). O ponto de partida foi o arquivo
Figma [*Coffee Shop Mobile App Design (Community)*](https://www.figma.com/design/JpAfa1wvkvsNYCqNHDupoe/Coffee-Shop-Mobile-App-Design--Community-), hoje só referência
histórica. O app usa esse Design System para construir um app de cafeteria completo, aplicando os padrões
de projeto estudados no semestre (MVVM, Factory, Coordinator, Delegate, Repository...).

| Entrega | Onde está |
|---|---|
| 1. Tema do app | `packages/design_system/lib/src/foundations/` · [docs/DESIGN_SYSTEM.md](docs/DESIGN_SYSTEM.md) |
| 2. Protótipo das telas | **Prévia 04** (padrão vigente): `.claude/skills/visual-nao-implementado-04/index.html` · histórico: [Figma — Coffee Shop · Protótipo MVVM](https://www.figma.com/design/8qy8qmLBgPNBWZfcm4jEw6) |
| 3. Biblioteca de componentes | `packages/design_system/lib/src/components/` |
| 3. Sample App do Design System | `packages/design_system/example/` |
| 3. App | `lib/` (cenas MVVM) |
| 4. Documentação da API | [Contrato da API](#5-contrato-da-api) · [docs/API.md](docs/API.md) · [openapi.yaml](packages/api_contract/openapi.yaml) |
| Arquitetura e padrões | [docs/ARQUITETURA.md](docs/ARQUITETURA.md) |

---

## 1. Visão geral do sistema

O repositório é dividido em três partes independentes:

```
┌───────────────────────── App (lib/) ─────────────────────────┐
│ Cenas MVVM: Launch · Onboarding · Login · Boas-vindas ·      │
│ Senha · Cadastro · Recuperar senha · Aceite dos termos ·     │
│ Documento legal · Endereço · Home · Detalhes · Pedido ·      │
│ Acompanhamento                                               │
└───────────────┬──────────────────────────────┬───────────────┘
                │ usa                          │ usa
┌───────────────▼──────────────┐ ┌─────────────▼────────────────┐
│ packages/design_system       │ │ packages/core                │
│ Tokens, tema claro/escuro e  │ │ Modelos, ApiClient (contrato)│
│ 18 componentes               │ │ cliente HTTP, sessão,        │
│ + Sample App (example/)      │ │ carrinho e repositórios      │
└──────────────────────────────┘ └──────────────────────────────┘
```

- **Design System** — não conhece regras de negócio. Só tokens visuais e componentes.
- **Core** — não conhece telas. Só dados: modelos, contrato da API, o cliente HTTP do servidor
  e o simulador em memória usado nos testes.
- **Contrato** (`packages/api_contract`) e **servidor** (`server/`) — o contrato único da API e o
  servidor de demonstração com Postgres, separado do app.
- **App** — junta os dois em cenas, uma pasta por tela.

## 2. Funcionalidades do app

| Tela | O que faz |
|---|---|
| **Launch** ("tela invisível") | Pergunta ao servidor se há uma conta lembrada neste aparelho. Se há, vai para a **Boas-vindas**; se não, para o Onboarding (decisão da spec 005: antes ia direto à Home) |
| **Onboarding** | Tela de abertura da marca, botão "Começar" |
| **Login** | "E-mail ou usuário" e senha, "Continuar com Google/Apple" (simulado), "Criar conta" e "Esqueci minha senha". Erro sempre "Usuário ou senha incorretos." |
| **Boas-vindas** | Foto (ou iniciais) e nome da conta lembrada. Sessão válida: "Entrar" leva à Home com 1 toque. Sessão vencida: tela de senha (ou a folha do Google/Apple). "Trocar de conta" esquece o aparelho |
| **Senha** | Mesma foto e nome, só o campo de senha e "Esqueci minha senha". Também abre **por cima** quando a sessão vence no meio do uso, e ao entrar a tela de baixo continua |
| **Cadastro** | Nome, usuário, e-mail, senha (com as regras na tela), foto opcional (galeria ou câmera) e o aceite dos Termos e da Política. Confirmação do e-mail **simulada** |
| **Recuperar senha** | Código de 6 dígitos que chega na **caixa de demonstração** (15 min de validade, novo pedido depois de 60 s) e a senha nova |
| **Aceite dos termos** | Aparece quando há versão nova dos Termos ou da Política, ou no primeiro acesso pelo Google/Apple. "Aceitar" segue; "Sair" / "Agora não" sai da conta |
| **Documento legal** | Termos de Uso, Política de Privacidade e Créditos, em texto puro, com a versão e a data de vigência |
| **Endereço** | Obrigatório no primeiro acesso: CEP (busca rua e setor), quadra, lote, complemento e referência. Só Palmas-TO |
| **Home** | Localização, barra de busca (abre a tela de busca), filtro e "Ver todos" (abrem o catálogo), banner promocional, abas de categoria, grade de produtos, botão "+" que adiciona ao carrinho, barra inferior com 5 abas (Início, Catálogo, Favoritos, Sacola com contador, Notificações), fixa na tela: entre Início, Catálogo e Favoritos só o conteúdo troca, com esmaecer, popup "Indicação do dia", tema claro/escuro e sair |
| **Busca** | A barra sobe ao topo (380 ms); busca por nome, descrição, grão e origem, sem diferenciar acentos, depois de 300 ms sem digitar e com 2 a 50 caracteres; últimas 5 buscas guardadas só no aparelho; "Mais pedidos" com o campo vazio; sem resultado, "Ver catálogo" |
| **Catálogo** | Todos os cafés, com as categorias do servidor, o total ("7 cafés") e a lista paginada; aberto já filtrado pelo "Ver todos" |
| **Favoritos** | Os favoritos da conta, guardados no servidor (o mesmo em qualquer aparelho); o coração muda na hora e volta se a gravação falhar |
| **Detalhes** | Foto, avaliação, diferenciais, descrição com "Ler mais", cartão do **grão** (nome, origem e torra), índices de amargor, doçura, acidez e corpo em grãos (o índice ausente some), tamanhos com o volume em ml e preço por tamanho, **avaliações** (média, total, as 5 mais recentes e "Ver mais", só leitura nesta onda), favoritar, "Comprar agora" |
| **Pedido** | Entregar ou retirar, endereço, itens com controle de quantidade, desconto, resumo recalculado pela API a cada mudança, forma de pagamento, "Fazer pedido" |
| **Acompanhamento** | Tempo restante, barra de 4 etapas, status do pedido e card do entregador. "Atualizar status" avança o pedido pela rota de demonstração (`POST /demo/orders/{id}/advance`) |

**Contas de demonstração** (detalhes em [docs/SIMULACOES.md](docs/SIMULACOES.md)):

| Conta | Como entrar | Para ver |
|---|---|---|
| **Ana Souza** | `ana@coffee.dev` **ou** `ana`, senha `123456` | o caminho comum, com endereço |
| **Bia Google** | "Continuar com Google" (simulado) | entrada pelo Google |
| **Caio Apple** | "Continuar com Apple" (simulado) | entrada pela Apple |
| **Davi Sem Endereço** | `davi@coffee.dev` ou `davi`, senha `123456` | o cadastro obrigatório do endereço |

A senha `123456` existe **só nesta demonstração**: contas novas precisam de 8 a 72 caracteres,
com letra e número. Valores em **R$**, dados de demonstração em **Palmas-TO** (loja na Praça dos
Girassóis).

**Termos, privacidade e créditos (spec 021-A):** o app é um projeto de estudo, sem fins
comerciais. Os Termos de Uso, a Política de Privacidade e os Créditos 1.0 ficam no servidor
(`GET /v1/legal`) e aparecem no cadastro, no aceite e no rodapé "Projeto de estudo · sem fins
comerciais". São textos de um projeto acadêmico, não um parecer jurídico. Quando uma versão nova é
publicada (rota de demonstração), toda conta precisa aceitar de novo antes de continuar.

**Notas e indicação do dia (spec 006):** a nota e o total de avaliações de cada café são
calculados pelo servidor a partir das avaliações (café sem avaliação mostra "Ainda sem
avaliações"). Depois que a Home carrega sem erro, o app pede a indicação do dia ao servidor (café
da mesma categoria ou do mesmo grão de um pedido seu, ou o mais pedido da loja) e mostra o popup
com a chance que vem do servidor (`RECOMMENDATION_CHANCE`, padrão 25%), uma vez por abertura do
app. Regras em [docs/SIMULACOES.md](docs/SIMULACOES.md).

**Inter telas (specs 003 e 004):** toda espera que bloqueia a tela mostra o café fumegante com a
frase do fluxo ("Entrando…", "Preparando seu cardápio…"); cada erro previsto tem a sua tela
animada (sem internet, fora do ar, algo deu errado, copo vazio) com "Tentar novamente" ou um
destino seguro, sem perder o carrinho. Catálogo: [docs/INTER_TELAS.md](docs/INTER_TELAS.md).

## 3. Design System

### Tema

O padrão visual é a **prévia 04**: a prévia decide **como fica** (cores, desenho, movimento,
som) e as specs decidem **o que acontece**; onde a prévia está desatualizada (ex.: "Dinheiro"),
vale a spec. Os tokens nasceram dos estilos *Color Foundation* do Figma e foram ajustados à
prévia. Os componentes nunca usam hexadecimal: leem papéis semânticos com
`context.colors.<papel>` e as cores fixas das cenas (palco escuro, crema, fumaça, banner) com
`context.sceneColors.<papel>`. Feedback: `success` `#2E9E6A` e `danger` `#D6453D`; o selo
"Promo" fica `#ED5151`.

| Token | Claro | Escuro |
|---|---|---|
| `primary` | `#C67C4E` | `#C67C4E` |
| `primaryContainer` | `#F9F2ED` | `#3B2A20` |
| `background` | `#F9F9F9` | `#141110` |
| `surface` | `#FFFFFF` | `#211C19` |
| `textPrimary` | `#242424` | `#F5EDE8` |
| `textSecondary` | `#A2A2A2` | `#A89C94` |
| `border` | `#E3E3E3` | `#3D342E` |

- **Tipografia:** Sora — `display 32`, `headline 20`, `title 16`, `body 14`, `caption 12`, `price 18`...
- **Espaçamento:** 4 · 8 · 12 · 16 · 24 · 32 · 48 (margem lateral das telas = 24)
- **Raios:** 6 · 8 · 12 · 16 · 24

A tabela completa está em [docs/DESIGN_SYSTEM.md](docs/DESIGN_SYSTEM.md).

### Componentes

Cada componente fica em `packages/design_system/lib/src/components/<nome>/` com três arquivos:

| Arquivo | Papel |
|---|---|
| `<nome>_view_model.dart` | Dados e estado de uma instância, mais os callbacks delegados (`onPressed`, `onChanged`...) |
| `<nome>_factory.dart` | Cria as variantes válidas da prévia (`primary`, `addItem`, `size`...) |
| `<nome>_component.dart` | Widget que só desenha a ViewModel |

Componentes disponíveis: **ActionButton**, **AppTextField**, **SelectableChip**, **CategoryTabs**,
**SegmentedControl**, **BottomNavBar**, **TopBar**, **ProductCard**, **PromoBanner**,
**FeatureBadge**, **QuantityStepper**, **CartItemTile**, **ActionTile**, **SummaryRow**,
**StepProgress**, **StatusCard**, **StateView**, **PaymentResult**, **CoffeePass**, **AppMessage**
e, na onda 2, **Avatar**, **PasswordRules**, **ProviderButton**, **CodeInput** e **StudyFooter**.
O ActionButton tem também as variantes **milk** (leite) e **glass** (vidro) da prévia, e a
primitiva **CoffeeArt** desenha o café visto de cima no lugar das fotos.

```dart
// Na ViewModel da cena
ActionButtonViewModel get buyButton => ActionButtonFactory.primary(
      label: 'Comprar agora',
      isEnabled: product.isAvailable,
      onPressed: buyNow, // Delegate: o botão não sabe o que acontece
    );

// Na View
ActionButtonComponent(viewModel: vm.buyButton)
```

### Sample App do Design System

`packages/design_system/example/` é um catálogo vivo (como um Storybook). Mostra todos os
tokens e todas as variantes e estados de cada componente, nos dois temas, chamando as mesmas
factories que o app usa.

## 4. Arquitetura — MVVM com cenas

Cada tela é uma **cena** em `lib/scenes/<cena>/` com cinco papéis:

| Arquivo | Responsabilidade |
|---|---|
| `<cena>_factory.dart` | `make()` cria Server, Coordinator e ViewModel, e devolve a View pronta |
| `<cena>_view.dart` | Interface. Só desenha e repassa eventos para a ViewModel |
| `<cena>_view_model.dart` | Estado e ações (`ChangeNotifier`). Recebe o Server e o Coordinator |
| `<cena>_coordinator.dart` | Navegação e mensagens |
| `<cena>_server.dart` | Protocolo do servidor (interface) e sua implementação |

```dart
// server → coordinator → viewModel(server, coordinator) → View(viewModel)
static Widget make() {
  final server = DefaultLoginServer(authRepository: deps.authRepository);
  final coordinator = DefaultLoginCoordinator();
  final viewModel = LoginViewModel(server: server, coordinator: coordinator);
  return LoginView(viewModel: viewModel);
}
```

### Fluxo de navegação

```mermaid
flowchart LR
  Launch{{Launch}} -->|sem conta lembrada| Onboarding
  Launch -->|conta lembrada| BoasVindas[Boas-vindas]
  Onboarding --> Login
  Login --> Cadastro
  Login --> Recuperar[Recuperar senha]
  BoasVindas -->|sessão vencida| Senha
  Login & Cadastro & BoasVindas & Senha --> Etapas{{Depois de entrar}}
  Etapas -->|termos novos| Termos[Aceite dos termos]
  Etapas -->|sem endereço| Endereco[Endereço]
  Etapas --> Home
  Home -->|card| Detalhes
  Home -->|sacola| Pedido
  Detalhes -->|Comprar agora| Pedido
  Pedido -->|Fazer pedido| Acompanhamento
  Acompanhamento --> Home
  Home -->|Sair| Login
```

### Padrões de projeto aplicados

| Padrão | Onde |
|---|---|
| **MVVM** | Todas as cenas |
| **Factory** | `*Factory.make()` das cenas e factories dos componentes |
| **Coordinator** | Navegação fora da View e da ViewModel |
| **Delegate** | Callbacks das ViewModels de componente |
| **Strategy / Protocolo** | `ApiClient` (mock ou HTTP real), `SessionStore`, `RememberVault`, `*Server`; no servidor, as integrações simuladas trocáveis (e-mail, Google/Apple, carteiro, CEP) |
| **Fila de etapas** | `PostLoginRouter`: depois de entrar, aceite dos termos → endereço → Home |
| **Decorator** | `AuthorizedApiClient` adiciona o token a toda requisição |
| **Repository** | `AuthRepository`, `CatalogRepository`, `OrderRepository` |
| **Observer** | `CartStore`, `FavoritesStore`, `ThemeController` |
| **Singleton** | `AppDependencies.instance` (composition root) |
| **Composite** | `CategoryTabs` (feito de chips), `CartItemTile` (contém um stepper) |

Detalhes, diagrama de sequência e regras em [docs/ARQUITETURA.md](docs/ARQUITETURA.md).

## 5. Contrato da API

O app consome uma API REST em JSON, atendida por um **servidor de demonstração separado do app**
(`server/`, Dart + Postgres, spec 002). O app só fala com ele pelo contrato abaixo. O simulador
em memória (`MockApiClient`) fica só para os testes, e os dois passam pela mesma bateria de
testes de contrato.

- **Fonte única:** [`packages/api_contract/openapi.yaml`](packages/api_contract/openapi.yaml)
  (OpenAPI 3.0.3) · **versão 1.2.0** (onda 3: grão, avaliações, favoritos, indicação do dia, busca e catálogo) · histórico em
  [docs/API_CHANGELOG.md](docs/API_CHANGELOG.md).
- **Endereço base:** `http://localhost:8080/v1` (web e iOS) · `http://10.0.2.2:8080/v1` (emulador Android).
- **Autenticação:** `Authorization: Bearer <token>` em todas as rotas, menos as marcadas "não";
  o token vale 24 h (`SESSION_TTL_SECONDS`). A conta lembrada usa um lembrete à parte: na web, o
  cookie `cs_remember` (`HttpOnly`); no celular, no corpo da resposta, guardado no armazenamento
  seguro do aparelho.
- **Termos:** com uma versão nova publicada, as rotas com login respondem
  `403 terms_acceptance_required` até a conta aceitar (menos `/me`, o aceite e o logout).
- **Erro:** `{ "error": { "code", "message", "details"? } }` — códigos em [docs/API.md](docs/API.md#erros).
  O que o app mostra para cada código (loading, sem internet, fora do ar, copo vazio…):
  [docs/INTER_TELAS.md](docs/INTER_TELAS.md).
- **Moeda:** real (**R$**), número com 2 casas. **Datas:** UTC com `Z`. **Dados de demonstração:**
  Palmas-TO, loja na Praça dos Girassóis.
- Rotas **Simulado** existem só para a demonstração: [docs/SIMULACOES.md](docs/SIMULACOES.md).

| Método | Rota | Login | Usada por | Detalhe |
|---|---|---|---|---|
| GET | `/health` | não | Aviso de fora do ar (002/004) | [ver](docs/API.md#get-health) |
| POST | `/auth/login` | não | Login e tela de senha (`identifier` = e-mail ou usuário) | [ver](docs/API.md#post-authlogin) |
| POST | `/auth/register` | não | Cadastro | [ver](docs/API.md#post-authregister) |
| POST | `/auth/external` | não | "Continuar com Google/Apple" (comprovante simulado) | [ver](docs/API.md#post-authexternal) |
| POST | `/auth/remembered` | não (lembrete) | Launch (conta lembrada) | [ver](docs/API.md#post-authremembered) |
| POST | `/auth/resume` | não (lembrete) | Boas-vindas ("Entrar") | [ver](docs/API.md#post-authresume) |
| POST | `/auth/logout` | sim | Sair, Trocar de conta (esquece o aparelho) | [ver](docs/API.md#post-authlogout) |
| POST | `/auth/password/forgot` | não | Recuperar senha (pedir o código) | [ver](docs/API.md#post-authpasswordforgot) |
| POST | `/auth/password/reset` | não | Recuperar senha (código e senha nova) | [ver](docs/API.md#post-authpasswordreset) |
| GET | `/me` | sim | Launch, Home | [ver](docs/API.md#get-me) |
| PUT, DELETE | `/me/avatar` | sim | Cadastro (foto de perfil) | [ver](docs/API.md#put-meavatar) |
| GET | `/avatars/{id}` | não | Foto nas boas-vindas e na tela de senha | [ver](docs/API.md#get-avatarsid) |
| GET | `/legal` | não | Cadastro e aceite (versões vigentes) | [ver](docs/API.md#get-legal) |
| GET | `/legal/{type}` | não | Documento legal (termos, privacidade, créditos) | [ver](docs/API.md#get-legaltype) |
| POST | `/me/legal-acceptance` | sim | Aceite dos termos | [ver](docs/API.md#post-melegal-acceptance) |
| GET | `/cep/{cep}` | sim | Endereço (busca o CEP pelo servidor) | [ver](docs/API.md#get-cepcep) |
| PUT | `/me/address` | sim | Endereço (salvar) | [ver](docs/API.md#put-meaddress) |
| GET | `/categories` | sim | Home (abas) | [ver](docs/API.md#get-categories) |
| GET | `/products?categoryId=&q=` | sim | Home (grade por categoria) | [ver](docs/API.md#get-products) |
| GET | `/products/{id}` | sim | Detalhes | [ver](docs/API.md#get-productsid) |
| GET | `/products/{id}/reviews?limit=&offset=` | sim | Detalhes (avaliações, "Ver mais") | [ver](docs/API.md#get-productsidreviews) |
| GET | `/me/favorites` | sim | Favoritos, Home (corações) | [ver](docs/API.md#get-mefavorites) |
| PUT, DELETE | `/me/favorites/{productId}` | sim | Coração nos Detalhes e nos Favoritos | [ver](docs/API.md#put-mefavoritesproductid) |
| GET | `/me/recommendation` | sim | Home (popup "Indicação do dia"; `204` sem indicação) | [ver](docs/API.md#get-merecommendation) |
| GET | `/catalog/products?q=&categoryId=&offset=` | sim | Busca e Catálogo | [ver](docs/API.md#get-catalogproducts) |
| GET | `/catalog/popular` | sim | Busca ("Mais pedidos") | [ver](docs/API.md#get-catalogpopular) |
| GET | `/promotions` | sim | Home (banner) | [ver](docs/API.md#get-promotions) |
| POST | `/orders/quote` | sim | Pedido (resumo) | [ver](docs/API.md#post-ordersquote) |
| POST | `/orders` | sim | Pedido ("Fazer pedido"; exige `Idempotency-Key`) | [ver](docs/API.md#post-orders) |
| GET | `/orders/{id}` | sim | Acompanhamento (só leitura) | [ver](docs/API.md#get-ordersid) |
| POST | `/demo/orders/{id}/advance` | sim | Acompanhamento ("Atualizar status") — **Simulado** | [ver](docs/API.md#post-demoordersidadvance) |
| POST | `/demo/reset` | chave | **Não utilizada pelo app** — só demonstração, **Simulado** | [ver](docs/API.md#post-demoreset) |
| GET | `/demo/inbox?to=` | não | Recuperar senha (aviso "Caixa de demonstração") — **Simulado** | [ver](docs/API.md#get-demoinbox) |
| POST | `/demo/legal/{type}/publish` | chave | **Não utilizada pelo app** — publica versão nova dos termos, **Simulado** | [ver](docs/API.md#post-demolegaltypepublish) |

## 6. Estrutura de pastas

```
.
├── lib/
│   ├── main.dart
│   ├── app/                    # Composition root, navegação global, CoffeeApp
│   │   └── inter_screens/      # Loading e erros previstos: textos, catálogo, prioridade (spec 004)
│   │                           # post_login_router (etapas depois de entrar), session_expired, secure_storage_vault
│   └── scenes/                 # launch, onboarding, login, welcome, password, register, password_recovery,
│                               # terms_acceptance, legal_document, address_form, home, product_detail, order, order_tracking
├── packages/
│   ├── design_system/
│   │   ├── lib/src/foundations/  # Cores, tipografia, espaçamento, tema
│   │   ├── lib/src/primitives/   # ProductImage, RatingLabel, SectionTitle
│   │   ├── lib/src/components/   # 25 componentes (Component/ViewModel/Factory), com StateView, PaymentResult e CoffeePass
│   │   ├── lib/src/animations/   # Animações de estado por id, com linha do tempo e registro (spec 003)
│   │   └── example/              # Sample App do Design System
│   ├── api_contract/           # Contrato único (openapi.yaml), validador e bateria única de testes (Dart puro)
│   └── core/
│       ├── lib/src/api/          # ApiClient, HttpApiClient (app), MockApiClient (só testes), MockDatabase
│       ├── lib/src/models/       # User, Product, Order...
│       ├── lib/src/repositories/
│       ├── lib/src/session/      # SessionStore ("chave salva") e RememberVault (conta lembrada)
│       └── test/contract/        # A bateria do contrato contra o simulador e, por HTTP, contra o servidor
├── server/                     # Servidor de demonstração (Dart + shelf + Postgres), separado do app
│   ├── bin/                    # server.dart (sobe), migrate.dart, reset.dart
│   ├── lib/src/                # config, db, http (middlewares), auth, avatars, legal, address, catalog, orders, health, demo, seed
│   ├── migrations/             # 001_base.sql e as da onda 2 (contas, termos, endereço)
│   ├── tool/                   # pg_local.ps1 / pg_local.sh (Postgres portátil, sem administrador)
│   └── test/                   # unit, integration e a bateria do contrato contra o handler
├── test/                       # Testes das ViewModels com fakes
├── assets/images/              # Fotos opcionais (sem elas, CoffeeArt)
└── docs/                       # API, Design System, Arquitetura, Inter telas, Assets das animações
```

## 7. Como rodar

Pré-requisito: **Flutter 3.27** ou mais novo. O app busca todos os dados no **servidor de
demonstração** (seção 8): suba o servidor antes.

```bash
# Gera as pastas de plataforma (android/, ios/, web/) sem sobrescrever lib/ e test/
flutter create --platforms=android,ios,web .
flutter pub get
flutter run -d chrome                         # API padrão: mesmo host da página, porta 8080
```

Onde o app procura a API (`lib/app/api_config.dart`):

| Situação | Endereço |
|---|---|
| Web (padrão) | `http://<host da página>:8080/v1` |
| Emulador Android (padrão) | `http://10.0.2.2:8080/v1` |
| Outras plataformas (padrão) | `http://localhost:8080/v1` |
| Escolher outro servidor | `flutter run --dart-define=API_BASE_URL=http://HOST:8080/v1` |
| Sem servidor (simulador em memória) | `flutter run --dart-define=USE_MOCK_API=true` |

Sample App do Design System:

```bash
cd packages/design_system/example
flutter create --platforms=android,ios,web .
flutter run
```

**Imagens (opcional):** coloque fotos em `assets/images/` com os nomes listados em
[assets/images/README.md](assets/images/README.md). Sem elas, o app desenha o café visto de cima
(`CoffeeArt`), como na prévia 04.

## 8. Servidor de demonstração

O servidor (`server/`, spec 002) é um programa **separado do app**: Dart + `shelf` + **Postgres**,
atendendo o contrato 1.2.0 (seção 5). Os dados de demonstração ficam em Palmas-TO, com preços em
R$ e a loja na Praça dos Girassóis. Nada pede administrador.

**Pré-requisitos:** Flutter/Dart (o mesmo do app) e o **PostgreSQL 16+**. Sugestão sem
administrador: o zip de binários do PostgreSQL extraído em `%USERPROFILE%\tools\pgsql`
(`~/tools/pgsql` no macOS/Linux). A skill `/ambiente-dev` lista, confere e instala.

```bash
cd server
cp .env.example .env            # troque DATABASE_PASSWORD (e defina DEMO_RESET_KEY, se quiser o reset pela API)
dart pub get

# Postgres portátil (dados em ~/tools/pgdata): cria o usuário "coffee", os bancos coffee_shop e coffee_test
powershell -ExecutionPolicy Bypass -File tool/pg_local.ps1 init     # Windows (uma vez)
powershell -ExecutionPolicy Bypass -File tool/pg_local.ps1 start    # start | stop | status
# macOS/Linux: sh tool/pg_local.sh init | start | stop | status

dart run bin/server.dart        # migra, aplica o seed se o banco estiver vazio e sobe em :8080
```

Ao subir, o terminal mostra `Coffee Shop API 1.2.0 em http://0.0.0.0:8080/v1`. Sem banco, o
servidor sai com código 1 e a mensagem "Banco de dados indisponível em HOST:PORTA".

| Ação | Comando |
|---|---|
| Só migrar | `dart run bin/migrate.dart` |
| Restaurar o banco ao seed (apaga pedidos e sessões) | `dart run bin/reset.dart` |
| Restaurar pela API (só com `DEMO_MODE=true`) | `POST /v1/demo/reset` com o cabeçalho `X-Demo-Key: <DEMO_RESET_KEY>` |
| Ver o loading (004) com atraso artificial | `SERVER_DEBUG_DELAY_MS=1500` no `.env` (só com `DEMO_MODE=true`) |

**Contas de demonstração:** Ana, Bia Google, Caio Apple e Davi Sem Endereço (tabela na seção 2).
5 senhas erradas bloqueiam a conta por 15 minutos, somando as tentativas pelo e-mail e pelo
usuário; o mesmo IP tem limites próprios (login 20 em 15 min, recuperação 10 em 15 min, cadastro
10 por hora). As variáveis estão em [server/.env.example](server/.env.example); o `.env` fica fora
do git. Variáveis da onda 2:

| Variável | Padrão | Para quê |
|---|---|---|
| `SESSION_TTL_SECONDS` | `86400` | Validade da sessão (vale mais que `SESSION_TTL_HOURS`). Use `120` para ver a tela de senha da conta lembrada |
| `REMEMBER_TTL_DAYS` | `30` | Validade da conta lembrada no aparelho |
| `COOKIE_SECURE` | `false` | `true` só com o servidor em `https` |
| `MAILER` | `demo` | `demo`: código na caixa de demonstração e no terminal; `smtp`: esqueleto, não grava na caixa |
| `EXTERNAL_AUTH` | `simulated` | Google/Apple simulados; `real` fica para a implementação real |
| `CEP_PROVIDER` | `viacep` | `viacep`: consulta real e gratuita, com cache de 30 dias; `simulated`: sem internet |
| `RECOMMENDATION_CHANCE` | `0.25` | Onda 3: chance (0 a 1) de o app mostrar o popup da indicação do dia; `1` mostra sempre, `0` nunca. Fora da faixa, o servidor não sobe |

**CEP (ViaCEP e plano B):** o app nunca chama o serviço de CEP; o servidor consulta o ViaCEP e
guarda o resultado por 30 dias. Se o ViaCEP não responder em 5 s, o servidor aceita o CEP pela
faixa de Palmas (77000-000 a 77299-999) e a pessoa digita a rua e o setor. Detalhes e como trocar
de serviço: [docs/SIMULACOES.md](docs/SIMULACOES.md).

**Ver a onda 2 na tela:** recuperação de senha pela caixa de demonstração; versão nova dos termos
com `POST /v1/demo/legal/terms/publish` (cabeçalho `X-Demo-Key: <DEMO_RESET_KEY>`); conta lembrada
fechando e abrindo a aba.

**Docker (só sugestão, não é necessário):** `server/docker-compose.yml` sobe um Postgres 16 com
as mesmas variáveis, no lugar do portátil.

**Celular na mesma rede (pelo navegador, via link):** o servidor escuta em todas as interfaces
(`0.0.0.0`) e o CORS aceita páginas em `localhost`/`127.0.0.1` e em endereços da **rede local**
(10.x.x.x, 172.16–31.x.x, 192.168.x.x); endereços da internet continuam recusados. Sirva o app na
rede e abra no celular `http://<IP do computador>:5000` (a API é achada sozinha, no mesmo IP,
porta 8080):

```bash
flutter run -d web-server --web-hostname 0.0.0.0 --web-port 5000
```

O firewall do Windows precisa permitir conexões de entrada nas portas 5000 e 8080 (rede
privada). App instalado no aparelho: `--dart-define=API_BASE_URL=http://<IP do computador>:8080/v1`.

## 9. Testes

```bash
flutter analyze
flutter test                          # ViewModels e inter telas (loading, catálogo, prioridade, sem internet)
cd packages/design_system && flutter test  # animações de estado, StateView, resultado do pagamento
cd packages/core && flutter test      # simulador + bateria do contrato + HttpApiClient
cd packages/api_contract && dart test # validador do contrato
cd server && dart test                # servidor: unidade, integração e a bateria do contrato
```

- A **bateria do contrato** é uma só (`packages/api_contract/lib/src/contract_suite.dart`) e roda
  contra o simulador, contra o handler do servidor (com o banco `coffee_test`) e, com o servidor
  de pé, por HTTP:
  `flutter test test/contract/server_contract_test.dart --dart-define=CONTRACT_BASE_URL=http://localhost:8080/v1 --dart-define=CONTRACT_DEMO_KEY=<DEMO_RESET_KEY>`
  (em `packages/core`).
- Nenhum teste do app nem do `core` precisa de servidor. Sem Postgres, os testes do `server/`
  que pedem banco ficam pulados ("Postgres não disponível").

**Nas ondas 3 a 6** ficam só os testes que mostram que o app não quebrou (ViewModels, contrato e
componentes montando); os testes de ponta a ponta e os mais robustos foram deixados para a onda 7
(decisão do dono, 2026-12-03).

Os testes trocam o Server e o Coordinator reais por *fakes*, o que só é possível porque as
ViewModels dependem de interfaces.

## 10. Histórico

A versão anterior deste repositório era só um catálogo de componentes (`lib/common`,
`lib/components`, `lib/screens`). Nesta versão:

- os tokens e componentes foram movidos para o pacote `packages/design_system`, seguindo o
  Figma (paleta *Color Foundation*, fundo `#F9F9F9` etc.);
- o catálogo virou o Sample App em `packages/design_system/example`;
- o app passou a ser construído em cenas MVVM com Server, Coordinator e API mockada.
- 2026-12-02: a **prévia 04** passou a ser o padrão visual (constitution 2.0.0): tokens de
  feedback e de cena, as 14 animações redesenhadas, palco escuro nas inter telas e `CoffeeArt`.
- 2026-12-03: **onda 2** (specs 005, 021-A e 014-A), contrato 1.1.0: login por e-mail ou
  usuário, cadastro com foto, Google/Apple simulados, conta lembrada com boas-vindas, recuperação
  de senha com código, Termos/Política/Créditos com aceite e o endereço obrigatório em Palmas
  (ViaCEP com plano B).
- 2026-12-03: **onda 3** (specs 006 e 031), contrato 1.2.0, constitution 2.1.1: grão e índices
  nos detalhes, ml nos tamanhos, notas calculadas pelas avaliações (só leitura), favoritos no
  servidor com tela própria, popup da indicação do dia, busca com histórico no aparelho
  (`flutter_secure_storage`, decisão D-A; memória na web), catálogo e a barra inferior com 5 abas.
  Testes de ponta a ponta e os mais robustos ficam para depois (ver a nota em "Testes").

## Créditos

Padrão visual: prévia 04 deste projeto (`/visual-nao-implementado-04`). Ponto de partida: *Coffee
Shop Mobile App Design* (Figma Community), reimplementado em Flutter para fins de estudo.
