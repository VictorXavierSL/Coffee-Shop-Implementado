# Arquitetura e processo de desenvolvimento — Coffee Shop (Mobile II)

Este guia explica **como o projeto é construído** e **como ele foi desenvolvido**:

1. [Visão geral das camadas](#1-visão-geral-das-camadas)
2. [MVVM neste projeto: as cenas](#2-mvvm-neste-projeto-as-cenas)
3. [MVVM no Design System: os componentes](#3-mvvm-no-design-system-os-componentes)
4. [Fluxos](#4-fluxos)
5. [Contrato primeiro e servidor de demonstração](#5-contrato-primeiro-e-servidor-de-demonstração)
6. [Processo de desenvolvimento com o spec-kit](#6-processo-de-desenvolvimento-com-o-spec-kit)
7. [Onde aprofundar](#7-onde-aprofundar)

> O [README.md](README.md) é a fonte de verdade do projeto (decisões, telas, rotas, como rodar).
> Este guia explica o **porquê** e o **como**. A referência técnica por onda fica em
> [docs/ARQUITETURA.md](docs/ARQUITETURA.md).

---

## 1. Visão geral das camadas

O repositório é um **monorepo** com cinco partes. Cada uma tem uma responsabilidade, e as
dependências seguem uma única direção (constitution, princípio I, não negociável).

```mermaid
flowchart TB
  subgraph APP["App Flutter — lib/"]
    direction TB
    Scenes["59 cenas MVVM<br/>lib/scenes/&lt;cena&gt;/"]
    AppCore["lib/app/<br/>composition root, navegação,<br/>inter telas, sons, transições"]
  end
  DS["Design System<br/>packages/design_system<br/>tokens · 73 componentes · 19 animações<br/>sons · transições · Sample App"]
  Core["Core<br/>packages/core<br/>modelos · repositórios · ApiClient<br/>HttpApiClient · MockApiClient (testes)"]
  Contract["Contrato<br/>packages/api_contract<br/>openapi.yaml 1.6.0 · validador ·<br/>bateria única de testes"]
  Server["Servidor de demonstração<br/>server/ — Dart + shelf"]
  DB[("PostgreSQL 16<br/>26 migrações + seed")]

  Scenes --> AppCore
  Scenes --> DS
  Scenes --> Core
  AppCore --> DS
  AppCore --> Core
  Core -. "HTTP/JSON (o contrato)" .-> Server
  Server --> DB
  Contract -. "valida" .-> Core
  Contract -. "valida" .-> Server
```

| Parte | Sabe | Não sabe |
|---|---|---|
| **Design System** (`packages/design_system`) | Tokens visuais (cores, tipografia, espaçamento), componentes, animações, sons e transições | Regras de negócio, API, telas do app |
| **Core** (`packages/core`) | Modelos (`User`, `Product`, `Order`…), repositórios, o cliente HTTP e o simulador em memória | Widgets, navegação |
| **Contrato** (`packages/api_contract`) | Todas as rotas, corpos e erros (OpenAPI 3) | Como o servidor ou o app são feitos |
| **Servidor** (`server/`) | Regras do domínio, segurança, Postgres, integrações simuladas | O app (é um programa separado) |
| **App** (`lib/`) | Junta tudo em cenas; navegação e composição | SQL, detalhes do HTTP |

Regras que tornam isso verificável:

- O **app nunca guarda dados de negócio por conta própria**: tudo vem do servidor pelo contrato
  (princípio V). O simulador em memória (`MockApiClient`) existe **só para os testes**.
- Os componentes do DS **nunca usam hexadecimal**: leem papéis semânticos
  (`context.colors.primary`, `context.sceneColors.stage`).
- Integrações externas (banco, Pix, NFC-e, e-mail, Google/Apple) são **simuladas no servidor**,
  documentadas em [docs/SIMULACOES.md](docs/SIMULACOES.md) e trocáveis por uma real sem mexer no app
  (princípio VII).

---

## 2. MVVM neste projeto: as cenas

Cada tela é uma **cena** em `lib/scenes/<cena>/`, com **cinco papéis** (princípio II). É o MVVM
clássico (Model, View, ViewModel), com dois papéis extras que tiram da ViewModel o que não é estado:
o **Coordinator** (navegação) e o **Server** (acesso aos dados).

```mermaid
flowchart LR
  F["Factory<br/>make()"] -->|cria| S["Server<br/>(interface + Default)"]
  F -->|cria| C["Coordinator<br/>(interface + Default)"]
  F -->|cria| VM["ViewModel<br/>ChangeNotifier"]
  F -->|devolve| V["View<br/>Widget"]
  V -->|eventos: toque, digitação| VM
  VM -->|notifyListeners| V
  VM -->|pede dados| S
  VM -->|pede navegação / mensagem| C
  S --> R["Repositório (core)"]
  C --> N["AppNavigator / PostLoginRouter"]
```

| Arquivo | Papel | Pode | Não pode |
|---|---|---|---|
| `<cena>_factory.dart` | **Factory**: monta a cena | Ler `AppDependencies`, criar Server, Coordinator e ViewModel, devolver a View dentro da `SoundZone` | Ter regra de negócio |
| `<cena>_view.dart` | **View**: desenha | Ler a ViewModel, montar componentes do DS, repassar eventos | Chamar a API, navegar, decidir |
| `<cena>_view_model.dart` | **ViewModel**: estado e ações | Validar, guardar o estado, chamar o Server, pedir ao Coordinator | Importar `Navigator`, `BuildContext` ou HTTP |
| `<cena>_server.dart` | **Server**: protocolo de dados da cena | Traduzir a necessidade da cena em chamadas aos repositórios | Guardar estado de tela |
| `<cena>_coordinator.dart` | **Coordinator**: navegação e mensagens | Abrir telas, folhas, diálogos e avisos | Ter estado |

### Exemplo real: a cena de Login

**Factory** — o único lugar que conhece as implementações concretas
(`lib/scenes/login/login_factory.dart`):

```dart
abstract final class LoginFactory {
  static Widget make({String initialIdentifier = ''}) {
    final deps = AppDependencies.instance;                       // composition root
    final server = DefaultLoginServer(authRepository: deps.authRepository);
    final coordinator = DefaultLoginCoordinator();
    final viewModel = LoginViewModel(server: server, coordinator: coordinator, initialIdentifier: initialIdentifier);
    return SoundZone(local: SoundLocal.conta, child: LoginView(viewModel: viewModel));
  }
}
```

**Server** — um *protocolo* (interface) e a sua implementação (`login_server.dart`):

```dart
abstract interface class LoginServer {
  Future<User> login({required String identifier, required String password}); // POST /auth/login
  Future<User> external(AuthProvider provider);                               // POST /auth/external
}

class DefaultLoginServer implements LoginServer {
  DefaultLoginServer({required AuthRepository authRepository}) : _auth = authRepository;
  final AuthRepository _auth;

  @override
  Future<User> login({required String identifier, required String password}) async =>
      (await _auth.login(identifier: identifier, password: password)).user;
  // ...
}
```

**Coordinator** — navegação fora da ViewModel (`login_coordinator.dart`):

```dart
abstract interface class LoginCoordinator {
  void signedIn(User user);   // → PostLoginRouter (termos → endereço → Home / painel)
  void openRegister();        // → AppNavigator.push(RegisterFactory.make())
  void showError(String message);
  // ...
}
```

**ViewModel** — estado + ações, sem saber de widgets nem de HTTP (`login_view_model.dart`):

```dart
Future<void> submit() async {
  if (isLoading) return;
  _identifierError = Validators.identifier(_identifier);   // validação local
  _passwordError = Validators.password(_password);
  if (_identifierError != null || _passwordError != null) { notifyListeners(); return; }

  _isLoading = true;
  notifyListeners();
  final error = await runBlocking(                         // café fumegante (inter tela 004)
    InterScreenTexts.login,
    () => _server.login(identifier: _identifier, password: _password),
    (User user) => afterRecovery(() => _coordinator.signedIn(user)),
    isRead: false,
  );
  _isLoading = false;
  if (error != null) _formError = ErrorCatalog.resolve(error).title; // "Usuário ou senha incorretos."
  notifyListeners();
}
```

**View** — só desenha e repassa (`login_view.dart`): escuta a ViewModel (`ListenableBuilder`),
monta `AppTextField`, `ActionButton` e `ProviderButton` a partir das ViewModels de componente que a
ViewModel da cena expõe, e chama `vm.submit()` no toque.

### Por que assim

- **Testável sem Flutter rodando a tela nem servidor**: os testes de `test/scenes/` trocam o Server
  e o Coordinator por *fakes* e conferem estado e navegação pedida. Isso só é possível porque a
  ViewModel depende de **interfaces** (princípio IX).
- **Uma mudança, um lugar**: trocar o destino depois do login é mexer no Coordinator; trocar a rota
  da API é mexer no repositório; trocar o visual é mexer no DS.
- **Composition root único**: `AppDependencies.instance` (`lib/app/app_dependencies.dart`) cria uma
  vez os repositórios, as *stores* observáveis (`CartStore`, `FavoritesStore`, `ThemeController`,
  `SoundPreference`) e o `ApiClient`; as Factories só leem dali.

---

## 3. MVVM no Design System: os componentes

Os 73 componentes de `packages/design_system/lib/src/components/<nome>/` repetem a ideia em
miniatura, com três arquivos (princípio IV):

| Arquivo | Papel |
|---|---|
| `<nome>_view_model.dart` | Dados de **uma instância** (texto, estado, habilitado) e os *callbacks* (`onPressed`, `onChanged`) |
| `<nome>_factory.dart` | As **variantes válidas** da prévia 04 (`primary`, `outline`, `addItem`, `back`…) |
| `<nome>_component.dart` | O widget, que **só desenha** a ViewModel |

```dart
// ViewModel da cena (app) — escolhe a variante e delega a ação
ActionButtonViewModel get buyButton => ActionButtonFactory.primary(
      label: 'Comprar agora',
      isEnabled: product.isAvailable,
      onPressed: buyNow, // Delegate: o botão não sabe o que acontece
    );

// View da cena
ActionButtonComponent(viewModel: vm.buyButton)
```

O componente também cuida do que é **visual e transversal**: o `ActionButton` toca o som do seu
tipo (`TapKind.primario`) na família do local da cena (`SoundZone`), a `ProductImage` faz o `Hero`
da foto, e todos respeitam "reduzir movimento". O app não repete essas regras em cada tela.

O **Sample App** (`packages/design_system/example/`) mostra todos os tokens e todas as variantes
nos dois temas, chamando as mesmas Factories que o app usa.

---

## 4. Fluxos

### 4.1 Fluxo de dados de uma ação

O que acontece quando o cliente toca em "Entrar":

```mermaid
sequenceDiagram
  actor U as Cliente
  participant V as LoginView
  participant VM as LoginViewModel
  participant S as LoginServer
  participant R as AuthRepository (core)
  participant A as AuthorizedApiClient
  participant H as HttpApiClient
  participant API as Servidor (shelf)
  participant DB as Postgres

  U->>V: toca "Entrar"
  V->>VM: submit()
  VM->>VM: valida campos, isLoading = true
  VM-->>V: notifyListeners (café fumegante após 300 ms)
  VM->>S: login(identifier, password)
  S->>R: login(...)
  R->>A: ApiRequest POST /auth/login
  A->>H: + Authorization: Bearer (quando há sessão)
  H->>API: HTTP JSON
  API->>API: middlewares (log, métricas, CORS, versão, limites, sessão)
  API->>DB: SELECT / UPDATE (bcrypt, tentativas)
  DB-->>API: linha
  API-->>H: 200 { user, token } ou { error: { code } }
  H-->>R: ApiResponse
  R-->>S: Session (guardada no SessionStore)
  S-->>VM: User
  alt sucesso
    VM->>VM: coordinator.signedIn(user)
  else erro previsto
    VM->>VM: ErrorCatalog.resolve(code) → texto ou inter tela
  end
  VM-->>V: notifyListeners
```

Pontos importantes:

- **Erros previstos** (código do contrato) passam pelo `ErrorCatalog` e viram uma mensagem curta
  ou uma **inter tela animada** (sem internet, fora do ar, algo deu errado, copo vazio), com a
  prioridade da spec 004. Catálogo em [docs/INTER_TELAS.md](docs/INTER_TELAS.md).
- **Sessão e conta lembrada**: o token vai no `SessionStore`; o lembrete da conta fica no cookie
  `HttpOnly` (web) ou no armazenamento seguro (celular). Sessão vencida no meio do uso abre a tela
  de senha **por cima**, e a tela de baixo continua ao entrar.
- **Escrita com dinheiro** (`POST /orders`, reembolso) leva `Idempotency-Key`: repetir o toque
  não cobra duas vezes.

### 4.2 Navegação e perfis

Toda navegação passa pelos Coordinators, que usam o `AppNavigator` (um `navigatorKey` global).
Depois de entrar, o **`PostLoginRouter`** decide a fila de etapas conforme a conta:

```mermaid
flowchart LR
  Launch{{"Launch<br/>(tela invisível)"}} -->|sem conta lembrada| Onboarding --> Login
  Launch -->|conta lembrada| BoasVindas[Boas-vindas]
  BoasVindas -->|sessão vencida| Senha
  Login --> Cadastro
  Login --> Recuperar[Recuperar senha]
  Login & Cadastro & BoasVindas & Senha --> PLR{{PostLoginRouter}}
  PLR -->|termos novos| Termos[Aceite dos termos]
  Termos --> PLR
  PLR -->|cliente sem endereço| Endereco[Endereço]
  Endereco --> PLR
  PLR -->|cliente| Home
  PLR -->|ADM| AdminHome[Painel de ADM]
  PLR -->|entregador| CourierHome[Painel do entregador]
  PLR -.->|conta em análise / bloqueada| Conta[Inter tela de conta]
```

| Perfil | Entra por | Começa em | Fluxo principal |
|---|---|---|---|
| **Cliente** | e-mail/usuário + senha, Google/Apple (simulados), conta lembrada | Home | catálogo → detalhes → carrinho → pagamento → detalhamento → mapa → avaliação |
| **ADM** | **só senha** | Painel de ADM | índices do dia, pedidos, cardápio, promoções e cupons, taxas, revisões, usuários, dashboard, status, chats, Demonstração |
| **Entregador** | **só senha** | Painel do entregador | disponíveis → pegar (até 3) → iniciar viagem → Cheguei → Cliente recebeu / ausente / recusado |

### 4.3 Fluxo de compra (cliente)

```mermaid
flowchart LR
  Home -->|card| Detalhes
  Detalhes -->|+ ou Comprar agora| Carrinho[(Carrinho na conta)]
  Home & Detalhes -.->|ícone da sacola| Painel[Painel lateral]
  Painel --> Pedido
  Carrinho --> Pedido
  Pedido -->|cartão| Banco{{Banco simulado}}
  Pedido -->|Pix| Pix[Tela do Pix]
  Pix --> Banco
  Banco -->|aprovado| ResOk[Resultado: café sobe]
  Banco -->|recusado / estornado| ResErr[Resultado: fumaça vermelha]
  ResOk -->|Acompanhar pedido| Detalhamento
  ResErr -->|Tentar outra forma| Pedido
  Detalhamento -->|Acompanhar| Mapa[Acompanhamento com mapa]
  Detalhamento -->|Chat com o entregador| Chat
  Detalhamento -->|recebido| Avaliar[Avaliar pedido]
  Detalhamento -->|Cancelar| Cancelar[Cancelamento e reembolso]
```

O **servidor** calcula tudo o que é dinheiro (resumo, cupom, taxa de entrega pela distância,
reembolso, lucro do dashboard). O app só mostra. O pedido percorre os estados
`awaiting_payment → placed → preparing → awaiting_courier → on_the_way → at_door → delivered →
completed` (ou `cancelled`; na retirada, `ready_for_pickup → picked_up`; pagamento recusado ou
expirado fica fora do histórico), e cada mudança gera uma notificação (020) que o app busca a cada
5 s.

### 4.4 Telas de animação, sons e transições

- Cada animação de estado tem uma **linha do tempo de marcos** em ms (`AnimationTimeline`), usada
  pela animação e pelo som. O `StateAnimationView` pede o som (`AppSounds.cue`) **no mesmo frame**
  em que a animação começa; um teste confere cada marco com ±50 ms.
- Cada cena declara o seu **local** (`SoundZone`): o timbre diz onde o cliente está e a variação diz
  o que ele fez. O DS só conhece a **porta** `AppSounds`; o app implementa com o `audioplayers`
  (`lib/app/sound/`). Nos testes fica o `NoSounds`, mudo.
- As transições (013, bônus) vivem no DS (`AppTransitions`) e entram pelo tema. O
  `TransitionSoundObserver` toca o som de troca de tela, com **um som por ação**.

### 4.5 Dentro do servidor

```mermaid
flowchart LR
  Req[Requisição] --> Log[requestLog] --> Met[métricas 027] --> Err[errorBoundary] --> Cors[CORS rede local]
  Cors --> Ver[versão do contrato] --> Delay[atraso de demo] --> Lim[limite do corpo] --> Json[só JSON] --> Ses[sessão + papel + situação da conta]
  Ses --> Rot[Rotas por domínio<br/>auth · catalog · cart · orders · payments · map · fiscal · admin · courier · chat …]
  Rot --> SQL[(Postgres)]
```

Cada domínio fica em `server/lib/src/<domínio>/`. Segurança de mercado (princípio VIII): senhas com
bcrypt, limites por conta e por IP, papel lido do banco em toda chamada, registro de ações do ADM só
de acréscimo (gatilho no Postgres) e textos do usuário sempre tratados como texto.

---

## 5. Contrato primeiro e servidor de demonstração

```mermaid
flowchart LR
  Spec[Spec da onda] --> OA["openapi.yaml<br/>(nova fatia)"] --> Srv[Servidor] --> AppC[Repositório + cena no app]
  OA --> Suite["Bateria única de contrato<br/>contract_suite.dart"]
  Suite -->|roda contra| Mock[MockApiClient]
  Suite -->|roda contra| Handler[Handler do servidor + Postgres de teste]
  Suite -->|roda contra| HTTP[Servidor de pé, por HTTP]
```

- **Fonte única**: `packages/api_contract/openapi.yaml` (OpenAPI 3.0.3, versão **1.6.0**, 151
  operações). Histórico em [docs/API_CHANGELOG.md](docs/API_CHANGELOG.md); referência legível em
  [docs/API.md](docs/API.md).
- Em cada onda, as rotas novas entram **primeiro no contrato**, depois no servidor, depois no app
  (princípio VI; regra 2 das ondas).
- A mesma bateria de testes roda contra o simulador e contra o servidor real. Por isso o simulador
  pode substituir o servidor nos testes sem mentir sobre o comportamento.

---

## 6. Processo de desenvolvimento com o spec-kit

O projeto foi construído com o **[spec-kit](https://github.com/github/spec-kit) 1.4.5**
(desenvolvimento guiado por especificação), usando o Claude Code como agente e o dono do
repositório como quem decide.

### 6.1 Peças

| Peça | Onde | Para quê |
|---|---|---|
| **Constitution** | `.specify/memory/constitution.md` (versão 2.3.0) | Os 10 princípios que todo plano precisa respeitar (camadas, MVVM, tokens, servidor mock, contrato primeiro, simulações, segurança, testabilidade, dependências mínimas) |
| **Specs** | `specs/0NN-<nome>/spec.md` (32 specs) | **O que** a funcionalidade faz: histórias, requisitos (FR), critérios de sucesso (SC), casos de borda, sem tecnologia |
| **Ondas** | [`specs/ONDAS.md`](specs/ONDAS.md) | A **ordem de implementação** (10 ondas), as regras de fatias do contrato, notas cruzadas e partes A/B/C |
| **Prévia visual** | `.claude/skills/visual-nao-implementado-04/` | **Como fica**: cores, desenho, movimento e sons (padrão visual desde a constitution 2.0.0) |
| **Linha do tempo** | `.claude/skills/linha-do-tempo/SKILL.md` (`/linha-do-tempo`) | Cada passo e decisão, com data, desde o primeiro dia |
| **README** | [README.md](README.md) | Fonte de verdade: vale mais do que um pedido novo |

### 6.2 Ciclo de cada spec

```mermaid
flowchart LR
  A["/speckit-specify<br/>spec.md + checklist"] --> B["/speckit-clarify<br/>perguntas ao dono"]
  B --> C["/speckit-plan<br/>plan · research · data-model ·<br/>contracts · quickstart"]
  C --> D["/speckit-tasks<br/>tasks.md (T001…)"]
  D --> E["/speckit-analyze<br/>consistência entre artefatos"]
  E --> F{{"Aprovação do dono"}}
  F --> G["/speckit-implement<br/>marca [X] em cada tarefa"]
  G --> H["Teste do dono<br/>(navegador / celular)"]
  H --> I["Commit na dev<br/>+ README + linha do tempo"]
```

Artefatos de uma spec (exemplo: `specs/012-sons-interface/`):

| Arquivo | Conteúdo |
|---|---|
| `spec.md` | Histórias de usuário, FR, SC, casos de borda, clarificações com data |
| `checklists/requirements.md` | Qualidade da spec (sem tecnologia, testável, sem ambiguidade) |
| `plan.md` | Contexto técnico, **Constitution Check**, estrutura de arquivos, decisões |
| `research.md` | Decisões (R1, R2…) com alternativas consideradas |
| `data-model.md` | Entidades, campos, estados e regras |
| `contracts/` | Contratos internos ou de API da funcionalidade |
| `quickstart.md` | Como validar de ponta a ponta |
| `tasks.md` | Tarefas numeradas e ordenadas, com `[P]` para as paralelas e notas da implementação |

### 6.3 Ondas

As 32 specs foram agrupadas em ondas para que cada onda entregue algo **usável** e o contrato
cresça em fatias (aprovado em 2026-12-02):

| Onda | Nome | Specs | Situação |
|---|---|---|---|
| 1 | Base | 001, 002, 003, 004 | concluída |
| 2 | Conta | 005, 021-A, 014-A | concluída |
| 3 | Catálogo | 006, 031 | concluída |
| 4 | Compra | 007, 015, 023, 011-A, 022-A | concluída |
| 5 | Pedido e entrega | 008, 014-B, 016, 017, 018, 019, 020 | concluída |
| 6 | Perfil | 010, 011-B, 014-C, 021-B, 022-B | concluída |
| 7 | ADM e entregador | 024–030 | concluída |
| 8 | Acabamento | 012 (sons), 013 (transições, bônus) | concluída |
| 9 | Esteira | 009 e os testes robustos adiados | implementada; falta conferir o workflow no GitHub |
| 10 | Desempenho e review | 032 | a fazer |

Regras principais (completas em [specs/ONDAS.md](specs/ONDAS.md)): uma onda por vez; contrato
primeiro, em fatias; uma nota "(0NN)" dentro de outra spec entra na onda mais tarde das duas; specs
em partes (A, B, C) têm cada parte na sua onda; nada é implementado antes da hora.

### 6.4 Regras de trabalho

- **README prevalece**: quando um pedido diverge do README ou da constitution, a divergência é
  apontada e o dono decide. Decisões importantes são **perguntadas**, nunca tomadas sozinhas.
- **Implementar só com aprovação explícita**; parar e avisar em bloqueios de permissão.
- **Branches**: todo trabalho na `dev`; a `main` só recebe **pull request `dev` → `main`**, e o
  merge é sempre do dono.
- **Toda decisão nova** vai para o README (seção Histórico) e para a linha do tempo.
- **Segredos** (`server/.env`) ficam fora do git e fora dos comandos do agente.

### 6.5 Skills do projeto (Claude Code)

| Skill | Para quê |
|---|---|
| `/speckit-specify`, `-clarify`, `-plan`, `-tasks`, `-analyze`, `-implement`, `-checklist`, `-converge`, `-constitution` | O ciclo do spec-kit |
| `/ondas-specs` | Reanalisar as ondas, encaixar uma spec nova, achar incompatibilidades entre specs |
| `/linha-do-tempo` | Mostrar o histórico ou registrar um passo (`/linha-do-tempo adicionar: …`) |
| `/visual-nao-implementado-04` | Abrir a prévia visual vigente (telas, animações e a mesa de sons) |
| `/ambiente-dev` | Listar, conferir, instalar ou remover o que a máquina precisa (Flutter, Postgres…), sem administrador |

### 6.6 Exemplo de ponta a ponta: a onda 8 (sons)

1. **Specify/clarify** (27/11 e 02/12): o dono achou os sons da prévia 03 secos → sons macios, por
   **local** e por **tipo** de botão; depois pediu **sincronia** som × animação com teste.
2. **Prévia 04**: a mesa de sons virou a referência de *como soa*.
3. **Plan** (04/12): `audioplayers` como exceção ao princípio X → constitution **2.3.0**; sons gerados
   offline a partir das receitas da prévia (CC0), em vez de baixar de bases de terceiros.
4. **Tasks**: 15 tarefas (gerador, porta no DS, componentes, app, testes, docs).
5. **Implement**: gerador → DS → app → teste de sincronia (±50 ms) → docs; suítes verdes.
6. **Teste do dono** no celular → commit na `dev` → registro no README e na linha do tempo.

### 6.7 Esteira de testes (onda 9, spec 009)

Um comando roda tudo, na ordem, e para no primeiro problema de cada etapa:

```text
tool/esteira.ps1 (Windows) · tool/esteira.sh (Linux, macOS, GitHub Actions)
  1. sobe um servidor de teste próprio (banco coffee_esteira, porta livre, sorteios fixos,
     chave de reset nova a cada rodada; o server/.env não é lido)
  2. etapas: análise → Design System → core → api_contract → servidor → textos maliciosos
     → acesso negado → contrato por HTTP → app → ponta a ponta (fluxos)
  3. relatório em build/esteira/ (relatorio.json e relatorio.md), com "Fluxo X, passo Y"
```

- **Portões** lidos do `openapi.yaml`: cada campo de texto de cada rota recebe os textos maliciosos
  (`server/test/support/field_rules.dart` diz se o campo recusa, guarda literal, busca ou
  neutraliza), e cada rota é chamada sem login e com o papel errado
  (`server/test/support/access_matrix.dart`). Rota nova sem regra **faz a esteira falhar**.
- **Ponta a ponta** (`test/e2e/`): os fluxos usam os repositórios reais do app contra o servidor de
  teste, como um aparelho; cada passo tem nome, que aparece no relatório quando falha.
- **Prazos longos** (porta, GPS, chat, cupons) são testados recuando as datas no banco de teste.
- **GitHub Actions** (`.github/workflows/esteira.yml`): a cada push na `dev` e em todo PR para a
  `main`; à mão, com repetições, para procurar falhas intermitentes.

---

## 7. Onde aprofundar

| Assunto | Documento |
|---|---|
| Decisões, telas, rotas, como rodar | [README.md](README.md) |
| Arquitetura por onda, sequência, padrões | [docs/ARQUITETURA.md](docs/ARQUITETURA.md) |
| Tokens e componentes | [docs/DESIGN_SYSTEM.md](docs/DESIGN_SYSTEM.md) |
| Animações, sons e transições (como trocar) | [docs/ASSETS.md](docs/ASSETS.md) |
| Loading e erros previstos | [docs/INTER_TELAS.md](docs/INTER_TELAS.md) |
| API (rotas, erros, exemplos) | [docs/API.md](docs/API.md) · [openapi.yaml](packages/api_contract/openapi.yaml) · [changelog](docs/API_CHANGELOG.md) |
| O que é simulado e como trocar por real | [docs/SIMULACOES.md](docs/SIMULACOES.md) |
| Créditos de terceiros | [docs/CREDITOS.md](docs/CREDITOS.md) |
| Princípios | [.specify/memory/constitution.md](.specify/memory/constitution.md) |
| Ordem de implementação | [specs/ONDAS.md](specs/ONDAS.md) |
| Histórico completo | `/linha-do-tempo` ([arquivo](.claude/skills/linha-do-tempo/SKILL.md)) |
