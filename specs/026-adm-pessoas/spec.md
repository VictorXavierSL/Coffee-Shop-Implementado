# Feature Specification: Painel de ADM — Pessoas (Usuários e Avaliações)

**Feature Branch**: `026-adm-pessoas` (sem branch git; diretório `specs/026-adm-pessoas`)

**Created**: 2026-12-02

**Status**: Draft

**Onda**: 7 (ADM) — ver [ONDAS.md](../ONDAS.md)

**Padrão visual**: prévia 04 não mostra estas telas: usar os tokens e componentes do DS no mesmo estilo — ver [ONDAS.md](../ONDAS.md), regra 8

**Input**: User description: "Listagem de usuários: local para prestar suporte às contas, como
recuperar senhas, suspender conta (anexado um motivo que exibe para o usuário) e reativar conta;
também para definir contas como conta ADM para acessar o módulo de ADM. Tela de editar
avaliações: local para bloquear avaliações, excluir, definir como amostra."

## Clarifications

### Session 2026-12-02 (antes da escrita da spec)

- Q: O que é "definir como amostra"? → A: **Destacar a avaliação**: ela fica fixada no topo da
  lista do café como "Em destaque". Além disso, o ADM pode **bloquear** (some para o público, fica
  guardada e pode voltar) e **excluir**.

### Session 2026-12-02 (028, painel do entregador)

- Q: Como o ADM define e gerencia entregadores? → A: Pelo papel **entregador** (como o de ADM) e
  por uma lista **Entregadores** separada, semelhante à de usuários (US6).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Encontrar uma conta e dar suporte (Priority: P1)

O ADM busca contas por nome, nome de usuário ou e-mail, filtra por situação (ativa, suspensa,
bloqueada por tentativas, ADM) e abre a ficha da conta, com os dados mínimos para o suporte.

**Why this priority**: é a base de todas as ações de suporte.

**Independent Test**: buscar o cliente de demonstração pelo e-mail, abrir a ficha e conferir
nome, usuário, e-mail, data de criação, situação, papel, número de pedidos e o último acesso, sem
senha, cartão nem endereço completo.

**Acceptance Scenarios**:

1. **Given** a lista de usuários, **When** o ADM busca, **Then** vê os resultados 20 por vez, com
   nome, usuário, situação e papel.
2. **Given** a ficha de uma conta, **When** abre, **Then** vê só os dados de suporte (FR-002) e o
   histórico de ações de ADM sobre ela (024).
3. **Given** uma conta bloqueada por tentativas erradas (005), **When** o ADM toca em
   "Desbloquear", **Then** a conta pode tentar entrar de novo.

---

### User Story 2 - Recuperar a senha de um cliente (Priority: P1)

O ADM dispara a **recuperação de senha** da 005 para o cliente. O ADM nunca vê nem define a
senha.

**Why this priority**: é o pedido de suporte mais comum.

**Independent Test**: na ficha do cliente de demonstração, tocar em "Enviar recuperação de
senha"; ver o código chegar na caixa de entrada de demonstração (005) e trocar a senha pelo app
do cliente.

**Acceptance Scenarios**:

1. **Given** a ficha, **When** o ADM toca em "Enviar recuperação de senha", **Then** o servidor
   envia o código de 6 dígitos pelo mesmo fluxo da 005 (simulado) e mostra "Código enviado para
   o e-mail da conta.".
2. **Given** uma conta Google ou Apple sem senha, **When** o ADM abre a ficha, **Then** o botão não
   aparece e há a explicação "Conta entra pelo Google/Apple.".
3. **Given** o envio, **When** o ADM olha a tela, **Then** o código **não** aparece para ele.

---

### User Story 3 - Suspender e reativar uma conta (Priority: P1)

O ADM suspende uma conta com um **motivo**, que o cliente vê ao tentar entrar. Depois, pode
reativar.

**Why this priority**: pedido explícito do usuário; protege a loja de abusos.

**Independent Test**: suspender o cliente de demonstração com o motivo "Uso indevido de cupons",
tentar entrar com ele e ver o motivo; reativar e entrar normalmente.

**Acceptance Scenarios**:

1. **Given** a ficha, **When** o ADM toca em "Suspender", escreve o motivo (obrigatório, até 250
   caracteres) e confirma a senha, **Then** as sessões da conta são encerradas e ela não entra
   mais.
2. **Given** a conta suspensa, **When** o cliente tenta entrar, **Then** vê a inter tela **perfil
   bloqueado** da 030 (café triste atrás das grades) com "Motivo: <motivo>." (~~mensagem simples no
   login~~, 2026-12-02) (o motivo aparece só para o dono da conta, depois
   de usuário e senha corretos; para senha errada vale a mensagem genérica da 005).
3. **Given** a conta com **pedido em andamento**, **When** o ADM tenta suspender, **Then** vê
   "Esta conta tem um pedido em andamento. Espere a conclusão ou o cancelamento." e nada muda.
4. **Given** uma conta suspensa, **When** o ADM toca em "Reativar" e confirma a senha, **Then** ela
   volta a entrar normalmente.
5. **Given** o próprio ADM ou outra conta ADM, **When** se tenta suspender, **Then** não é
   possível sem antes tirar o papel de ADM (US4).

---

### User Story 4 - Dar ou tirar o papel de ADM (Priority: P2)

O ADM transforma uma conta em conta ADM (acessa o módulo de ADM, sem funções de cliente, 024) ou
devolve uma conta ADM ao papel de cliente.

**Why this priority**: é como a loja ganha novos ADM sem mexer no banco.

**Independent Test**: dar o papel de ADM a uma conta de demonstração, entrar com ela e cair no
Painel de ADM; tirar o papel e entrar de novo na Home de cliente.

**Acceptance Scenarios**:

1. **Given** uma conta cliente sem pedido em andamento, **When** o ADM toca em "Tornar ADM" e
   confirma a senha, **Then** a conta vira ADM e as sessões dela são encerradas.
2. **Given** uma conta ADM, **When** o ADM toca em "Remover ADM" e confirma, **Then** ela volta a
   ser cliente.
3. **Given** uma conta Google/Apple sem senha, **When** ela vira ADM, **Then** o servidor envia
   o código de recuperação da 005 para ela criar a senha (024, FR-002b), e o ADM vê "Código para
   criar a senha enviado.".
4. **Given** que só resta **um ADM ativo**, **When** alguém tenta remover o papel dele (ou ele
   mesmo), **Then** o sistema recusa: "O sistema precisa de ao menos um ADM.".

---

### User Story 5 - Moderar avaliações (Priority: P2)

O ADM vê todas as avaliações (de café e de experiência do pedido, 019) e pode **bloquear**,
**desbloquear**, **excluir** e **destacar**.

**Why this priority**: mantém as avaliações públicas úteis e respeitosas.

**Independent Test**: bloquear um comentário de demonstração e ver que ele some da página do café
e sai da média; desbloquear e ver que volta; destacar outro e vê-lo no topo com "Em destaque".

**Acceptance Scenarios**:

1. **Given** a tela de avaliações, **When** abre, **Then** lista as avaliações da mais nova para a
   mais antiga, com filtros: café, nota, com comentário, bloqueadas, destacadas e "do pedido".
2. **Given** uma avaliação de café, **When** o ADM a **bloqueia** com um motivo interno, **Then**
   ela some para o público e sai da média e do total; o autor vê, na própria avaliação, "Oculta
   pela moderação" e pode editá-la (019), o que a manda de volta para análise (continua
   bloqueada até o ADM desbloquear).
3. **Given** uma avaliação bloqueada, **When** o ADM **desbloqueia**, **Then** ela volta ao
   público, à média e ao total.
4. **Given** uma avaliação, **When** o ADM a **exclui** (com confirmação), **Then** ela é apagada
   de vez e o cliente pode avaliar aquele café de novo.
5. **Given** uma avaliação de café visível, **When** o ADM a **destaca**, **Then** ela aparece no
   topo da lista do café com "Em destaque"; cada café tem **no máximo 1** destaque (destacar outra
   troca a atual).
6. **Given** uma avaliação de **experiência do pedido** (019, só para a loja), **When** o ADM a vê,
   **Then** pode lê-la e excluí-la; ela nunca é pública, então não há bloquear nem destacar.

### User Story 6 - Entregadores (Priority: P2)

O ADM tem uma lista **Entregadores**, separada da de usuários, para dar ou tirar o papel de
entregador, dar suporte e acompanhar as entregas de cada um.

**Why this priority**: sem o papel de entregador, o Painel do entregador (028) não tem quem use.

**Independent Test**: dar o papel de entregador a uma conta de demonstração, vê-la na lista
Entregadores, entrar com ela no celular e cair no Painel do entregador; tentar suspendê-la com
uma entrega em andamento e ver a recusa.

**Acceptance Scenarios**:

1. **Given** a ficha de uma conta cliente sem pedido em andamento, **When** o ADM toca em "Tornar
   entregador" e confirma a senha, **Then** a conta vira entregadora, as sessões dela são
   encerradas e ela aparece na lista Entregadores (conta sem senha recebe o código para criar a
   senha, como na US4).
2. **Given** a lista Entregadores, **When** abre, **Then** mostra nome, usuário, situação (ativo,
   suspenso), entregas em andamento (0 a 3), entregas concluídas no dia e "Cliente ausente" nos
   últimos 30 dias, com busca e filtros, 20 por vez.
3. **Given** a ficha de um entregador, **When** abre, **Then** tem as mesmas ações de suporte da
   US2 e US3 (recuperação de senha, desbloquear, suspender com motivo, reativar), a lista das
   entregas em andamento e o histórico (data, bairro, resultado).
4. **Given** um entregador com entregas em andamento, **When** o ADM tenta suspendê-lo ou tirar o
   papel, **Then** vê "Este entregador tem entregas em andamento. Passe-as para outro entregador
   antes." e nada muda.
5. **Given** um entregador, **When** o ADM toca em "Remover entregador" e confirma, **Then** a
   conta volta a ser cliente.

### Edge Cases

- Conta excluída pelo próprio cliente (021): não aparece mais na lista; as avaliações dela
  aparecem como "Cliente".
- Suspensão com reembolso disponível (017): o reembolso continua sendo processado; o motivo da
  suspensão não impede estornos já pedidos.
- Busca com caracteres especiais ou curingas (`%`, `_`): tratados como texto comum.
- Destaque de uma avaliação que depois é bloqueada ou excluída: o destaque sai junto.
- Avaliação com nota baixa: bloquear não pode ser usado só por ser negativa; a tela lembra a
  política "bloqueie só conteúdo ofensivo, falso ou com dados pessoais".

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: A lista de usuários MUST permitir busca por nome, nome de usuário e e-mail, e
  filtros por situação (ativa, suspensa, bloqueada por tentativas) e papel, 20 por vez.
- **FR-002**: A ficha MUST mostrar só: nome, nome de usuário, e-mail, provedor (e-mail, Google,
  Apple), data de criação, último acesso, situação, papel, número de pedidos e o histórico de
  ações de ADM sobre a conta. MUST NOT mostrar senha, hash, tokens, cartões, endereços completos
  nem foto em tamanho grande (LGPD, 021).
- **FR-003**: "Enviar recuperação de senha" MUST usar o fluxo da 005 (FR-020 a FR-023), sem o ADM
  ver o código; "Desbloquear" MUST zerar o bloqueio por tentativas da 005 (FR-011).
- **FR-004**: Suspender MUST exigir motivo (1 a 250 caracteres) e a senha do ADM, encerrar as
  sessões da conta e ser recusado com pedido em andamento ou em conta ADM.
- **FR-005**: O login da 005 MUST mostrar o motivo da suspensão só depois de credenciais
  corretas, na inter tela **perfil bloqueado** da 030; com credenciais erradas, a mensagem
  genérica continua.
- **FR-005a** (030): A ficha MUST ter "Colocar em análise" e "Encerrar análise" (regras da 030,
  FR-006); a lista de usuários e a de entregadores MUST filtrar também por "Em análise".
- **FR-006**: "Tornar ADM" e "Remover ADM" MUST pedir a senha do ADM, encerrar as sessões da
  conta alvo e manter sempre ao menos **um ADM ativo**.
- **FR-007**: Avaliações de café MUST poder ser bloqueadas (com motivo interno), desbloqueadas,
  excluídas e destacadas (no máximo 1 por café); bloqueadas MUST NOT contar na média nem no total
  (006). Avaliações de experiência do pedido MUST poder ser lidas e excluídas.
- **FR-007a** (028): A lista **Entregadores** MUST ser separada da lista de usuários, com "Tornar
  entregador" e "Remover entregador" (senha do ADM de novo, sessões encerradas), as ações de
  suporte da FR-003 e FR-004, e recusar suspensão ou remoção com entregas em andamento. Um
  entregador MUST NOT ser ADM ao mesmo tempo.
- **FR-008**: Toda ação desta spec MUST ser registrada na auditoria da 024.
- **FR-009**: Loading e erros MUST seguir a 004 (catálogo ajustado).
- **FR-010** (segurança de texto — **verificar no `/speckit-plan`**, portão da constitution
  1.5.0): busca, motivo de suspensão e motivo de bloqueio são texto vindo de fora e MUST ser
  validados no servidor, usados só em consultas parametrizadas (curingas como texto comum) e
  exibidos sempre como texto (o motivo de suspensão aparece para o cliente no login). O plano MUST
  listar os testes com textos maliciosos (009).

### Key Entities

- **Situação da conta** (amplia a 005): ativa, suspensa (motivo, ADM, data), bloqueada por
  tentativas.
- **Moderação da avaliação** (amplia a 019): situação (visível, bloqueada, destacada), motivo
  interno, ADM, data.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: 100% das contas suspensas ficam sem acesso em até 10 segundos, e o motivo aparece
  ao dono da conta em 100% das tentativas de login com credenciais corretas.
- **SC-002**: 0 casos em que o ADM vê senha, código de recuperação ou dado de cartão.
- **SC-003**: 0 vezes o sistema fica sem ADM ativo.
- **SC-004**: Avaliações bloqueadas somem da página do café e da média em até 10 segundos.
- **SC-005**: Suporte típico (achar a conta e enviar a recuperação) em no máximo 4 toques.

## Assumptions

- Depende da 024 (acesso e auditoria), da 005 (contas, login, recuperação e bloqueio), da 006 e
  da 019 (avaliações), da 016 e da 017 (pedido em andamento e reembolso) e da 021 (LGPD).
- O "Fale com a loja" é só texto; canal de contato real fica fora do escopo.
- Excluir a conta de um cliente pelo ADM fica **fora do escopo** (é direito do titular, 021).
