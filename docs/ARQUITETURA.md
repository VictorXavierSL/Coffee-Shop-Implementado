# Arquitetura — MVVM com cenas

## Visão geral

```
┌────────────────────────────── App (lib/) ──────────────────────────────┐
│  main.dart → CoffeeApp → LaunchFactory.make()                          │
│                                                                        │
│  scenes/<cena>/                                                        │
│    <cena>_factory.dart      monta tudo e injeta dependências           │
│    <cena>_view.dart         só desenha a partir da ViewModel           │
│    <cena>_view_model.dart   estado + ações (ChangeNotifier)            │
│    <cena>_coordinator.dart  navegação e mensagens                      │
│    <cena>_server.dart       protocolo + implementação de dados         │
│                                                                        │
│  app/app_dependencies.dart  Composition Root (Singleton)               │
│  app/app_navigator.dart     navigatorKey + showAppMessage              │
└──────────────┬──────────────────────────────────────┬──────────────────┘
               │ usa                                  │ usa
┌──────────────▼───────────────┐      ┌───────────────▼──────────────────┐
│ packages/design_system       │      │ packages/core                    │
│ tokens · tema · componentes  │      │ modelos · ApiClient (protocolo)  │
│ (Component/ViewModel/Factory)│      │ HttpApiClient · repositórios     │
│                              │      │ SessionStore · CartStore         │
└──────────────────────────────┘      └───────────────┬──────────────────┘
                                                      │ HTTP /v1 (contrato 1.0.0)
                                      ┌───────────────▼──────────────────┐
                                      │ server/ (programa separado)      │
                                      │ shelf · middlewares · rotas      │
                                      │ Postgres (migrations, seed)      │
                                      └──────────────────────────────────┘
```

O app fala com o servidor pelo `HttpApiClient`. O simulador em memória (`MockApiClient`) fica
para os testes e para rodar sem servidor (`--dart-define=USE_MOCK_API=true`): os dois são
**Strategies** do mesmo protocolo `ApiClient`, escolhidas só em `app/app_dependencies.dart`
(endereço em `app/api_config.dart`).

## Fluxo de uma cena

Exatamente o esquema visto em aula:

```dart
// factory.make() → View (tela pronta para uso, visual e lógica)
static Widget make() {
  final server = DefaultLoginServer(authRepository: deps.authRepository);
  final coordinator = DefaultLoginCoordinator();
  final viewModel = LoginViewModel(server: server, coordinator: coordinator);
  return LoginView(viewModel: viewModel);
}
```

```mermaid
sequenceDiagram
  participant V as LoginView
  participant VM as LoginViewModel
  participant S as LoginServer
  participant R as AuthRepository
  participant API as ApiClient (mock)
  participant C as LoginCoordinator
  V->>VM: submit()
  VM->>VM: valida e-mail e senha
  VM->>S: login(email, senha)
  S->>R: login(...)
  R->>API: POST /auth/login
  API-->>R: 200 {token, user}
  R->>R: salva sessão (SessionStore)
  R-->>VM: User
  VM->>C: goToHome()
  C->>C: AppNavigator.resetTo(HomeFactory.make())
```

## Mapa de navegação

```mermaid
flowchart LR
  Launch{{Launch<br/>tela invisível}} -->|sem sessão| Onboarding
  Launch -->|sessão válida| Home
  Onboarding -->|Começar| Login
  Login -->|sucesso| Home
  Home -->|card| Detail[Product Detail]
  Home -->|aba Sacola| Order
  Detail -->|Comprar agora| Order
  Order -->|Fazer pedido| Tracking[Order Tracking]
  Tracking -->|Voltar ao início| Home
  Home -->|Sair| Login
```

| Cena | Server (rotas) | Coordinator |
|---|---|---|
| Launch | `GET /me` | → Onboarding / Home |
| Onboarding | — (sem dados) | → Login |
| Login | `POST /auth/login` | → Home, mensagem de erro |
| Home | `GET /me`, `/categories`, `/promotions`, `/products`, `POST /auth/logout` | → Detail, Order, Login |
| Product Detail | `GET /products/{id}` | ← voltar, → Order |
| Order | `POST /orders/quote`, `POST /orders` | ← voltar, → Tracking |
| Order Tracking | `GET /orders/{id}`, `POST /demo/orders/{id}/advance` (Simulado) | → Home |

## Contrato da API — `packages/api_contract`

Pacote **Dart puro** (sem Flutter) com o contrato único e o validador:

| Arquivo | Papel |
|---|---|
| `openapi.yaml` | Contrato OpenAPI 3.0.3, versão 1.0.0: rotas, formatos, erros. **Fonte única** |
| `lib/src/contract.dart` | `ContractDocument`: carrega o YAML, resolve `$ref` e acha a rota por método e caminho |
| `lib/src/response_validator.dart` | `ResponseValidator`: confere status, campos obrigatórios, tipos, enum, `null`, R$ com 2 casas e datas UTC; aponta `ROTA · campo · esperado X, veio Y` |

Ele fica num pacote próprio porque é usado por dois lados que não podem depender um do outro:
o `packages/core` (Flutter) e o servidor `server/` (Dart puro, princípio I). Entra só como
`dev_dependency`: o app em produção não carrega o YAML.

A **mesma bateria** (`packages/api_contract/lib/src/contract_suite.dart`, Dart puro) roda contra:

- o simulador em memória (`packages/core/test/contract/mock_contract_test.dart`, sempre);
- o handler do servidor com o banco `coffee_test` (`server/test/contract/server_contract_test.dart`,
  pulado sem Postgres);
- o servidor de pé, por HTTP (`packages/core/test/contract/server_contract_test.dart`, só com
  `CONTRACT_BASE_URL`).

### Contrato primeiro, em fatias

O contrato cresce a cada onda (`specs/ONDAS.md`, regra 2). Em cada onda, as rotas, os erros e
os dados de demonstração das specs da onda entram **primeiro no `openapi.yaml`**, depois no
servidor, depois no app. Toda mudança entra em `docs/API_CHANGELOG.md` com a regra de versão
(MINOR acrescenta, MAJOR muda ou remove, PATCH só texto).

## Servidor de demonstração — `server/`

Programa Dart separado do app (princípio V), que só depende de `api_contract` nos testes.

| Camada | Onde | Papel |
|---|---|---|
| Entrada | `bin/server.dart`, `migrate.dart`, `reset.dart` | lê a configuração, conecta (5 tentativas), migra, aplica o seed e sobe |
| Configuração | `lib/src/config.dart` | variáveis de ambiente e `server/.env`; valor inválido cita a variável sem mostrar segredos |
| Banco | `lib/src/db/database.dart` | pool do `postgres` 3, só `Sql.named` com parâmetros, `statement_timeout` de 5 s, banco fora → `503` |
| HTTP | `lib/src/http/` | middlewares (abaixo) e o envelope de erro |
| Rotas | `auth/`, `catalog/`, `orders/`, `health/`, `demo/` | uma classe por grupo; validação central em `validation/validator.dart` antes do banco |
| Seed | `seed/seed_base.dart` | dados de demonstração e o reset numa transação |

Ordem dos middlewares (`buildHandler` em `lib/server.dart`): log seguro (sem corpo, senha ou
token) → erro (`500` sem detalhes; `503` com banco fora) → CORS (`localhost`/`127.0.0.1` e rede local) →
`X-Contract-Version` → atraso de demonstração → corpo até 64 KB (`413`) → só JSON (`415`) →
sessão (`401`, tentativa negada vai para o log) → rotas (`404`/`405`).

Regras de segurança: senha com bcrypt; token aleatório de 32 bytes guardado só como SHA-256, com
validade; limite de 5 tentativas por e-mail digitado (exista a conta ou não, com bcrypt contra um
hash falso para o tempo ser igual); pedido idempotente (chave e pedido na mesma transação, com
trava); avanço de status com `SELECT … FOR UPDATE`; busca com `ILIKE … ESCAPE` (curingas viram
texto).

## Inter telas: loading e erros no app (spec 004)

As ViewModels que falam com o servidor usam o mixin `InterScreenController`
(`lib/app/inter_screens/`): `runBlocking` mostra o loading do café fumegante com a frase do fluxo
(só depois de 300 ms, por no mínimo 600 ms) e `runCompact` mostra a versão compacta numa área. Os
erros passam pelo `ErrorCatalog`: sem internet, fora do ar, não encontrado e erro inesperado viram
tela inteira (o `InterScreenHost` as mostra por cima da cena, com as telas da 003), uma por vez e
pela prioridade; erros de campo e avisos voltam para a cena. "Tentar novamente" repete a última
ação, e a troca de conteúdo acontece quando o café cobre a tela. O envio do pedido só repete por
toque e com a mesma chave de idempotência. A abertura do app (Launch) não apaga a sessão quando o
servidor está fora do ar. Detalhes: [INTER_TELAS.md](INTER_TELAS.md).

## Sessão ("chave salva") e a tela invisível

`InMemorySessionStore` guarda a sessão num dicionário sob a chave
`coffee.session`. A **Launch** é a "tela invisível": ao abrir o app ela
verifica se a chave existe e se o token ainda vale (`GET /me`).

- Existe e vale → vai direto para a Home.
- Não existe ou expirou → Onboarding → Login.
- Logout → a chave é apagada, o carrinho é limpo e o login é reconstruído
  com `resetTo` (a pilha de telas é descartada).

## Padrões de projeto usados

| Padrão | Onde |
|---|---|
| **MVVM** | Cada cena: View ↔ ViewModel (`ChangeNotifier`) ↔ Server |
| **Factory** | `*Factory.make()` das cenas e `*Factory` dos componentes do DS |
| **Coordinator** | `*Coordinator`: navegação fora da View e da ViewModel |
| **Delegate** | Callbacks das ViewModels de componente (`onPressed`, `onChanged`, `onSelected`) |
| **Strategy / Protocolo** | `ApiClient` (mock ↔ HTTP real), `SessionStore`, `*Server` |
| **Decorator** | `AuthorizedApiClient` adiciona o token a toda requisição |
| **Repository** | `AuthRepository`, `CatalogRepository`, `OrderRepository` |
| **Observer** | `CartStore`, `FavoritesStore`, `ThemeController` e as ViewModels |
| **Singleton / Composition Root** | `AppDependencies.instance` |
| **Composite** | `CategoryTabs` (chips) e `CartItemTile` (contém `QuantityStepper`) |

## Regras seguidas

1. A View não tem regra de negócio — no máximo layout e repasse de eventos.
2. A ViewModel não conhece `BuildContext` nem `Navigator` — fala com o Coordinator.
3. O Coordinator não guarda estado — só navega e mostra mensagens.
4. O Server é uma **interface**; testes usam fakes (`test/scenes/`).
5. Componentes do DS não conhecem modelos de domínio (`Product`, `Order`):
   recebem texto já formatado pela ViewModel da cena.

## Testes

```bash
flutter test                           # cenas: Launch, Login, Home, Order, servidor fora do ar
cd packages/core && flutter test       # repositórios, HttpApiClient e a bateria contra o simulador
cd packages/api_contract && dart test  # o próprio validador do contrato
cd server && dart test                 # servidor: unidade, integração e a bateria contra o handler
```
