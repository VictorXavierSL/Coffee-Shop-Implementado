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
│ Cenas MVVM: Launch · Onboarding · Login · Home · Detalhes ·  │
│ Pedido · Acompanhamento                                      │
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
| **Launch** ("tela invisível") | Verifica se existe sessão salva e se o token ainda vale. Vai direto para a Home ou para o Onboarding |
| **Onboarding** | Tela de boas-vindas da marca, botão "Começar" |
| **Login** | E-mail e senha com validação, mensagens de erro da API, estado de carregamento |
| **Home** | Localização, busca, filtro, banner promocional, abas de categoria, grade de produtos, botão "+" que adiciona ao carrinho, favoritos, sacola com contador, tema claro/escuro e sair |
| **Detalhes** | Foto, avaliação, diferenciais, descrição com "Ler mais", tamanhos S/M/L com preço por tamanho, favoritar, "Comprar agora" |
| **Pedido** | Entregar ou retirar, endereço, itens com controle de quantidade, desconto, resumo recalculado pela API a cada mudança, forma de pagamento, "Fazer pedido" |
| **Acompanhamento** | Tempo restante, barra de 4 etapas, status do pedido e card do entregador. "Atualizar status" avança o pedido pela rota de demonstração (`POST /demo/orders/{id}/advance`) |

**Login de demonstração:** `ana@coffee.dev` / `123456`. Valores em **R$**, dados de
demonstração em **Palmas-TO** (loja na Praça dos Girassóis).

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
**StepProgress**, **StatusCard**, **StateView**, **PaymentResult**, **CoffeePass** e **AppMessage**.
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
  Launch{{Launch}} -->|sem sessão| Onboarding
  Launch -->|sessão válida| Home
  Onboarding --> Login
  Login -->|sucesso| Home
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
| **Strategy / Protocolo** | `ApiClient` (mock ou HTTP real), `SessionStore`, `*Server` |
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
  (OpenAPI 3.0.3) · **versão 1.0.0** · histórico em [docs/API_CHANGELOG.md](docs/API_CHANGELOG.md).
- **Endereço base:** `http://localhost:8080/v1` (web e iOS) · `http://10.0.2.2:8080/v1` (emulador Android).
- **Autenticação:** `Authorization: Bearer <token>` em todas as rotas, menos as marcadas "não";
  o token vale 24 h.
- **Erro:** `{ "error": { "code", "message", "details"? } }` — códigos em [docs/API.md](docs/API.md#erros).
  O que o app mostra para cada código (loading, sem internet, fora do ar, copo vazio…):
  [docs/INTER_TELAS.md](docs/INTER_TELAS.md).
- **Moeda:** real (**R$**), número com 2 casas. **Datas:** UTC com `Z`. **Dados de demonstração:**
  Palmas-TO, loja na Praça dos Girassóis.
- Rotas **Simulado** existem só para a demonstração: [docs/SIMULACOES.md](docs/SIMULACOES.md).

| Método | Rota | Login | Usada por | Detalhe |
|---|---|---|---|---|
| GET | `/health` | não | Aviso de fora do ar (002/004) | [ver](docs/API.md#get-health) |
| POST | `/auth/login` | não | Login | [ver](docs/API.md#post-authlogin) |
| POST | `/auth/logout` | sim | Home (sair) | [ver](docs/API.md#post-authlogout) |
| GET | `/me` | sim | Launch, Home | [ver](docs/API.md#get-me) |
| GET | `/categories` | sim | Home (abas) | [ver](docs/API.md#get-categories) |
| GET | `/products?categoryId=&q=` | sim | Home (grade e busca) | [ver](docs/API.md#get-products) |
| GET | `/products/{id}` | sim | Detalhes | [ver](docs/API.md#get-productsid) |
| GET | `/promotions` | sim | Home (banner) | [ver](docs/API.md#get-promotions) |
| POST | `/orders/quote` | sim | Pedido (resumo) | [ver](docs/API.md#post-ordersquote) |
| POST | `/orders` | sim | Pedido ("Fazer pedido"; exige `Idempotency-Key`) | [ver](docs/API.md#post-orders) |
| GET | `/orders/{id}` | sim | Acompanhamento (só leitura) | [ver](docs/API.md#get-ordersid) |
| POST | `/demo/orders/{id}/advance` | sim | Acompanhamento ("Atualizar status") — **Simulado** | [ver](docs/API.md#post-demoordersidadvance) |
| POST | `/demo/reset` | chave | **Não utilizada pelo app** — só demonstração, **Simulado** | [ver](docs/API.md#post-demoreset) |

## 6. Estrutura de pastas

```
.
├── lib/
│   ├── main.dart
│   ├── app/                    # Composition root, navegação global, CoffeeApp
│   │   └── inter_screens/      # Loading e erros previstos: textos, catálogo, prioridade (spec 004)
│   └── scenes/                 # launch, onboarding, login, home, product_detail, order, order_tracking
├── packages/
│   ├── design_system/
│   │   ├── lib/src/foundations/  # Cores, tipografia, espaçamento, tema
│   │   ├── lib/src/primitives/   # ProductImage, RatingLabel, SectionTitle
│   │   ├── lib/src/components/   # 20 componentes (Component/ViewModel/Factory), com StateView, PaymentResult e CoffeePass
│   │   ├── lib/src/animations/   # Animações de estado por id, com linha do tempo e registro (spec 003)
│   │   └── example/              # Sample App do Design System
│   ├── api_contract/           # Contrato único (openapi.yaml), validador e bateria única de testes (Dart puro)
│   └── core/
│       ├── lib/src/api/          # ApiClient, HttpApiClient (app), MockApiClient (só testes), MockDatabase
│       ├── lib/src/models/       # User, Product, Order...
│       ├── lib/src/repositories/
│       ├── lib/src/session/      # SessionStore ("chave salva")
│       └── test/contract/        # A bateria do contrato contra o simulador e, por HTTP, contra o servidor
├── server/                     # Servidor de demonstração (Dart + shelf + Postgres), separado do app
│   ├── bin/                    # server.dart (sobe), migrate.dart, reset.dart
│   ├── lib/src/                # config, db, http (middlewares), auth, catalog, orders, health, demo, seed
│   ├── migrations/             # 001_base.sql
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
atendendo o contrato 1.0.0 (seção 5). Os dados de demonstração ficam em Palmas-TO, com preços em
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

Ao subir, o terminal mostra `Coffee Shop API 1.0.0 em http://0.0.0.0:8080/v1`. Sem banco, o
servidor sai com código 1 e a mensagem "Banco de dados indisponível em HOST:PORTA".

| Ação | Comando |
|---|---|
| Só migrar | `dart run bin/migrate.dart` |
| Restaurar o banco ao seed (apaga pedidos e sessões) | `dart run bin/reset.dart` |
| Restaurar pela API (só com `DEMO_MODE=true`) | `POST /v1/demo/reset` com o cabeçalho `X-Demo-Key: <DEMO_RESET_KEY>` |
| Ver o loading (004) com atraso artificial | `SERVER_DEBUG_DELAY_MS=1500` no `.env` (só com `DEMO_MODE=true`) |

**Conta de demonstração:** `ana@coffee.dev` / `123456` (5 senhas erradas bloqueiam o e-mail por
15 minutos). As variáveis estão em [server/.env.example](server/.env.example); o `.env` fica fora do
git.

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

## Créditos

Padrão visual: prévia 04 deste projeto (`/visual-nao-implementado-04`). Ponto de partida: *Coffee
Shop Mobile App Design* (Figma Community), reimplementado em Flutter para fins de estudo.
