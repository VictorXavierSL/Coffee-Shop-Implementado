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
  Launch{{Launch<br/>tela invisível}} -->|sem conta lembrada| Onboarding
  Launch -->|conta lembrada| Welcome[Boas-vindas]
  Onboarding -->|Começar| Login
  Login -->|Criar conta| Register[Cadastro]
  Login -->|Esqueci minha senha| Recovery[Recuperar senha]
  Welcome -->|sessão vencida| Password[Senha]
  Welcome -->|Trocar de conta| Login
  Login & Register & Welcome & Password --> Router{{PostLoginRouter}}
  Router -->|termos pendentes| Terms[Aceite dos termos]
  Router -->|sem endereço| Address[Endereço]
  Router --> Home
  Terms --> Router
  Address --> Router
  Home -->|card| Detail[Product Detail]
  Home -->|barra de busca| Search[Busca]
  Home -.->|aba, filtro, Ver todos: mesma tela, barra fixa| Catalog[Catálogo]
  Home -.->|aba: mesma tela, barra fixa| Favorites[Favoritos]
  Home -.->|popup Ver café| Detail
  Search & Catalog & Favorites -->|item| Detail
  Search -->|Ver catálogo: volta e abre a aba| Catalog
  Home -->|aba Sacola| Order
  Home & Detail & Search & Catalog & Favorites -.->|ícone da sacola no topo| Panel[Painel lateral]
  Panel -->|Ver carrinho completo| Order
  Detail -->|Comprar agora| Order
  Order -->|Fazer pedido| Result[Resultado do pagamento]
  Order -->|Fazer pedido com Pix / Ver Pix| Pix[Tela do Pix]
  Panel -->|Ver Pix| Pix
  Pix -->|pago, negado ou expirado| Result
  Result -->|Acompanhar pedido| Tracking[Order Tracking]
  Result -->|Voltar ao cardápio| Home
  Result -->|Tentar outra forma / Voltar ao carrinho| Order
  Tracking -->|Voltar ao início| Home
  Home -->|Sair| Login
```

| Cena | Server (rotas) | Coordinator |
|---|---|---|
| Launch | `POST /auth/remembered` | → Boas-vindas / Onboarding |
| Onboarding | — (sem dados) | → Login |
| Login | `POST /auth/login`, `POST /auth/external` | → `PostLoginRouter`, Cadastro, Recuperar senha, mensagem de erro |
| Boas-vindas | `POST /auth/resume`, `POST /auth/external` | → `PostLoginRouter`, Senha, Login |
| Senha | `POST /auth/login` | → `PostLoginRouter`, Recuperar senha |
| Cadastro | `GET /legal`, `POST /auth/register`, `PUT /me/avatar` | → `PostLoginRouter`, documento legal |
| Recuperar senha | `POST /auth/password/forgot`, `/reset`, `GET /demo/inbox` | → Senha ou Login |
| Aceite dos termos | `GET /legal`, `POST /me/legal-acceptance`, `POST /auth/logout` | → `PostLoginRouter`, documento legal, Login |
| Documento legal | `GET /legal/{type}` | ← voltar |
| Endereço | `GET /cep/{cep}`, `PUT /me/address`, `POST /auth/logout` | → `PostLoginRouter`, Login |
| Home | `GET /me`, `/categories`, `/promotions`, `/products`, `/me/favorites`, `/me/recommendation`, `POST /auth/logout` | → Detail, Busca, Catálogo, Favoritos, Order, Login, popup da indicação |
| Product Detail | `GET /products/{id}`, `/products/{id}/reviews`, `PUT`/`DELETE /me/favorites/{id}`, `POST /me/cart/items` com `customization`, `PUT /me/cart/items/{lineId}` (modo edição, 023) | ← voltar, → Order |
| Busca (031) | `GET /catalog/products?q=`, `/catalog/popular`; histórico no aparelho | ← voltar, → Detail, Catálogo |
| Catálogo (031) | `GET /categories`, `/catalog/products?categoryId=` | ← voltar, → Detail |
| Favoritos (006) | `GET /me/favorites`, `DELETE /me/favorites/{id}` | ← voltar ("Ver cardápio"), → Detail |
| Painel lateral (007) | `GET /me/cart`, `PATCH`/`DELETE /me/cart/items/{lineId}` (pelo `CartStore`) | → Order, Endereço, fechar |
| Order | `GET /me/cart`, `PATCH`/`DELETE /me/cart/items/{lineId}`, `GET /me/cards`, `POST /orders` (1.3.0) | ← voltar, → Resultado do pagamento, Endereço |
| Resultado do pagamento (007) | — (o pedido veio na resposta do `POST /orders`) | → Tracking, Home, Order |
| Tela do Pix (015) | `GET /orders/{id}/pix`, `POST .../renew`, `POST .../cancel`, `POST /demo/orders/{id}/pix/settle` (Simulado), `GET /orders/{id}` | → Resultado do pagamento, ← Order (com o destino) |
| Cadastro de cartão (011-A) | `POST /me/cards` | ← Order (com o cartão novo escolhido) |
| Promoções (022-A) | `GET /promotions`, `PUT /me/coupons/{code}` | → Cafés da promoção |
| Cafés da promoção (022-A) | `GET /promotions/{id}/products`, `POST /me/cart/items` | → Detalhes |
| Order Tracking | `GET /orders/{id}`, `POST /demo/orders/{id}/advance` (Simulado) | → Home |

## Contrato da API — `packages/api_contract`

Pacote **Dart puro** (sem Flutter) com o contrato único e o validador:

| Arquivo | Papel |
|---|---|
| `openapi.yaml` | Contrato OpenAPI 3.0.3, versão 1.1.0 (onda 2): rotas, formatos, erros. **Fonte única** |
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
| Rotas | `auth/`, `avatars/`, `legal/`, `address/`, `catalog/`, `orders/`, `health/`, `demo/` | uma classe por grupo; validação central em `validation/validator.dart` antes do banco |
| Integrações trocáveis | `auth/email_confirmer.dart`, `auth/external_identity.dart`, `auth/mailer.dart`, `address/cep_provider.dart` | interface + versão simulada; a real entra pela configuração (`EXTERNAL_AUTH`, `MAILER`, `CEP_PROVIDER`), ver [SIMULACOES.md](SIMULACOES.md) |
| Seed | `seed/seed_base.dart` | dados de demonstração e o reset numa transação |

Ordem dos middlewares (`buildHandler` em `lib/server.dart`): log seguro (sem corpo, senha ou
token) → erro (`500` sem detalhes; `503` com banco fora) → CORS (`localhost`/`127.0.0.1` e rede local) →
`X-Contract-Version` → atraso de demonstração → corpo até 64 KB (`413`) → só JSON (`415`) →
sessão (`401`, tentativa negada vai para o log) → barreira dos termos (`403
terms_acceptance_required`; `GET /me`, documentos, aceite e logout ficam livres) → rotas
(`404`/`405`). A foto de perfil (`PUT /me/avatar`) fica fora do limite de 64 KB e do "só JSON":
ela tem o próprio limite de 5 MB e confere os bytes mágicos (PNG ou JPEG).

Regras de segurança: senha com bcrypt; token aleatório de 32 bytes guardado só como SHA-256, com
validade (`SESSION_TTL_SECONDS`); 5 falhas por conta em 15 min, somando e-mail e usuário (exista
a conta ou não, com bcrypt contra um hash falso para o tempo ser igual); limite por IP da conexão
(login 20 em 15 min, recuperação 10 em 15 min, cadastro 10 por hora; `X-Forwarded-For` é
ignorado); lembrete do aparelho que gira a cada uso e, se um lembrete antigo for reutilizado,
esquece o aparelho; código de recuperação com hash, 15 min, 5 tentativas e 60 s entre pedidos;
pedido idempotente (chave e pedido na mesma transação, com trava); avanço de status com
`SELECT … FOR UPDATE`, com a resposta montada dentro da transação; busca com `ILIKE … ESCAPE`
(curingas viram texto). O log nunca tem senha, código, senha nova nem lembrete.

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

## Sessão, conta lembrada e a tela invisível (005)

Duas coisas diferentes ficam guardadas:

- **Sessão** (`InMemorySessionStore`, chave `coffee.session`): o token que vai nas requisições.
  Fica só em memória; fechar o app a perde.
- **Lembrete do aparelho** (`RememberVault`, `packages/core/lib/src/session/remember_vault.dart`):
  quem entrou neste aparelho. Na web é o cookie `cs_remember` (`HttpOnly`, o app nem lê; o
  `CookieVault` não guarda nada e o cliente HTTP manda `withCredentials`). No Android e no iOS é
  o `SecureStorageVault` (`lib/app/secure_storage_vault.dart`, `flutter_secure_storage`), e o
  servidor devolve o lembrete no corpo (`"remember": "body"`). Nos testes, `MemoryRememberVault`.

A **Launch** é a "tela invisível": pergunta ao servidor pela conta lembrada
(`POST /auth/remembered`).

- Há conta lembrada → Boas-vindas com a foto e o nome. Se a sessão ainda vale, "Entrar" basta
  (`POST /auth/resume`, que gira o lembrete); se venceu, a tela de senha (ou a folha do Google
  ou da Apple, para contas desses provedores).
- Não há → Onboarding → Login.
- Servidor fora do ar ou sem internet → as inter telas da 004, sem esquecer nada.
- Sair (Home, aceite dos termos ou endereço) → `POST /auth/logout`, que encerra a sessão e
  esquece o aparelho; o carrinho é limpo e o login é reconstruído com `resetTo`.

### Depois de entrar: `PostLoginRouter`

Toda entrada (login, cadastro, boas-vindas, senha, Google/Apple) termina em
`PostLoginRouter.continueWith(user)` (`lib/app/post_login_router.dart`), que monta a fila de
etapas pelo usuário devolvido pelo servidor:

1. `terms`: `termsAccepted == false` (conta nova do Google/Apple ou versão nova publicada, 021-A).
2. `address`: `hasAddress == false` (conta sem endereço, 014-A).
3. `home`.

Cada etapa, ao terminar, chama `continueWith` de novo com o usuário atualizado. A pilha é limpa a
cada passo, então não se volta ao login. Etapas novas (de ondas futuras) entram no `enum
LoginStep` e em `stepsFor`.

### Sessão vencida ou termos novos no meio do uso

`lib/app/session_expired.dart` instala dois ganchos no `InterScreenEnvironment` (004):

- `reauthenticate`: um `401 session_expired` no meio do uso abre a tela de senha **por cima**
  (ou a folha do provedor). Ao entrar, ela fecha, e a ação que falhou é repetida uma vez. Vários
  `401` ao mesmo tempo esperam a mesma reautenticação. Sem conta lembrada → login completo.
- `acceptTerms`: um `403 terms_acceptance_required` abre o aceite por cima, com "Agora não"
  (que sai da conta); ao aceitar, a ação é repetida.

## Onda 3: favoritos, indicação e busca

- **Abas com a barra fixa** (decisão do dono, 2026-12-03): Início, Catálogo e Favoritos são abas
  da mesma tela (`HomeView`). A `HomeViewModel` guarda a aba atual; a barra inferior fica parada e
  só o conteúdo troca, com esmaecer cruzado de 220 ms (013, "Trocar de aba"; direto com "reduzir
  movimento"). Cada aba é criada na primeira visita e mantida; Favoritos relê a lista a cada
  visita, e o filtro e o "Ver todos" reabrem o Catálogo na categoria escolhida. Dentro das abas,
  Catálogo e Favoritos não têm seta de voltar ("Ver cardápio" volta ao Início). Sacola e
  Notificações continuam abrindo como antes.

- **Favoritos** (`FavoritesStore`, Observer): carrega os ids do servidor quando a Home fica pronta;
  cada toque no coração muda na hora (atualização otimista) e volta se o servidor recusar, com o
  aviso "Não foi possível salvar o favorito.". O logout limpa o store.
- **Indicação do dia** (`RecommendationLottery` no `AppDependencies`): depois de a Home carregar
  sem erro, a `HomeViewModel` pede `GET /me/recommendation` em segundo plano, sorteia com o `Random`
  do sorteio e pede ao `HomeCoordinator` o popup. Uma vez por abertura do app; falha ou `204` não
  mostram nada.
- **Busca**: a barra da Home mede a sua posição e o `HomeCoordinator` abre a busca com a
  `SearchBarRiseRoute` (linha do tempo `search_bar_rise` do DS; o foco no campo vem no marco
  `keyboard`). A `SearchViewModel` espera 300 ms, busca com 2 ou mais caracteres e a resposta mais
  nova vence (`runCompact`). O histórico (`SearchHistoryStore`) fica no aparelho:
  `SecureSearchHistory` no celular, `MemorySearchHistory` na web e nos testes.

## Onda 4: carrinho na conta e pagamento (007)

- **Carrinho no servidor** (D-A): o `CartStore` deixou de guardar itens; com o `CartRepository`
  ele só **espelha a última resposta** do servidor (`Cart`). Os "+" de Home, Catálogo, Busca e o
  "Comprar" dos Detalhes chamam `CartStore.add`, que grava no servidor e devolve a mensagem do erro
  (ou `null`). Sem repositório (testes antigos), o store funciona em memória.
- **Sacola** (D-C): a aba Sacola continua abrindo o pedido completo; o ícone de sacola com o número
  no topo da Home, dos Detalhes, da Busca e do Catálogo e Favoritos fora da aba abre o **painel
  lateral** (`AppNavigator.showCartPanel`, desliza da direita; sem animação com "reduzir
  movimento").
- **Pedido**: Pix, crédito ou débito; com cartão, o cartão salvo + CVV (que vive só na ViewModel e
  é apagado depois do envio). "Fazer pedido" manda o `expectedTotal`; `409 total_changed` mostra o
  aviso e o carrinho novo. O envio com cartão espera até 20 s e repete uma vez com a mesma chave.
- **Checkout em 3 passos no servidor** (`order_routes.dart`): transação curta cria o pedido
  `awaiting_payment` e a tentativa `pending`; o banco (`PaymentGateway`) é chamado fora da
  transação, com tempo limite; outra transação aplica o resultado (aprovado → `placed` e o
  carrinho sai; recusado ou estornado → `not_paid`, carrinho intacto, `refunds`).
- **Resultado** (`payment_result`): `PaymentResult` do DS em tela inteira; o botão escolhido volta
  como destino para a tela do pedido, que navega.
- **Promoções e cupons (022-A)**: o banner da Home abre a cena `promotions` com a promoção do
  banner em destaque; "Ver cafés" abre `promotion_products`. No pedido, "Adicionar cupom" abre a
  folha `CouponSheet` (o coordinator a refaz a cada mudança da ViewModel). O desconto vem sempre
  do servidor (`summary.coupon`): o app só mostra. O servidor reserva o cupom na criação do pedido
  e só o consome na aprovação (`CouponService`).
- **Cadastro de cartão (011-A)**: "Adicionar cartão" no pagamento abre a cena `card_form`
  (`Future<SavedCard?>`). Número, nome, validade e código vivem só na ViewModel; o `CardPreview`
  desenha o cartão a cada tecla, o `CardFormat` do `core` aponta o campo errado antes de enviar
  (as mesmas regras do `CardBrand` do servidor, que decide). Sair com algo digitado pergunta
  "Descartar o cadastro do cartão?".
- **Personalização (023)**: os detalhes do café têm Açúcar, Leite (só nos cafés com leite),
  Adicionais (`ExtraStepperRow`) e Observação. A ViewModel guarda as escolhas e mostra uma
  **prévia** do preço com os preços que vieram em `Product.customization`; o preço que vale é o
  da linha devolvida pelo servidor, que valida, monta a forma canônica, o resumo e soma só linhas
  iguais. "Editar" no painel e no pedido abre os detalhes em **modo edição**
  (`ProductDetailFactory.edit(line)`): o botão vira "Salvar alterações" (`PUT`) e a tela volta ao
  carrinho. Adicional ou leite que acabou sai da linha na leitura do carrinho, com o aviso
  `customization_removed` mostrado como mensagem curta.
- **Pix (015)**: o `POST /orders` com Pix cria o pedido `awaiting_payment` e a cobrança
  (`pix_charges`) e responde na hora. O **`PixSettler`** (`server/lib/src/payments/pix_settler.dart`,
  `Timer` de 1 s ligado no `bin/server.dart`) aplica a resposta do banco simulado e a expiração,
  uma cobrança por transação com `FOR UPDATE SKIP LOCKED`; as rotas `POST` travam a mesma linha,
  então quem chegar primeiro decide. A cena `pix_payment` consulta a cada 2 s e ao voltar ao app
  (`AppLifecycleListener`), recomeça a contagem pelo `secondsLeft` do servidor e, quando o Pix sai
  de "aguardando", abre o resultado e devolve o destino à tela do pedido. Relógio, consulta e área
  de transferência ficam atrás de interfaces (testes sem esperar).

## Onda 5: mapa da entrega (008)

- **Acompanhamento** (`lib/scenes/order_tracking/`): o servidor da cena ganhou `map(id)`
  (`MapRepository.orderMap`, `GET /orders/{id}/map`). A ViewModel consulta pedido e mapa a cada
  5 s com a tela aberta (`startPolling`, cancelado no `dispose`), sem loading. A View usa o
  `flutter_map` (exceção ao princípio X, 008 A-1) com as imagens do `tileUrl`, o trajeto, a loja,
  o destino, o entregador e a atribuição do OpenStreetMap. Sem `tileUrl`, com `source: fallback`
  ou sem nenhuma imagem em 5 s, troca pelo `SimpleMap` do Design System. Erro no mapa nunca vira
  inter tela; o painel lateral do carrinho não abre aqui (FR-014).
- **Servidor** (`server/lib/src/map/`): `MapProvider` (`OsmMapProvider` real e
  `SimulatedMapProvider`), `MapService` (cache, plano B, progresso e rótulos), `RouteMath` e
  `PalmasArea`. A taxa de entrega (`DeliveryFeeRule`) usa só distâncias guardadas ou
  aproximadas, nunca a rede.

## Onda 5: detalhamento do pedido (016)

- **Detalhamento** (`lib/scenes/order_detail/`, cinco papéis): destino do "Acompanhar
  pedido" do resultado do pagamento e do Pix aprovado. Consulta o pedido a cada 5 s (para ao
  sair, ao encerrar e em segundo plano), mostra as barras (`OrderStages` do `core`, pura e
  testada), os itens do momento da compra (`OrderItemTile`), o resumo com o cupom, o cartão
  mascarado, "Recebi meu café" em `at_door`, a animação da porta (uma vez, `door-seen`) e o
  "Acompanhar pedido" que abre o mapa da 008. "Chat (em breve)" fica desativado até a 029.
- **Servidor** (`server/lib/src/orders/`): `order_status.dart` (cadeias de entrega e
  retirada), `DeliveryClosing.next` (regras puras do encerramento com duas confirmações),
  `RefundPolicy.compute` (reembolso sobre o valor pago), `DeliveryRoutes` (confirmações,
  demonstrações e prazos na leitura) e o `DeliverySweeper` (varredura periódica).
- **Simulador**: `MockDelivery` com as mesmas regras.
- **Cancelar (017)**: o detalhamento ganhou "Cancelar pedido" (prévia do servidor na janela
  `AppNavigator.confirm`), a tela inteira `OrderCancelled` do Design System e o reembolso em dois
  passos (chave de idempotência guardada na ViewModel para repetir). No servidor, `CancelRoutes`
  e o `CancellationSettler`; o pedido (007) ganhou o aviso e o link das políticas (`LegalType.cancellation`).
- **Comprovante e nota (018)**: o servidor gera os arquivos (`server/lib/src/fiscal/`:
  `FiscalIssuer` + `SimulatedFiscalIssuer`, `InvoiceService`, `InvoiceRetrier`, `nfce_xml.dart`,
  `pdf_documents.dart` sobre o `simple_pdf.dart`, `DocumentRoutes`). No `core`, o
  `DocumentRepository` devolve `DownloadedFile` (bytes, tipo e o nome do servidor). No app, o
  `FileSaver` (`lib/app/file_saver.dart`: `ShareFileSaver` no celular, `WebFileSaver` por
  `dart:js_interop` na web) é injetado no ViewModel do detalhamento, que mostra "Baixar
  comprovante" e "Nota fiscal" (PDF e XML) com loading no botão e "Tentar de novo".
- **Avaliações (019)**: cena `lib/scenes/order_rating/` (cinco papéis), aberta pelo "Avaliar
  pedido" e pelo cartão "Avalie seu pedido" do detalhamento: "Como foi o pedido?" e os cafés, um
  por vez, com o `RatingForm` do Design System; rascunho na ViewModel (uma falha não o perde). Nos
  detalhes do café, "Avaliar este café" (formulário na própria tela, por um `ProductReviewServer`
  à parte), "Só quem comprou pode avaliar." e o selo "Comprou este café". No `core`,
  `ReviewRepository` e `ReviewText` (contador e limpeza iguais aos do servidor); no servidor,
  `ReviewRoutes` e `TextRules.reviewComment` (`characters`), com consultas parametrizadas.
- **Notificações (020)**: no servidor, `NotificationService.emit` dentro da transação de cada
  evento (só o que o cliente vê) e `NotificationRoutes`. No app, `lib/app/notifications/`:
  `NotificationPoller` (no `AppDependencies`; a Home o segura enquanto montada, "Sair" e sessão
  expirada param), `NotificationBannerHost` (no `builder` do `MaterialApp`, por cima de toda tela),
  `ScreenTracker` (observador do `Navigator`: o assunto da tela do topo, declarado pela
  `ScreenSubjectScope` nas factories), a regra pura `bannerDecision` e `NotificationDestinations`
  (abre o assunto). Cena `lib/scenes/notifications/` (cinco papéis), aberta pela aba
  "Notificações" da barra inferior (020 A-1).

## Onda 6: perfil (010)

- **Perfil** (`lib/scenes/profile/`, cinco papéis): aberto pela foto no topo da Home. Busca
  `GET /me` (loading da 004) e o histórico (`GET /me/orders`, loading compacto, rolagem infinita;
  falha só no histórico). Devolve à Home um `ProfileExit` (sair, Favoritos, cardápio), e a Home faz
  o resto (logout com a limpeza do carrinho e dos favoritos). Os atalhos das partes 011-B, 022-B e
  021-B entram pela Factory (`accountShortcuts`, `privacyShortcuts`).
- **Editar perfil** (`lib/scenes/profile_edit/`): rascunho de nome e usuário com `PopScope`
  ("Descartar alterações?"); foto e endereço salvam na hora; e-mail e senha com o próprio botão.
- **Servidor**: `server/lib/src/auth/profile_routes.dart` (consultas parametrizadas; troca de
  senha revoga as outras sessões e lembretes na mesma transação; senha atual errada conta no
  limitador por conta) e `server/lib/src/orders/order_history.dart` (cursor `created_at|id`).
- **Meus cartões (011-B)**: `lib/scenes/my_cards/`, aberta pelo atalho do perfil; adicionar reusa a
  `card_form` da 011-A.
- **Meus dados e excluir conta (021-B)**: `lib/scenes/data_export/` (salva pelo `FileSaver` da 018) e
  `lib/scenes/account_deletion/` (prévia do servidor, senha ou "EXCLUIR", segunda confirmação, limpeza
  local e volta ao login). Servidor: `server/lib/src/privacy/privacy_routes.dart` (transação tudo ou
  nada; as sessões saem em cascata); simulador: `packages/core/lib/src/api/mock_privacy.dart`.

## Onda 7: Painel de ADM (024)

- **Entrada**: o `PostLoginRouter` manda a conta com `role == adm` para `admin_home`, sem o passo
  do endereço. O servidor recusa a conta ADM por Google/Apple, boas-vindas e conta lembrada
  (`403 staff_password_only`); o `AuthRepository` esquece o aparelho nesse caso, a Launch abre o
  login completo (`GoLogin`) e o login mostra "Contas ADM entram só com senha.".
- **Cenas** (cinco papéis cada): `admin_home` (índices a cada 30 s com `Timer`, sem loading; falha de
  rede mantém o último valor), `admin_orders` e `admin_order_detail` (só leitura), `admin_audit` e
  `admin_demo`. Todas usam o `AdminRepository` (`packages/core`). Um `403 forbidden` em qualquer
  delas chama `goToLoginAfterAccessDenied` (`lib/app/session_expired.dart`). Textos comuns em
  `lib/app/admin_format.dart`.
- **Aba Demonstração**: as operações `/demo/*` saíram das telas do cliente (acompanhamento e Pix) e
  vieram para cá. "Forçar: <inter tela>" usa `InterScreenController.forceInterScreen`, que mostra a
  inter tela com uma ação vazia: "Tentar novamente" dá certo e a tela volta à aba.
- **Servidor**: `server/lib/src/admin/` (`AdminGuard` com o papel lido do banco em toda chamada,
  `AdminRoutes`, `AuditLog.record` e `redact`); migração `019_admin_base` (`audit_log` só de
  acréscimo por gatilho, `access_denials`). Simulador: `packages/core/lib/src/api/mock_admin.dart`.

## Onda 7: Painel de ADM, operação (025)

- **Cenas** (cinco papéis cada), abertas pelo menu do início: `admin_menu_items` (lista com filtro por
  situação) → `admin_product_form` (tamanhos com `PriceCostRow`, foto pelo `image_picker`, arquivar
  ou excluir), `admin_categories` e `admin_extras`; `admin_promotions` → `admin_coupons` →
  `admin_coupon_form` (`CompatibilityPicker`, cupom usado travado); `admin_fees` (senha a cada
  salvamento); `admin_reviews` → `admin_review_detail` (decisões com nota). O índice "Análises
  humanas" do início também abre a fila (SC-005: decidir em 3 toques).
- **Comum** em `lib/app/admin_scene.dart`: `AdminSceneCoordinator` (fechar, aviso, senha, sim ou não,
  janela de edição com campos), `AdminErrorHandling` (`403 forbidden` e `401` voltam ao login; o
  `validation_error` vira "Confira: ..." com os campos em português), `AdminPage` (largura máxima de
  480) e `AdminInput` (valores com vírgula, datas dd/mm/aaaa, P/M/G).
- Todas usam o `AdminOperationRepository` (`packages/core`). Simulador:
  `packages/core/lib/src/api/mock_admin_operation.dart`; as taxas dele valem no carrinho, na cotação, no
  pedido e na política de cancelamento, como no servidor.

## Onda 7: Painel de ADM, monitoramento (027)

- **Cenas** (cinco papéis cada): `admin_dashboard` (períodos em chips, intervalo pelo
  `showDateRangePicker` do Coordinator, resumo, gráfico, rankings e atalhos), `admin_regions` (lista
  por bairro e "Ver no mapa": `flutter_map` com um `CircleLayer` por centro de bairro quando o servidor
  manda as imagens; senão, o mapa simplificado desenhado na própria cena) e `admin_status` (`Timer` de
  30 s, sem loading; falha de rede mantém o último valor). Abertas pelo menu do início e pelo índice
  "Vendas do dia" (dashboard no "Hoje"). Rótulos no fuso de Palmas em `lib/app/dashboard_format.dart`.
- Todas usam o `AdminMonitoringRepository` (`packages/core`). Simulador:
  `packages/core/lib/src/api/mock_admin_monitoring.dart` (guarda o custo, o bairro, a etapa do
  cancelamento e a data do reembolso fora do JSON do pedido, como colunas internas).
- **Servidor**: `DashboardRoutes` (`server/lib/src/admin/dashboard_routes.dart`, somas em centavos),
  `StatusRoutes` (verificação a cada 30 s ligada no `bin/server.dart`) e o middleware
  `metricsMiddleware` (`server/lib/src/http/metrics.dart`), logo depois do log: mede o tempo de
  resposta, conta os pedidos criados e grava o código de cada erro em `error_events`. O `MapService` e
  a consulta de CEP avisam o `Metrics` do resultado de cada chamada real (ok, lento ou plano B).

## Onda 7: Painel do entregador (028)

- **Entrada**: o `PostLoginRouter` manda a conta com `role == entregador` para `courier_home`, sem o
  passo do endereço.
- **Cenas** (cinco papéis cada): `courier_home` (Minhas entregas, Iniciar viagem, Disponíveis; `Timer`
  de 10 s que envia a fila das marcações, a posição do GPS e atualiza as listas) e `courier_delivery`
  (mapa simplificado, navegação, "Cheguei", folha das opções na porta com confirmação, "Tentar de
  novo"). O ADM designa pelo `admin_order_detail` (escolha entre os entregadores ativos da 026).
- **Ports trocáveis** em `lib/app/location/`: `LocationSource` (`geolocator`; no navegador, simulado) e
  `NavigationLauncher` (`url_launcher`). A fila das marcações sem internet é `lib/app/pending_marks.dart`
  (UUID e hora do toque; para no primeiro erro de rede). Os três ficam no `AppDependencies`.
- Todas usam o `CourierRepository` (`packages/core`). Simulador: `packages/core/lib/src/api/mock_courier.dart`.
- **Servidor**: `server/lib/src/courier/` (`CourierRoutes` com o portão `requireCourier` e o
  `PositionGuard`); o "Cliente ausente" usa a mesma regra de encerramento da 016
  (`DeliveryClosing`), agora com o motivo `absent` na revisão.

## Onda 7: chat da entrega (029)

- **Cenas** (cinco papéis cada): `order_chat` (a mesma para o cliente e o entregador, escolhida por
  `asCourier`; `Timer` de 2 s que busca só as mensagens depois da última; mensagens locais "Enviando…"
  e "Não enviada" com o mesmo `clientMessageId` no reenvio), `admin_chats` (uma busca que separa
  número, @usuário e entregador) e `admin_chat_detail` (só leitura). Abertas pelo detalhamento do pedido
  (016), pela entrega do entregador (028), pelo menu do ADM, pela revisão (025) e pelo aviso
  `chat_message` da 020 (`NotificationDestinations.asCourier` escolhe as rotas). O painel do entregador
  segura o `NotificationPoller`, como a Home.
- Todas usam o `ChatRepository` (`packages/core`). Simulador: `packages/core/lib/src/api/mock_chat.dart`.
- **Servidor**: `server/lib/src/chat/chat_routes.dart` (janela pelo status do pedido, quem vê, limite
  por minuto, aviso da 020, leitura do ADM auditada e a varredura dos 6 meses na `DeliverySweeper`).

## Onda 8: sons (012)

- **Porta no Design System** (`packages/design_system/lib/src/sound/`): `AppSounds` (`tap`, `cue`,
  `cueFinal`, `stop`; padrão `NoSounds`), `RuledSounds` (regras comuns: preferência, um toque a cada
  45 ms, arquivo ausente → `catalogo` → silêncio), `SoundZone` (InheritedWidget com o local da cena) e
  `context.withTapSound(tipo, ação)`. Os componentes tocam o seu tipo; o `StateAnimationView` pede o
  som da tela no mesmo frame em que a animação começa. O DS não depende de pacote de áudio.
- **App** (`lib/app/sound/`): na web, `WebAudioSounds` (Web Audio liberado no primeiro toque, carga gradual); fora dela, `AudioplayersSounds` (Adapter da porta com o `audioplayers`: `AudioPool`
  nos toques, um player de tela por vez, `AudioContext` que respeita o silencioso e não interrompe
  outra música, para no segundo plano) e `SoundPreference` ("Sons do app": cofre no celular,
  `localStorage` na web). O `main` liga a implementação; os testes ficam com o `NoSounds`.
- **Zonas**: cada Factory envolve a View num `SoundZone` do seu local (tabela da 012 FR-012). Cenas
  abertas por mais de um caminho (cadastro de cartão, endereço, documento legal, chat) ficam sem zona
  e herdam o último local tocado.
- **Arquivos**: gerados pelo `tool/sounds/generate.dart` (receitas da prévia 04) em
  `packages/design_system/assets/sounds/`, com o `manifest.json` lido pelo teste de sincronia.

## Onda 8: transições (013, bônus)

- **Design System**: `AppTransitions` (ids, durações ≤ 350 ms, `fadeScale`, `sheetUp`, `enabled`) e o
  `AppPageTransitionsBuilder`, aplicado pelo `pageTransitionsTheme` do `AppTheme` (iOS fica com o
  Cupertino). `ProductImage(heroTag:)` faz o `Hero` da foto e se desliga com "reduzir movimento".
- **App**: `AppNavigator.resetTo` esmaece (`fade_scale`), `confirm` sobe de baixo (`sheet_up`), e
  `push(..., silent: true)` marca as rotas com som próprio. O `TransitionSoundObserver` (em
  `navigatorObservers`) toca `transition` em avançar, voltar e janelas, e o `AppSounds.transition`
  corta o toque que acabou de tocar (um som por ação). Na Home, só a aba visível tem `Hero`
  (`HeroMode`), porque as abas ficam montadas juntas.

## Onda 7: perfil em análise e bloqueado (030)

- **Servidor**: `AccountState` (`server/lib/src/auth/account_state.dart`) confere `users.status` no
  login (depois das credenciais) e, como middleware logo depois do `requireSession`, em toda chamada;
  ao recusar, encerra as sessões e os aparelhos lembrados. Simulador: `MockAccounts.accountState`.
- **App**: novo tipo `InterScreenKind.accountState` no catálogo. O `InterScreenController` chama
  `onAccountRefused`, que usa o gancho `InterScreenEnvironment.accountRefused` (`goToAccountState`
  em `lib/app/session_expired.dart`): esquece a conta e abre a cena `account_state` sem volta. O
  login sobrescreve o gancho para mandar a última entrada como "Tentar de novo"; a Launch abre a
  mesma cena (`GoAccountState`).

## Padrões de projeto usados

| Padrão | Onde |
|---|---|
| **MVVM** | Cada cena: View ↔ ViewModel (`ChangeNotifier`) ↔ Server |
| **Factory** | `*Factory.make()` das cenas e `*Factory` dos componentes do DS |
| **Coordinator** | `*Coordinator`: navegação fora da View e da ViewModel |
| **Delegate** | Callbacks das ViewModels de componente (`onPressed`, `onChanged`, `onSelected`) |
| **Strategy / Protocolo** | `ApiClient` (mock ↔ HTTP real), `SessionStore`, `RememberVault`, `*Server`; no servidor, `Mailer`, `EmailConfirmer`, `ExternalIdentityProvider`, `CepProvider` |
| **Chain / fila de etapas** | `PostLoginRouter` (termos → endereço → Home) |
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
flutter test                           # ViewModels das cenas, inter telas e fluxos (test/flows/)
cd packages/core && flutter test       # repositórios, HttpApiClient e a bateria contra o simulador
cd packages/api_contract && dart test  # o próprio validador do contrato
cd server && dart test                 # servidor: unidade, integração e a bateria contra o handler
```
