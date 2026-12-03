# Feature Specification: Painel de ADM — Base (Acesso, Início e Auditoria)

**Feature Branch**: `024-adm-base` (sem branch git; diretório `specs/024-adm-base`)

**Created**: 2026-12-02

**Status**: Draft

**Onda**: 7 (ADM) — ver [ONDAS.md](../ONDAS.md)

**Padrão visual**: prévia 04 não mostra estas telas: usar os tokens e componentes do DS no mesmo estilo — ver [ONDAS.md](../ONDAS.md), regra 8

**Input**: User description: "Painel de ADM, semelhante ao sistema de user comum, mas sem as
funções do user, apenas as que o ADM precisa usar. Painel de início com os valores de vendas
diárias, número de pedidos, pedidos em aberto e um para análises humanas necessárias, sendo
possível pressionar e abrir direto dos índices; ele deve listar as funções: cadastro de cardápio,
listagem de usuários, editar avaliações, promoções, avaliar a necessidade de revisão, configurar
taxas, status do servidor e dashboard de lucros."

## Clarifications

### Session 2026-12-02 (antes da escrita da spec)

- Q: Como dividir o painel de ADM? → A: **Base + 3 specs por tema.** Esta (**024**) tem o acesso
  por papel, o painel de início com os índices, o menu e o registro de auditoria. As telas ficam
  em: **025 Operação** (cardápio, promoções e cupons, taxas, revisão de divergências), **026
  Pessoas** (usuários e avaliações) e **027 Monitoramento** (status do servidor e dashboard).
- O painel de ADM que a 016 deixou "a definir" (FR-028 e fora do escopo) passa a ser definido
  por estas quatro specs.

### Session 2026-12-02 (clarify)

- Q: Quais métodos rápidos de entrada ficam proibidos para a conta ADM? → A: **Todos**: ADM só
  entra com usuário ou e-mail **+ senha**, sempre. Sem Google/Apple, sem "Entrar" direto pela
  tela de boas-vindas e sem ser lembrada no aparelho; sair do app encerra a sessão de ADM. O
  login mostra "Contas ADM entram só com senha.".
- Q: E a conta criada pelo Google/Apple (sem senha) que recebe o papel de ADM (026)? → A: **Cria
  a senha no primeiro login**: ao virar ADM, o servidor envia o código de recuperação da 005 para
  o e-mail da conta; ao tentar entrar pelo Google/Apple, ela vê "Contas ADM entram só com senha.
  Enviamos um código para você criar a sua." e define a senha pelo fluxo da 005.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Entrar como ADM (Priority: P1)

Uma conta com o papel **ADM** entra pelo mesmo login do app (005). Em vez da Home de cliente, o
app abre o **Painel de ADM**, sem as funções de cliente (carrinho, pedidos, favoritos, cupons).

**Why this priority**: sem o acesso separado por papel, nenhuma outra tela de ADM existe.

**Independent Test**: entrar com a conta de demonstração `admin` e cair no Painel de ADM; entrar
com o cliente de demonstração e cair na Home; chamar uma rota de ADM com a sessão do cliente e
receber "acesso negado".

**Acceptance Scenarios**:

1. **Given** uma conta ADM, **When** ela entra (login, senha ou boas-vindas), **Then** o app abre
   o Painel de ADM, com o tema do app e a marca "ADM" na barra superior.
2. **Given** a conta ADM logada, **When** ela procura carrinho, favoritos, cupons ou pedidos de
   cliente, **Then** essas funções não aparecem.
3. **Given** uma sessão de cliente, **When** ela chama qualquer função de ADM (mesmo direto no
   servidor), **Then** o servidor recusa com "acesso negado" e registra a tentativa.
4. **Given** uma conta que perdeu o papel ADM (026), **When** ela faz a próxima chamada, **Then**
   a sessão de ADM é encerrada e ela volta ao login.
5. **Given** uma conta ADM, **When** ela tenta entrar por "Continuar com Google" ou "Continuar com
   Apple", **Then** o servidor recusa e o app mostra "Contas ADM entram só com senha.".
6. **Given** uma conta ADM que já entrou no aparelho, **When** o app abre de novo, **Then** ele vai
   ao login completo (sem tela de boas-vindas, sem "Entrar" direto) e pede usuário ou e-mail e
   senha.
7. **Given** uma conta ADM sem senha (criada pelo Google/Apple), **When** ela tenta entrar,
   **Then** vê "Contas ADM entram só com senha. Enviamos um código para você criar a sua." e cria a
   senha pelo fluxo de recuperação da 005.

---

### User Story 2 - Painel de início com os índices (Priority: P1)

O início mostra quatro índices do dia: **vendas do dia** (R$), **número de pedidos do dia**,
**pedidos em aberto** e **análises humanas necessárias**. Tocar num índice abre a lista
correspondente. Abaixo, o menu com as funções.

**Why this priority**: é a visão rápida pedida pelo usuário e a porta de entrada das telas.

**Independent Test**: com o seed de demonstração, conferir os quatro números contra os pedidos
do dia; tocar em "Análises humanas" e chegar à fila da 025; tocar em "Pedidos em aberto" e ver a
lista.

**Acceptance Scenarios**:

1. **Given** o painel, **When** ele abre, **Then** mostra os quatro índices do dia (fuso de
   Palmas-TO), com a hora da última atualização, e se atualiza sozinho a cada 30 segundos.
2. **Given** o índice "Vendas do dia", **When** o ADM toca, **Then** abre o dashboard (027) já no
   período "Hoje".
3. **Given** "Pedidos do dia" ou "Pedidos em aberto", **When** o ADM toca, **Then** abre a lista
   de pedidos com o filtro certo; cada pedido abre um detalhe só de leitura (itens com a
   personalização, valores, etapa, pagamento sem dados de cartão, entrega e histórico de etapas).
4. **Given** "Análises humanas necessárias" com número maior que zero, **When** o ADM toca,
   **Then** abre a fila de revisão da 025, na ordem de prioridade da 016.
5. **Given** o menu, **When** o ADM olha, **Then** vê: Cardápio, Promoções e cupons, Taxas,
   Revisões, Usuários, **Entregadores** (026), **Chats** (029), Avaliações, Status do servidor, Dashboard e
   Registro de ações (cada um
   aparece quando a spec dele estiver implementada).

---

### User Story 3 - Registro de ações (auditoria) (Priority: P2)

Toda ação de ADM que muda algo fica registrada: quem, quando, o quê e o antes/depois. O ADM vê o
registro numa tela própria, com filtros.

**Why this priority**: o ADM mexe em contas, preços e dinheiro; o registro protege a loja e os
clientes (princípio VIII e LGPD, 021).

**Independent Test**: suspender uma conta (026) e mudar a taxa de entrega (025); abrir o Registro
de ações e ver as duas entradas com o ADM, a hora, o antes e o depois.

**Acceptance Scenarios**:

1. **Given** qualquer ação de ADM que muda dados, **When** ela é concluída, **Then** o servidor
   registra ADM, data e hora, tipo de ação, alvo e valores antes/depois (sem senhas, tokens nem
   dados de cartão).
2. **Given** o Registro de ações, **When** o ADM filtra por período, ADM ou tipo, **Then** vê as
   entradas da mais nova para a mais antiga, 20 por vez.
3. **Given** uma entrada do registro, **When** qualquer ADM tenta mudar ou apagar, **Then** não
   há como: o registro só aceita acréscimos.

### Edge Cases

- Conta ADM excluída ou suspensa (026, 021): as entradas antigas do registro continuam, com o
  nome de usuário guardado no momento da ação.
- Último ADM: o sistema MUST sempre ter ao menos um ADM ativo (regra aplicada na 026).
- Conta lembrada no aparelho como cliente que vira ADM: o aparelho a esquece no próximo acesso e
  abre o login completo.
- Sem internet ou servidor fora do ar: valem as inter telas da 004; os índices mantêm o último
  valor com "Atualizado às HH:MM".
- Virada do dia: os índices "do dia" zeram à meia-noite de Palmas-TO.
- Sessão de ADM esquecida aberta: expira como a do cliente (005), e ações sensíveis da 026 pedem
  a senha de novo.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Toda conta MUST ter um **papel**: cliente (padrão), ADM ou **entregador** (028,
  2026-12-02). O papel MUST ser
  verificado **pelo servidor em toda chamada** de ADM; o app só esconde o que o papel não usa.
- **FR-002**: Uma conta ADM MUST entrar pelo login da 005 e ir ao Painel de ADM, sem as funções
  de cliente (carrinho, pedido, favoritos, cupons, avaliações, notificações de cliente).
- **FR-002a** (clarify 2026-12-02): A conta ADM MUST entrar **só com usuário ou e-mail + senha**.
  O servidor MUST recusar para ela login por Google/Apple (005, FR-006) e a entrada direta pela
  tela de boas-vindas (005, FR-017); o app MUST NOT lembrar conta ADM no aparelho (005, FR-019) e
  MUST mostrar no login o aviso "Contas ADM entram só com senha.". Sair do app MUST encerrar a
  sessão de ADM no servidor.
- **FR-002b** (clarify 2026-12-02): Conta sem senha (Google/Apple) que recebe o papel de ADM
  (026) MUST receber o código de recuperação da 005 no e-mail para criar a senha; até lá, ela não
  entra como ADM.
- **FR-003**: O painel de início MUST mostrar, do dia (fuso de Palmas-TO): vendas em R$ (valor
  pago dos pedidos aprovados, menos reembolsos), número de pedidos aprovados, pedidos em aberto
  (aprovados ainda não concluídos nem cancelados) e análises humanas pendentes (016, FR-028).
  Cada índice MUST ser tocável e levar à tela correspondente.
- **FR-004**: O painel MUST ter a lista de pedidos (filtros: do dia, em aberto, por etapa) e o
  detalhe só de leitura de cada pedido. (028) Nos pedidos de entrega em "Aguardando entregador" ou em
  viagem, o ADM MUST poder **designar** e **redesignar** o entregador (no máximo 3 entregas por
  entregador, só entregadores ativos), e o detalhe MUST mostrar o entregador, as marcações e as
  tentativas. Avançar etapas pelo ADM fica **fora do escopo** (segue a
  operação de demonstração da 002 e da 016).
- **FR-005**: O painel MUST listar as funções das specs 025, 026 e 027 e o Registro de ações.
- **FR-006**: O servidor MUST registrar toda ação de ADM que muda dados (FR-001 da US3), num
  registro **só de acréscimo**, e o app MUST mostrá-lo com filtros.
- **FR-007**: Tentativas de acesso negado a funções de ADM MUST ser registradas (conta, rota,
  data e hora), sem expor detalhes ao chamador.
- **FR-008**: Ações sensíveis (dar ou tirar papel de ADM, suspender ou reativar conta, colocar
  ou tirar de análise (030), mudar taxas) MUST pedir a **senha do ADM de novo** antes de concluir.
- **FR-009**: O seed (002) MUST trazer ao menos uma conta ADM de demonstração (`admin`),
  documentada no README, e pedidos do dia suficientes para os índices.
- **FR-010**: O ADM MUST ver só os dados pessoais necessários para a tarefa (LGPD, 021): nunca
  senha, hash, tokens, número de cartão nem código de segurança.
- **FR-011**: Loading e erros MUST seguir a 004; o Painel de ADM segue o Design System (tokens,
  componentes por Factory, temas claro e escuro).
- **FR-012** (segurança de texto — **verificar no `/speckit-plan`**, portão da constitution
  1.5.0): filtros e buscas do registro e das listas de pedidos MUST ser validados no servidor e
  usados só em consultas parametrizadas; textos guardados no registro (antes/depois) MUST ser
  exibidos sempre como texto. O plano MUST listar os testes com textos maliciosos (009).

### Key Entities

- **Papel da conta**: cliente, ADM ou entregador (028).
- **Entrada do registro de ações**: ADM (identificador e nome de usuário no momento), data e
  hora, tipo de ação, alvo (conta, produto, cupom, taxa, pedido, avaliação), antes, depois.
- **Tentativa negada**: conta, função pedida, data e hora.
- **Índices do dia**: vendas (R$), pedidos, em aberto, análises pendentes, hora do cálculo.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: 0 funções de ADM executadas por sessão de cliente em teste (100% recusadas e
  registradas).
- **SC-002**: Os quatro índices batem com a contagem direta dos pedidos do dia em 100% dos
  testes.
- **SC-003**: De qualquer índice até a lista correspondente em 1 toque.
- **SC-004**: 100% das ações de ADM que mudam dados aparecem no registro, e 0 entradas podem ser
  alteradas ou apagadas.
- **SC-005**: 0 entradas de conta ADM por Google/Apple, por "Entrar" direto ou por conta lembrada
  em teste; 100% pelo login com senha.

## Assumptions

- Depende da 005 (login e sessão), da 021 (LGPD e exclusão), das specs de pedido (007, 016, 017)
  e da 004 (erros); as telas do menu vêm da 025, da 026 e da 027.
- O ADM usa o mesmo app (mesmo login); um app separado de ADM fica fora do escopo.
- App do entregador, chat e avanço de etapas pelo ADM continuam **fora do escopo**.
- Novas contas ADM só nascem pela 026 (uma conta cliente recebe o papel) ou pelo seed.
