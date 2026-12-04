<!--
Sync Impact Report
- Version change: 2.2.0 → 2.3.0 (MINOR, 2026-12-04: exceção no princípio X para o pacote
  **`audioplayers`** (MIT) só no app, atrás da porta `AppSounds` do Design System, para os sons da
  012; o `flutter_secure_storage` passa a guardar também a preferência "Sons do app". Decisão do dono
  no `/speckit-plan` da onda 8 (D-2); os sons são gerados pelo projeto a partir da prévia 04 (D-1).
  Spec afetada: 012.)
- Anterior: 2.1.1 → 2.2.0 (MINOR, 2026-12-03: exceção no princípio X para o pacote
  **`qr`** (Dart puro, BSD-3) **só no servidor**, para gerar a matriz do QR Code do Pix da 015; o
  app só desenha a matriz recebida, sem pacote novo. Decisão do dono no `/speckit-plan` da onda 4;
  spec afetada: 015.)
- Anterior: 2.1.0 → 2.1.1 (PATCH, 2026-12-03: o `flutter_secure_storage`, já aprovado na
  2.1.0, passa a guardar também o histórico de buscas da 031 no celular nativo (na web, só em
  memória). Mesmo pacote, sem dependência nova. Decisão do dono no `/speckit-plan` da 031; spec
  afetada: 031.)
- Anterior: 2.0.0 → 2.1.0 (MINOR, 2026-12-02: duas exceções no princípio X para a 005: o
  pacote **`image_picker`** (foto de perfil da galeria ou da câmera, decisão do dono de 2026-11-27,
  FR-014) e o **`flutter_secure_storage`** (lembrete da conta lembrada no cofre do celular nativo,
  decisão do dono no `/speckit-plan` da 005: "cookie protegido" na web). Aprovado pelo dono;
  spec afetada: 005.)
- Anterior: 1.7.1 → 2.0.0 (MAJOR, 2026-12-02: o princípio III é redefinido. ~~Fiel ao Figma~~ →
  **Fiel à Prévia 04**: a prévia `/visual-nao-implementado-04` é o padrão do visual, das animações
  e dos sons de todas as ondas, convertida no Design System do git (`packages/design_system`), que
  é a fonte da verdade do código. A prévia decide como fica; as specs decidem o que acontece; onde a
  prévia está desatualizada, vale a spec. O Figma fica só como referência histórica. Tokens de cena
  (`context.sceneColors`) entram ao lado de `context.colors`. Aprovado pelo dono do repositório;
  afeta todas as specs 003–030 (linha "Padrão visual") e `specs/ONDAS.md` regra 8.)
- Princípio modificado: III. Design System Guiado por Tokens e Fiel ao Figma → III. Design System
  Guiado por Tokens e Fiel à Prévia 04. Seções adicionadas ou removidas: nenhuma.
- Templates: nenhuma alteração (o plan-template lê esta constitution em tempo de execução).
- Acompanhamento: README, `docs/DESIGN_SYSTEM.md`, `docs/ASSETS.md` e cada spec recebem a
  referência à prévia 04; levar o DS para o repositório `Designer-Systen-model-viwer-Aulas-Mobile-2`
  fica como demanda da linha do tempo (ponto 51).
- Anterior: 1.7.0 → 1.7.1 (PATCH, 2026-12-02: o Postgres roda localmente (instalado ou
  portátil, sem administrador) e o Docker Compose passa a ser só sugestão no README; exceção no
  princípio X para o pacote oficial `http` do Dart no app (HttpApiClient em Android, iOS e web).
  Aprovado pelo dono do repositório no `/speckit-plan` da 001; specs afetadas: 001 e 002.)
- Anterior: 1.6.0 → 1.7.0 (MINOR, 2026-12-02: Painel do entregador. Exceção no princípio X
  para os pacotes de localização (GPS, só para o entregador, durante as entregas) e de abrir o app
  de navegação; papel "entregador" no princípio VIII. Aprovado pelo dono do repositório; specs
  afetadas: 028, 008, 016, 024, 026 e 021.)
- Anterior: 1.5.0 → 1.6.0 (MINOR, 2026-12-02: papéis e acesso administrativo. Princípio
  VIII expandido: papel verificado pelo servidor em toda rota restrita, acessos negados
  registrados, registro de ações de ADM só de acréscimo, senha de novo em ações sensíveis, acesso
  mínimo a dados pessoais e ao menos um ADM ativo. Aprovado pelo dono do repositório; specs
  afetadas: 024, 025, 026, 027 e 005.)
- Anterior: 1.4.0 → 1.5.0 (MINOR, 2026-12-02: segurança de texto vira regra global.
  Princípio VIII expandido (todo texto de fora é não confiável: validação no servidor, consultas
  parametrizadas contra injeção de SQL, codificação na saída, logs seguros, limite de corpo e
  testes maliciosos na esteira) e novo portão no "Fluxo de Trabalho": todo plano com entrada de
  texto lista os campos e como se protege, sem exceção. Aprovado pelo dono do repositório; specs
  afetadas: as FRs de segurança de texto marcadas em 001, 002, 005, 006, 007, 009, 010, 011,
  014, 018, 019 e 020, que passam a ser exigências da constitution.)
- Anterior: 1.3.0 → 1.4.0 (MINOR, 2026-12-02: comprovante do pedido e nota fiscal de
  consumidor (NFC-e, modelo 65) simulada, sem a SEFAZ, por trás de uma interface pronta para a
  emissão real; exceção no princípio X para gerar PDF/XML no servidor e salvar/compartilhar
  arquivos no app. Princípios VII e X expandidos. Aprovado pelo dono do repositório; spec
  afetada: 018.)
- Anterior: 1.2.0 → 1.3.0 (MINOR, 2026-12-02: validação de CEP do cadastro de endereço
  por um serviço de CEP gratuito real, consultado só pelo servidor, com plano B simulado.
  Princípios VII e X expandidos. Aprovado pelo dono do repositório; spec afetada: 014.)
- Anterior: 1.1.0 → 1.2.0 (MINOR, 2026-12-02: o mapa de entrega deixa de ser simulado e
  passa a usar um serviço de mapa real e gratuito, consultado pelo servidor; o mapa simulado vira
  plano B. Princípio VII expandido e exceção no princípio X para o pacote de mapa do app.
  Aprovado pelo dono do repositório; spec afetada: 008.)
- README: deve receber, na primeira feature implementada, que o mapa usa um serviço gratuito real
  (com atribuição) e o plano B.
- Histórico anterior: 1.0.0 → 1.1.0 (MINOR: nova restrição obrigatória de moeda)
- Histórico: (template sem valores) → 1.0.0 em 2026-11-27 (adoção inicial)
- Princípios adotados (todos novos):
  I. Separação em Camadas · II. Cenas MVVM com Cinco Papéis ·
  III. Design System Guiado por Tokens e Fiel ao Figma ·
  IV. Componentes = ViewModel + Factory + Component ·
  V. Servidor Mock Separado como Única Fonte de Dados ·
  VI. Contrato de API Primeiro · VII. Integrações Simuladas, Documentadas e Substituíveis ·
  VIII. Segurança por Padrão de Mercado · IX. Testabilidade por Interfaces ·
  X. Simplicidade, Dependências Mínimas e Propósito Didático
- Seções adicionadas: Restrições Técnicas e de Dados; Fluxo de Trabalho e Portões de Qualidade
- Seções removidas: nenhuma
- Templates (.specify/templates/*): plan-template.md possui "Constitution Check" genérico,
  que lê esta constitution em tempo de execução — nenhuma alteração necessária.
- Divergências com o README.md que DEVEM ser refletidas nele na primeira feature implementada:
  backend separado (Dart/shelf + Postgres) em vez de mock em memória no app; login por e-mail
  OU nome de usuário; dados de demonstração em Palmas-TO em vez do endereço do Figma;
  valores em real (R$) em vez de dólar.
- TODOs adiados: nenhum.
-->

# Coffee Shop Constitution

## Core Principles

### I. Separação em Camadas (NÃO NEGOCIÁVEL)

O sistema é composto por partes independentes, cada uma com uma única responsabilidade:

- **Design System** (`packages/design_system`): tokens, tema e componentes. MUST NOT conhecer
  regra de negócio nem modelos de domínio (`Product`, `Order`...); recebe texto já formatado.
- **Core** (`packages/core`): modelos, contrato `ApiClient`, repositórios, sessão e stores.
  MUST NOT conhecer telas.
- **App** (`lib/`): única parte que junta Design System e Core em cenas.
- **Servidor mock** (pasta própria, fora do app): MUST NOT depender de Flutter nem do Design
  System.

As dependências fluem apenas `app → design_system` e `app → core`; os pacotes não dependem
entre si nem do app.

**Racional:** isolar responsabilidades torna cada parte testável e substituível e é o objeto
de estudo da disciplina.

### II. Cenas MVVM com Cinco Papéis

Toda tela MUST ser uma cena em `lib/scenes/<cena>/` com cinco arquivos:

- `<cena>_factory.dart`: `make()` monta server → coordinator → viewModel → view.
- `<cena>_view.dart`: só desenha e repassa eventos. MUST NOT conter regra de negócio.
- `<cena>_view_model.dart`: estado e ações (`ChangeNotifier`). MUST NOT usar `BuildContext`
  nem `Navigator`.
- `<cena>_coordinator.dart`: navegação e mensagens. MUST NOT guardar estado.
- `<cena>_server.dart`: interface do servidor da cena e sua implementação padrão.

Telas de estado (carregando, erro, vazio, sem conexão, sucesso/falha de pagamento) MUST ser
componentes reutilizáveis do Design System, acionados pela ViewModel, e não lógica espalhada
nas Views.

### III. Design System Guiado por Tokens e Fiel à Prévia 04

- A prévia **`/visual-nao-implementado-04`** (`.claude/skills/visual-nao-implementado-04/index.html`)
  é o padrão do **visual, das animações e dos sons** de todas as ondas. Ela é convertida no Design
  System que mora **no git** (`packages/design_system`), e esse DS é a fonte da verdade do código.
- A prévia decide **como fica** (cores, desenho, movimento, som); as specs decidem **o que
  acontece** (regras, textos, dados). Onde a prévia ficou desatualizada em relação a uma spec
  (ex.: "Dinheiro" no pagamento), MUST valer a spec.
- Telas que a prévia não mostra MUST usar os mesmos tokens e componentes do DS.
- Componentes e primitivas MUST NOT usar cor hexadecimal nem `AppColors` direto: leem papéis por
  `context.colors.<papel>`, cores fixas das cenas por `context.sceneColors.<papel>` e tipografia
  por `AppTypography`.
- Espaçamentos (4/8/12/16/24/32/48) e raios (6/8/12/16/24) MUST vir dos tokens.
- Animações MUST seguir o desenho e os `@keyframes` da prévia, com as linhas do tempo de marcos
  da 012 (FR-014). Os sons seguem a mesa de sons da prévia e entram na onda 8 (012).
- Todo componente MUST funcionar nos temas claro e escuro.
- O Figma *Coffee Shop Mobile App Design* fica só como **referência histórica**; uma nova versão
  visual MUST ser uma nova prévia (`-05`), aprovada pelo dono, e depois convertida no DS.

### IV. Componentes = ViewModel + Factory + Component

- Cada componente em `lib/src/components/<nome>/` MUST ter `<nome>_view_model.dart`
  (`@immutable`, estado + callbacks delegados), `<nome>_factory.dart` (variantes válidas) e
  `<nome>_component.dart` (só desenha).
- Cenas MUST criar componentes pela Factory, nunca montando a ViewModel "na mão".
- Todo componente novo MUST ser exportado em `design_system.dart` e ganhar uma seção no Sample
  App (`example/`).

### V. Servidor Mock Separado como Única Fonte de Dados (NÃO NEGOCIÁVEL)

- O backend é um **servidor mock separado do app**, escrito em **Dart (shelf)**, com banco
  **Postgres** simples e dados de demonstração criados por seed.
- O app MUST receber **todos** os dados desse servidor via HTTP (`HttpApiClient implements
  ApiClient`): usuário, catálogo, avaliações, indicação do dia, carrinho/pedido, pagamento e
  status de entrega. Nenhuma cena ou componente MAY conter dados de negócio fixos (produtos,
  preços, totais, status).
- Regras de negócio de dados (validação de login, preços por tamanho, descontos, totais,
  pagamento, estorno, avanço de status, recomendação) MUST ficar no servidor.
- O fluxo de dados é sempre `Cena → Server da cena → Repository → ApiClient → servidor`.
- O `MockApiClient` em memória de `packages/core` MUST ser mantido apenas para testes
  automatizados e MUST seguir o mesmo contrato do servidor.
- O servidor MUST ter instruções de execução documentadas (subir o Postgres, aplicar o seed,
  iniciar o servidor e apontar o app para ele).

**Racional:** o app precisa demonstrar um consumo real de API sem depender de um backend de
produção.

### VI. Contrato de API Primeiro

- Toda rota, código HTTP, corpo ou erro novo MUST ser documentado em `docs/API.md` **antes**
  de ser implementado no servidor, no `MockApiClient` ou no app.
- Erros seguem o formato único `{ "error": { "code": "...", "message": "..." } }`.
- Requisições `GET` MUST NOT alterar estado; mudanças de estado usam `POST`/`PUT`/`DELETE`.
- O token é injetado apenas pelo `AuthorizedApiClient` (Decorator).
- Trocar a implementação do `ApiClient` MUST exigir mudança apenas em
  `lib/app/app_dependencies.dart` (ou configuração equivalente).

### VII. Integrações Simuladas, Documentadas e Substituíveis

Login Google/Apple, verificação de e-mail, gateway de pagamento e emissão da nota fiscal
(NFC-e, emenda 1.4.0) são **simulados** nesta fase.
O **mapa de entrega** usa um **serviço de mapa real e gratuito** (emenda 1.2.0, spec 008): o
servidor consulta trajetos e endereços por trás de uma interface, com a implementação simulada
mantida como plano B, e o app só exibe o mapa. A **validação de CEP** do cadastro de endereço
(emenda 1.3.0, spec 014) também usa um **serviço de CEP gratuito real**, consultado só pelo
servidor, com plano B simulado (faixa de CEPs de Palmas). Para cada simulação (e para os serviços
reais de mapa e de CEP):

- O servidor MUST expor a integração por trás de uma interface (ex.: `OAuthProvider`,
  `EmailVerifier`, `PaymentGateway`), com uma implementação `Simulated*`, de modo que uma
  implementação real possa ser ligada sem alterar o app nem o contrato da API.
- O comportamento simulado MUST estar documentado em `docs/SIMULACOES.md`: o que é simulado,
  onde está, quais dados de demonstração disparam cada resultado e **como remover ou trocar**.
- Pagamento: o pedido só é confirmado após a resposta do gateway (estados
  `pending → approved | declined`, e `approved → refunded` quando algo falha após a
  aprovação, com estorno automático). Toda tentativa MUST ter chave de idempotência.
- Nota fiscal (emenda 1.4.0, spec 018): a **NFC-e é simulada** a partir de um modelo, sem
  consultar a SEFAZ, por trás de uma interface (ex.: `FiscalDocumentIssuer`) com a implementação
  `Simulated*`. Todo documento simulado MUST trazer, de forma visível, "SEM VALOR FISCAL —
  DOCUMENTO DE DEMONSTRAÇÃO" e dados de emitente fictícios, para nunca se passar por uma nota
  real.

### VIII. Segurança por Padrão de Mercado

- Senhas MUST ser armazenadas com hash forte e salt (ex.: bcrypt/argon2), nunca em texto puro.
- Login MUST usar mensagem genérica para credenciais inválidas, limitar tentativas
  (bloqueio temporário) e validar entrada no servidor e no app.
- Tokens MUST expirar; sessão expirada leva ao login.
- Segredos e credenciais MUST NOT ser versionados; configurações vêm de variáveis de ambiente
  com exemplo em `.env.example`.
- (1.5.0) **Todo texto vindo de fora** (digitado pelo cliente, vindo de serviços externos ou de
  arquivos enviados) MUST ser tratado como dado não confiável, em todas as features:
  - validado **no servidor** (tamanho máximo, formato, caracteres permitidos); a validação do app
    só ajuda o cliente e nunca a substitui;
  - consultas ao banco MUST ser **sempre parametrizadas**, nunca montadas juntando texto
    (proteção contra injeção de SQL); curingas de busca tratados como texto comum;
  - texto MUST NOT ser interpretado como comando, marcação ou código em nenhuma camada: exibido
    sempre como texto, codificado na saída (HTML, PDF, XML com entidades externas desligadas,
    URLs) e sem quebrar logs (sem dados sensíveis, quebras de linha neutralizadas);
  - corpos de requisição com limite de tamanho;
  - a esteira (009) MUST ter testes com textos maliciosos (ex.: `' OR '1'='1`,
    `<script>alert(1)</script>`, quebras de linha, caracteres de controle e textos gigantes) em
    cada campo de texto.
- (1.6.0) **Papéis e acesso administrativo** (specs 024–027; entregador na 1.7.0, spec 028):
  - toda conta MUST ter um papel (cliente, ADM ou entregador), e o **servidor** MUST verificar o papel em
    **toda** rota restrita; esconder botões no app não é proteção;
  - acessos negados MUST ser recusados sem revelar a função e MUST ser registrados;
  - toda ação de ADM que muda dados MUST entrar num **registro de ações só de acréscimo** (quem,
    quando, o quê, antes e depois, sem segredos);
  - ações sensíveis (dar ou tirar papel, suspender ou reativar conta, mudar taxas) MUST pedir a
    senha do ADM de novo;
  - o ADM MUST ver só os dados pessoais necessários à tarefa (LGPD): nunca senha, hash, tokens,
    códigos de recuperação, número de cartão ou código de segurança;
  - o sistema MUST ter sempre ao menos um ADM ativo.

### IX. Testabilidade por Interfaces

- ViewModels MUST depender de interfaces (Server, Coordinator, SessionStore) e ser testadas
  com fakes em `test/scenes/`.
- Toda mudança de contrato MUST atualizar os testes de contrato (`packages/core/test` e os
  testes do servidor).
- Uma esteira de testes dos fluxos do protótipo (ponta a ponta) está planejada como feature
  própria; até lá, cada feature MUST entregar testes de ViewModel e de contrato.

### X. Simplicidade, Dependências Mínimas e Propósito Didático

- Novas dependências do app MUST se limitar a bibliotecas de **animação**; OAuth e demais
  integrações são simulados sem pacotes extras. **Exceção (emenda 1.2.0):** a exibição do mapa
  real da spec 008 MAY usar um pacote de mapa **gratuito e de licença livre**, justificado no
  plano. **Exceção (emenda 1.4.0):** o app MAY usar um pacote gratuito e de licença livre para
  salvar ou compartilhar arquivos baixados (comprovante e nota da spec 018), justificado no plano.
  **Exceção (emenda 1.7.0):** o app MAY usar um pacote gratuito e de licença livre de
  **localização** (GPS do celular, só no Painel do entregador, spec 028, com permissão e só durante
  as entregas) e um para **abrir o app de navegação** do celular, justificados no plano.
  **Exceção (emenda 1.7.1):** o app MAY usar o pacote oficial **`http`** do Dart (licença BSD)
  no `HttpApiClient`, para falar com o servidor em Android, iOS e web.
  **Exceção (emenda 2.1.0):** o app MAY usar o pacote **`image_picker`** (foto de perfil da
  galeria ou da câmera, spec 005) e o **`flutter_secure_storage`** (guardar o lembrete da conta
  lembrada no cofre do sistema, só no celular nativo; na web vale o cookie `HttpOnly`), ambos
  gratuitos e de licença livre, justificados no plano da 005. **Emenda 2.1.1:** o
  `flutter_secure_storage` MAY guardar também o **histórico de buscas** do aparelho (spec 031,
  últimas 5, só no celular nativo; na web fica só em memória).
  **Exceção (emenda 2.3.0):** o app MAY usar o pacote **`audioplayers`** (MIT, gratuito) para os
  sons da spec 012, só em `lib/app/sound/` e atrás da porta `AppSounds` do Design System (o DS e as
  cenas não importam o pacote). O `flutter_secure_storage` MAY guardar também a preferência "Sons do
  app" no celular nativo (na web, `localStorage`). Os arquivos de som ficam em `assets/sounds/`, com
  catálogo em `docs/ASSETS.md`.
  No servidor, apenas o necessário para HTTP (shelf), Postgres, hash de senha, a consulta aos
  serviços gratuitos de mapa e de CEP, a geração dos arquivos de comprovante e nota (PDF e
  XML, emenda 1.4.0) e a matriz do **QR Code do Pix** (pacote `qr`, emenda 2.2.0, spec 015; o
  app só desenha a matriz), com justificativa no plano.
- Animações e imagens MUST ficar em local separado e identificado (ex.: `assets/animations/`,
  com catálogo em `docs/ASSETS.md`) para poderem ser substituídas sem alterar código de cena.
- Estado com `ChangeNotifier`; ícones do Material.
- O código MUST deixar explícito o padrão de projeto aplicado; padrões novos são registrados
  em `docs/ARQUITETURA.md`.

## Restrições Técnicas e de Dados

- **Stack:** Flutter ≥ 3.27, Dart ≥ 3.6, `flutter_lints`; servidor Dart (shelf) + Postgres
  executado localmente (instalado ou em versão portátil, sem administrador); ~~via Docker
  Compose~~ → Docker Compose é **opcional**, só sugerido no README (emenda 1.7.1).
- **Idioma:** documentação e textos de interface em português; identificadores de código em
  inglês.
- **Dados de demonstração:** endereços, loja e entregadores simulados em **Palmas-TO**, com a
  loja na **Praça dos Girassóis**. Toda conta, produto ou cenário de demonstração MUST estar
  listado na documentação.
- **Login:** aceita e-mail **ou** nome de usuário + senha; ao menos um usuário de demonstração
  pronto para cada forma, documentado no README.
- **Moeda (OBRIGATÓRIO):** todos os valores monetários MUST ser em **real (R$)**, com 2 casas
  decimais, exibidos no padrão brasileiro (ex.: R$ 12,50), no app, na API, no seed e na
  documentação. Nenhum outro símbolo ou moeda MAY aparecer (substitui o dólar herdado do Figma).
- **Tamanhos:** produtos mantêm os tamanhos padrão (P/M/G), cada um com seu volume em ml e seu
  preço; o usuário alterna entre eles.
- **Estado global:** apenas nos stores observáveis (`CartStore`, `FavoritesStore`,
  `ThemeController`...) e no composition root `AppDependencies.instance`.

## Fluxo de Trabalho e Portões de Qualidade

- Features são desenvolvidas pelo fluxo Spec Kit: `/speckit-specify` → (`/speckit-clarify`) →
  `/speckit-plan` → `/speckit-tasks` → (`/speckit-analyze`) → `/speckit-implement`.
- Uma feature só está pronta quando:
  1. `flutter analyze` não tem avisos e `flutter test` está verde (app e pacotes);
  2. os testes do servidor estão verdes;
  3. `docs/API.md`, `docs/SIMULACOES.md`, `docs/ASSETS.md`, `docs/ARQUITETURA.md`,
     `docs/DESIGN_SYSTEM.md` e o README estão atualizados conforme o que mudou;
  4. componentes novos aparecem no Sample App.
- O plano de cada feature MUST passar pelo "Constitution Check" e justificar por escrito
  qualquer exceção.
- (1.5.0) **Portão de segurança de texto:** o plano de toda feature com entrada de texto MUST
  listar cada campo de texto (e cada texto vindo de serviço externo), dizer como ele cumpre o
  princípio VIII (validação no servidor, consulta parametrizada, codificação na saída) e quais
  testes maliciosos entram na esteira. Sem essa lista, o plano não passa no "Constitution
  Check". Sem exceção possível.
- (1.6.0) **Portão de acesso:** o plano de toda feature com rota restrita MUST listar cada rota,
  o papel exigido, o que vai para o registro de ações e os testes de acesso negado. Sem essa
  lista, o plano não passa no "Constitution Check".

## Governance

- O **README.md é a fonte de verdade** do projeto. Quando um pedido ou documento divergir dele,
  o agente MUST apontar a divergência e perguntar antes de agir; dúvidas ou decisões
  importantes também MUST ser perguntadas, nunca decididas sozinho.
- Toda decisão que mude o projeto MUST ser refletida no README na mesma entrega.
- Esta constitution prevalece sobre preferências individuais e sobre os demais documentos de
  processo; exceções exigem justificativa no plano da feature.
- **Emendas:** propostas por escrito, aprovadas pelo dono do repositório e registradas com
  data e versão.
- **Versionamento semântico:** MAJOR quando remove ou redefine um princípio; MINOR quando
  adiciona um princípio/seção ou expande materialmente uma regra; PATCH para ajustes de texto.
- **Revisão de conformidade:** todo plano (`/speckit-plan`) e toda análise (`/speckit-analyze`)
  MUST verificar esta constitution.

**Version**: 2.3.0 | **Ratified**: 2026-11-27 | **Last Amended**: 2026-12-04
