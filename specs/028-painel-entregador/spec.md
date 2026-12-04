# Feature Specification: Painel do Entregador (Só no Celular)

**Feature Branch**: `028-painel-entregador` (sem branch git; diretório `specs/028-painel-entregador`)

**Created**: 2026-12-02

**Status**: Draft

**Onda**: 7 (ADM, depois da 024–027) — ver [ONDAS.md](../ONDAS.md)

**Padrão visual**: prévia 04 não mostra estas telas: usar os tokens e componentes do DS no mesmo estilo — ver [ONDAS.md](../ONDAS.md), regra 8

**Input**: User description: "Painel do Motoqueiro (exclusivo para mobile): um painel com a
entrega, onde mostra o endereço do cliente e o mapa guia ele até o local. Ao chegar, o sistema
mostra as opções para a entrega: Recusado, Cliente ausente e Cliente recebeu. O ADM pode designar
uma entrega, mas o motorista/entregador pode selecionar um pedido que já esteja disponível e
seguir viagem. Adequar a spec do ADM para poder definir perfis de Motorista, para ter acesso a
esse perfil, bem como um local separado para motoristas, semelhante à listagem de usuários
comuns."

## Clarifications

### Session 2026-12-02 (antes da escrita da spec)

- Q: Quais opções o entregador tem ao chegar? → A: **Cliente recebeu**, **Cliente ausente** e
  **Recusado**. ~~"Não entregue"~~ e ~~"Cliente não atendeu"~~ (016) passam a ser **"Cliente
  ausente"**, porque significam a mesma coisa.
- Q: "Cliente ausente" cancela o pedido na hora? → A: **Não.** O pedido vai para a **revisão
  humana**, mas o fluxo não quebra: o entregador pode **tentar de novo mais tarde** (protege
  contra toque acidental). O **ADM dá a palavra final** e tem o maior peso. Se o cliente já tinha
  tocado em "Recebi meu café", é uma **divergência** (prioridade 1 da fila).
- Q: Como o mapa guia o entregador? → A: **GPS real do celular**, com permissão, trajeto pelas ruas
  até o cliente e "Abrir no app de navegação". O cliente (008) passa a ver a **posição real** do
  entregador; a posição simulada vira plano B. Exige exceção no princípio X (constitution
  1.7.0).
- Q: Como o entregador entra e quantas entregas leva? → A: **Só com senha** (como o ADM, sem
  Google/Apple, "Entrar" direto ou conta lembrada) e **até 3 entregas** na mesma viagem,
  entregando uma de cada vez.
- Q: Em que onda entra? → A: **Onda 7**, depois das specs de ADM (024–027).

### Session 2026-12-04 (plan da onda 7, respostas do dono)

- Q: O painel abre só no celular? → A: **Também no navegador**, para a demonstração no computador. No
  navegador, o painel usa a **posição simulada** da 008 (plano B) e mostra o selo "Posição simulada";
  o GPS real fica no celular. Ajusta a FR-002 e a edge case do aparelho.
- Q: A Política de Privacidade cita a localização (FR-012)? → A: **Política 3.0**, com o aceite das
  contas de demonstração no seed (como a 2.0); as outras contas aceitam de novo no próximo login.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Pegar entregas disponíveis e sair (Priority: P1)

O entregador entra no app pelo celular e vê o **Painel do entregador**: a aba **Disponíveis**,
com os pedidos prontos esperando entregador, e a aba **Minhas entregas**. Ele pega até 3 pedidos
e toca em "Iniciar viagem".

**Why this priority**: sem pegar o pedido, nada sai da loja; é o começo do fluxo.

**Independent Test**: com a conta de demonstração `entregador`, ver dois pedidos em
"Aguardando entregador", pegar os dois, iniciar a viagem e ver, no app do cliente, cada pedido
passar para "Saiu para entrega".

**Acceptance Scenarios**:

1. **Given** pedidos de entrega na etapa "Aguardando entregador" (016), **When** o entregador
   abre "Disponíveis", **Then** vê cada um com bairro, distância da loja, número de itens e há
   quanto tempo está pronto (sem nome nem endereço completo do cliente).
2. **Given** um pedido disponível, **When** o entregador toca em "Pegar entrega", **Then** o
   pedido vai para "Minhas entregas" e some de "Disponíveis" para os outros entregadores.
3. **Given** 3 entregas em "Minhas entregas" ainda não concluídas, **When** o entregador tenta
   pegar outra, **Then** vê "Você já tem 3 entregas. Conclua uma antes de pegar outra.".
4. **Given** entregas pegas, **When** o entregador toca em "Iniciar viagem", **Then** todas passam
   para "Saiu para entrega" (016) e o cliente recebe o aviso (020).
5. **Given** dois entregadores tocando em "Pegar entrega" no mesmo pedido, **When** isso acontece,
   **Then** só o primeiro leva; o segundo vê "Outro entregador já pegou este pedido.".
6. **Given** um pedido pego e ainda não iniciado, **When** o entregador toca em "Devolver",
   **Then** o pedido volta para "Disponíveis".

---

### User Story 2 - Ir até o cliente com o mapa (Priority: P1)

Em "Minhas entregas", o entregador escolhe a próxima entrega e vê o endereço completo, o nome do
cliente e o mapa com a posição dele (GPS) e o trajeto pelas ruas até o destino.

**Why this priority**: é o pedido central do usuário ("o mapa guia ele até o local").

**Independent Test**: com a localização do aparelho ligada, abrir uma entrega, ver o próprio ponto
no mapa e o trajeto até o cliente; tocar em "Abrir no app de navegação"; no app do cliente, ver o
entregador se mexer no mapa (008).

**Acceptance Scenarios**:

1. **Given** uma entrega em andamento, **When** o entregador a abre, **Then** vê nome (primeiro nome)
   e endereço completo do cliente, com complemento e referência (014), os itens do pedido com a
   personalização (023) e a observação, e o mapa com a posição dele, o destino, o trajeto, a
   distância e o tempo estimado.
2. **Given** o mapa, **When** o entregador toca em "Abrir no app de navegação", **Then** o app de
   navegação do celular abre com o destino.
3. **Given** a primeira abertura, **When** o app pede a localização, **Then** explica "Usamos sua
   localização só durante as entregas, para guiar você e mostrar ao cliente onde o pedido está.";
   se o entregador negar, o mapa mostra só o trajeto loja → cliente e o cliente vê a posição
   simulada (plano B da 008).
4. **Given** várias entregas na viagem, **When** o entregador escolhe a próxima, **Then** o mapa
   guia até ela; as outras seguem "Saiu para entrega" para os clientes.
5. **Given** a entrega em andamento, **When** o entregador se move, **Then** a posição dele é
   enviada ao servidor a cada 10 segundos e o cliente a vê no mapa da 008.

---

### User Story 3 - Chegar e registrar o resultado (Priority: P1)

Ao chegar, o entregador toca em **"Cheguei"** e o sistema mostra as opções: **Cliente recebeu**,
**Cliente ausente** e **Recusado**, cada uma com confirmação.

**Why this priority**: é o lado do entregador na confirmação dupla da 016, que hoje só existe como
operação de demonstração.

**Independent Test**: tocar em "Cheguei" e ver, no app do cliente, a animação da motinha (016);
marcar "Cliente recebeu" e ver o pedido concluir junto com o "Recebi meu café" do cliente; em
outro pedido, marcar "Cliente ausente", ver a entrega em "Tentar de novo" e o pedido na fila de
revisão do ADM (025).

**Acceptance Scenarios**:

1. **Given** uma entrega em andamento, **When** o entregador toca em "Cheguei", **Then** o pedido
   passa para "Estamos na porta" (016) e aparecem as três opções.
2. **Given** as opções, **When** o entregador escolhe uma, **Then** aparece "Confirmar: <opção>?"
   com "Confirmar" e "Voltar", para evitar toque acidental.
3. **Given** "Cliente recebeu" confirmado, **When** é salvo, **Then** vale como a confirmação do
   entregador da 016 (FR-021 a FR-024) e a entrega sai de "Minhas entregas".
4. **Given** "Cliente ausente" confirmado, **When** é salvo, **Then** o pedido **não** é cancelado:
   entra na fila de revisão do ADM (025, grupo 2), a entrega fica em "Minhas entregas" com
   "Tentar de novo", e o cliente vê "O entregador não encontrou você no endereço. Ele vai tentar
   de novo em breve.".
5. **Given** uma entrega em "Tentar de novo", **When** o entregador toca nela e depois em
   "Cheguei", **Then** volta às três opções; "Cliente recebeu" conclui o pedido e o tira da fila.
6. **Given** "Cliente ausente" depois de o cliente ter tocado em "Recebi meu café", **When** é
   salvo, **Then** o pedido vai para a fila como **divergência** (prioridade 1) e o cliente
   continua vendo "Pedido entregue" (016, FR-025).
7. **Given** "Recusado" confirmado, **When** é salvo, **Then** vale a regra da 016 (FR-027 e
   FR-027a): pedido cancelado, reembolso pela regra da 017 e a mensagem ao cliente.
8. **Given** uma decisão do ADM sobre o pedido (025), **When** ela acontece, **Then** prevalece
   sobre a marcação do entregador, e a entrega sai de "Minhas entregas" do entregador.

---

### User Story 4 - Entrega designada pelo ADM (Priority: P2)

O ADM pode designar uma entrega para um entregador; ela aparece em "Minhas entregas" com o aviso
"Designada pelo ADM".

**Why this priority**: complementa o "pegar" quando ninguém pegou ou para distribuir melhor.

**Independent Test**: no painel de ADM, designar um pedido ao entregador de demonstração e ver o
pedido aparecer em "Minhas entregas" dele com o aviso.

**Acceptance Scenarios**:

1. **Given** um pedido em "Aguardando entregador", **When** o ADM o designa a um entregador ativo
   com menos de 3 entregas, **Then** ele aparece em "Minhas entregas" desse entregador com
   "Designada pelo ADM" e some de "Disponíveis".
2. **Given** um entregador com 3 entregas, **When** o ADM tenta designar outra, **Then** vê "Este
   entregador já tem 3 entregas.".
3. **Given** uma entrega designada e não iniciada, **When** o entregador toca em "Devolver",
   **Then** ela volta para "Disponíveis" e o ADM vê no histórico do pedido.
4. **Given** uma entrega em andamento, **When** o ADM a passa para outro entregador, **Then** ela
   sai da lista do primeiro (com aviso) e entra na do segundo.

### Edge Cases

- ~~Aparelho que não é celular: o painel não abre~~ → no navegador o painel abre com a posição
  simulada e o selo "Posição simulada" (dono, 2026-12-04).
- Pedido de **retirada na loja**: nunca aparece para entregadores.
- Cliente cancela (017) enquanto a entrega está pega e não iniciada: ela some da lista do
  entregador com aviso. Depois de "Saiu para entrega", o cancelamento já não é possível (017).
- Sem internet durante a viagem: o app guarda as marcações e envia quando a rede voltar, com a
  hora real da marcação; o mapa mostra o último trajeto carregado.
- GPS desligado no meio da viagem: o cliente passa a ver a posição simulada (plano B) e o
  entregador vê "Ligue a localização para ser guiado.".
- Entregador suspenso (026) com entregas: não é possível suspender com entregas em andamento; o
  ADM precisa passar as entregas para outro antes.
- Posição fora de Palmas-TO ou que "pula" quilômetros em segundos: o servidor ignora o ponto
  (proteção contra posição falsa) e mantém o anterior.
- "Cliente ausente" repetido: cada tentativa fica no histórico do pedido para o ADM.
- Prazos da 016: "Estamos na porta" por mais de 1 hora sem confirmação continua virando
  "entregue"; numa entrega em "Tentar de novo" o pedido volta para "Saiu para entrega" e o prazo
  só recomeça no próximo "Cheguei".

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: O sistema MUST ter o papel **entregador** (além de cliente e ADM, 024). A conta
  entregadora MUST entrar **só com usuário ou e-mail + senha**, como o ADM (024, FR-002a), e ir
  ao Painel do entregador, sem funções de cliente nem de ADM.
- **FR-002** (ajustada 2026-12-04): O painel MUST abrir no celular (Android e iOS, com GPS real) e
  no navegador (posição simulada da 008, com o selo "Posição simulada").
- **FR-003**: "Disponíveis" MUST listar os pedidos de entrega em "Aguardando entregador" sem dados
  pessoais (bairro, distância, itens, tempo de espera). "Pegar entrega" MUST ser atômico (um
  pedido, um entregador) e limitado a **3 entregas** por entregador.
- **FR-004**: "Iniciar viagem" MUST passar as entregas pegas para "Saiu para entrega" (016).
  "Devolver" MUST ser possível só antes de iniciar.
- **FR-005**: Na entrega em andamento, o painel MUST mostrar primeiro nome, endereço completo
  (com complemento e referência), itens com personalização e observação, e o mapa (serviço real
  da 008) com a posição do entregador, o destino, o trajeto pelas ruas, distância e tempo, e
  "Abrir no app de navegação".
- **FR-006**: Com permissão, o app MUST enviar a posição do entregador a cada **10 segundos**,
  **só enquanto houver entrega em andamento**; o servidor MUST validar cada ponto (dentro de
  Palmas-TO, velocidade possível) e o cliente MUST vê-la no mapa da 008. Sem permissão ou sem GPS,
  vale a posição simulada da 008 (plano B).
- **FR-007**: "Cheguei" MUST passar o pedido para "Estamos na porta" (016) e mostrar **Cliente
  recebeu**, **Cliente ausente** e **Recusado**, cada um com confirmação.
- **FR-008**: "Cliente recebeu" MUST valer como a confirmação do entregador da 016. "Recusado" MUST
  seguir a 016 (FR-027 e FR-027a).
- **FR-009**: "Cliente ausente" MUST mandar o pedido para a fila de revisão do ADM (025) sem
  cancelá-lo, permitir "Tentar de novo" ao entregador e mostrar ao cliente "O entregador não
  encontrou você no endereço. Ele vai tentar de novo em breve."; com o "Recebi meu café" do
  cliente já dado, MUST ser divergência (prioridade 1). Cancelamento e reembolso só por decisão do
  ADM (025), que prevalece.
- **FR-010**: O ADM MUST poder designar e redesignar entregas (024, lista de pedidos), respeitando
  o limite de 3 e só para entregadores ativos.
- **FR-011**: Depois de concluída ou cancelada a entrega, o entregador MUST deixar de ver o nome e
  o endereço do cliente; o histórico dele mostra só data, bairro e resultado (LGPD, 021).
- **FR-012**: O servidor MUST guardar o trajeto de posições de cada entrega por no máximo **24
  horas** depois da conclusão (para revisão do ADM) e depois apagá-lo; a Política de Privacidade
  (021) MUST citar a localização do entregador.
- **FR-013**: Sem internet, as marcações MUST ficar guardadas no aparelho e ser enviadas quando a
  rede voltar, com a hora real; o servidor aceita cada marcação uma vez só.
- **FR-014**: As operações de demonstração do entregador (016, FR-022) MUST continuar para testes;
  o seed (002) MUST trazer ao menos uma conta `entregador`.
- **FR-015**: O painel MUST seguir o Design System (tokens, Factory, temas claro e escuro), com
  botões grandes para uso na rua, e loading e erros da 004.
- **FR-016** (segurança — **verificar no `/speckit-plan`**, portões de segurança de texto 1.5.0 e
  de acesso 1.6.0): toda rota do entregador MUST exigir o papel entregador e só dar acesso às
  entregas dele; posições e marcações MUST ser validadas no servidor e gravadas só por consulta
  parametrizada; nomes e endereços exibidos sempre como texto. O plano MUST listar as rotas, os
  testes de acesso negado e os testes com dados maliciosos (009).

### Key Entities

- **Papel entregador** (amplia a 024): conta com acesso só ao Painel do entregador.
- **Entrega**: pedido, entregador, origem (pegou ou designada pelo ADM), situação (pega, em
  viagem, na porta, tentar de novo, concluída, devolvida, redesignada), tentativas.
- **Marcação do entregador** (amplia a 016): cliente recebeu, cliente ausente ou recusado, data e
  hora real, posição.
- **Posição**: entrega, latitude, longitude, data e hora (guardada por até 24 h depois da entrega).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: 0 pedidos pegos por dois entregadores e 0 entregadores com mais de 3 entregas em
  teste.
- **SC-002**: A posição do entregador aparece no mapa do cliente com no máximo 15 segundos de
  atraso.
- **SC-003**: Do painel até registrar o resultado na porta em no máximo 3 toques ("Cheguei",
  opção, "Confirmar").
- **SC-004**: 0 pedidos cancelados só por um "Cliente ausente" sem decisão do ADM.
- **SC-005**: 0 vezes um entregador vê nome ou endereço de cliente depois da entrega concluída,
  ou de pedidos que não são dele.

## Assumptions

- Depende da 024 e da 026 (papéis, perfis de entregador), da 025 (fila de revisão e decisões), da
  016 (etapas e confirmação dupla), da 008 (serviço de mapa e plano B), da 014 (endereço), da 023
  (personalização), da 017 (reembolso), da 020 (avisos ao cliente) e da 021 (LGPD).
- O painel faz parte do mesmo app; um app separado de entregador continua fora do escopo.
- ~~Chat com o cliente~~ (→ **029**, botão "Chat" em cada entrega), ligação telefônica, pagamento ao entregador e ordem automática de rota entre
  as 3 entregas ficam **fora do escopo**.
- O pacote de localização e o de abrir o app de navegação são exceções ao princípio X, aprovadas
  na constitution 1.7.0.
- Nota cruzada (024, decisão do dono de 2026-12-04): as inter telas que o ADM força chegam a todas
  as contas de cliente e entregador pelo campo `demoInterScreen` de
  `GET /me/notifications/unread-count`. O painel do entregador MUST manter essa consulta ligada
  (o `NotificationPoller`) para que a inter tela apareça também para ele.
