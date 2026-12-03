# Feature Specification: Chat entre Cliente e Entregador (com Painel de Chats do ADM)

**Feature Branch**: `029-chat-entrega` (sem branch git; diretório `specs/029-chat-entrega`)

**Created**: 2026-12-02

**Status**: Draft

**Onda**: 7 (ADM e entregador, depois da 028) — ver [ONDAS.md](../ONDAS.md)

**Padrão visual**: prévia 04 não mostra estas telas: usar os tokens e componentes do DS no mesmo estilo — ver [ONDAS.md](../ONDAS.md), regra 8

**Input**: User description: "Chat de Cliente e Motorista: o sistema deve guardar um histórico de
conversas por 6 meses no banco de dados, o chat só é liberado quando o pedido sai para entrega, o
limite de caracteres por mensagem é de 250 caracteres. (Adicionar um painel onde o ADM consegue
ver todos os chats, listados por motoristas, identificador/id de pedido e por nome de usuário.)"

## Clarifications

### Session 2026-12-02 (antes da escrita da spec)

- Q: Quando o chat fecha? → A: **Ao concluir ou cancelar o pedido**, vira só leitura. O cliente
  continua lendo a conversa no detalhamento do pedido; o entregador perde o acesso (como os outros
  dados do cliente, 028 FR-011).
- Q: E se o cliente excluir a conta (021)? → A: **Anonimizar e manter até completar 6 meses**
  ("Cliente removido"), para o ADM resolver disputas de entrega; a Política de Privacidade explica.
- Q: O que o ADM pode fazer? → A: **Só ler**, buscando por entregador, número do pedido ou nome de
  usuário; cada conversa aberta pelo ADM entra no registro de ações (024).
- Q: Número e onda? → A: **029**, **onda 7**, depois da 028.
- O botão **"Chat (em breve)"** da 016 (FR-014) deixa de ser só espaço reservado.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Conversar durante a entrega (Priority: P1)

Quando o pedido passa para "Saiu para entrega", o botão **"Chat"** do detalhamento do pedido (016)
fica ativo para o cliente, e o entregador ganha o botão **"Chat"** na entrega (028). Os dois trocam
mensagens de texto de até 250 caracteres.

**Why this priority**: é o pedido do usuário e resolve o "não achei o prédio" sem ligação.

**Independent Test**: com o cliente e o entregador de demonstração, iniciar a viagem (028), abrir o
chat dos dois lados, trocar mensagens e ver cada uma chegar ao outro lado em até 5 segundos.

**Acceptance Scenarios**:

1. **Given** um pedido antes de "Saiu para entrega", **When** o cliente olha o detalhamento,
   **Then** o botão "Chat" aparece desativado com "O chat abre quando o pedido sair para
   entrega.".
2. **Given** o pedido em "Saiu para entrega", **When** o cliente ou o entregador abre o chat,
   **Then** vê a conversa daquele pedido, com o nome do outro lado (primeiro nome do cliente;
   primeiro nome do entregador), as mensagens com hora e o campo de texto com o contador "N/250".
3. **Given** uma mensagem escrita, **When** a pessoa toca em "Enviar", **Then** a mensagem aparece
   na conversa com "Enviando…" e depois "Enviada"; do outro lado, ela chega em até 5 segundos com o
   app aberto, e o aviso curto da 020 aparece se a pessoa estiver em outra tela.
4. **Given** um texto acima de 250 caracteres, **When** a pessoa tenta digitar mais, **Then** o
   campo não aceita, e o servidor recusa se chegar algo maior.
5. **Given** uma mensagem vazia ou só com espaços, **When** a pessoa toca em "Enviar", **Then**
   nada é enviado.

---

### User Story 2 - Respostas rápidas do entregador (Priority: P2)

O entregador, que está na rua, tem respostas prontas para tocar em vez de digitar.

**Why this priority**: segurança no trânsito; não é essencial para o chat funcionar.

**Independent Test**: no chat do entregador, tocar em "Estou chegando" e ver a mensagem no chat do
cliente.

**Acceptance Scenarios**:

1. **Given** o chat do entregador, **When** ele abre, **Then** vê respostas rápidas: "Estou
   chegando", "Cheguei, pode descer?", "Não achei o endereço, pode me ajudar?" e "Estou na
   portaria".
2. **Given** uma resposta rápida, **When** o entregador toca, **Then** ela é enviada como mensagem
   normal.

---

### User Story 3 - Conversa encerrada (Priority: P2)

Quando o pedido é concluído ou cancelado, o chat vira **só leitura**.

**Why this priority**: o chat existe só para a entrega; depois, vira registro.

**Independent Test**: concluir um pedido com conversa; ver o chat do cliente só leitura, com
"Conversa encerrada"; ver que o entregador não acessa mais a conversa.

**Acceptance Scenarios**:

1. **Given** o pedido concluído ou cancelado, **When** o cliente abre o chat pelo detalhamento,
   **Then** lê a conversa com "Conversa encerrada" no fim e sem campo de texto.
2. **Given** o pedido encerrado, **When** o entregador procura a conversa, **Then** ela não aparece
   mais (028, FR-011).
3. **Given** uma mensagem enviada no instante em que o pedido foi encerrado, **When** chega ao
   servidor depois do encerramento, **Then** é recusada e quem enviou vê "A conversa foi
   encerrada.".

---

### User Story 4 - Painel de chats do ADM (Priority: P2)

O ADM tem a tela **Chats** no painel (024), com todas as conversas, que pode filtrar por
**entregador**, **número do pedido** ou **nome de usuário** do cliente, e lê cada uma (só leitura).

**Why this priority**: permite resolver divergências de entrega (025) olhando o que foi combinado.

**Independent Test**: no painel de ADM, filtrar os chats pelo entregador de demonstração, abrir a
conversa de um pedido, lê-la sem conseguir escrever e ver a entrada "Chat lido" no Registro de
ações.

**Acceptance Scenarios**:

1. **Given** a tela Chats, **When** abre, **Then** lista as conversas da mais recente para a mais
   antiga, 20 por vez, com número do pedido, entregador, nome de usuário do cliente, data, número
   de mensagens e situação (em andamento, encerrada).
2. **Given** os filtros, **When** o ADM busca por entregador, por número do pedido ou por nome de
   usuário, **Then** a lista mostra só as conversas que batem.
3. **Given** uma conversa, **When** o ADM abre, **Then** lê todas as mensagens com autor, data e
   hora, sem campo de texto, e a leitura entra no Registro de ações (024).
4. **Given** um pedido na fila de revisão (025), **When** o ADM o abre, **Then** há o atalho "Ver
   chat do pedido".

### Edge Cases

- Várias entregas na mesma viagem (028): cada pedido tem seu próprio chat; o entregador escolhe a
  conversa pela entrega.
- Entrega redesignada pelo ADM (028): a conversa continua no pedido; o novo entregador vê as
  mensagens anteriores, e o antigo perde o acesso.
- Pedido de retirada: não tem chat.
- "Cliente ausente" com nova tentativa (028): o chat continua aberto enquanto o pedido não estiver
  encerrado.
- Sem internet: a mensagem fica "Não enviada" com "Tentar de novo"; ela não é reenviada em
  duplicidade.
- Conta excluída (021): as mensagens do cliente ficam como "Cliente removido" até completar 6
  meses.
- Mensagem com link, número de telefone ou e-mail: é mostrada só como texto, sem virar link
  tocável.
- Muitas mensagens em pouco tempo: no máximo 10 mensagens por minuto por pessoa; acima disso,
  "Aguarde um pouco para enviar.".

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Cada pedido de **entrega** MUST ter um chat entre o cliente e o entregador da vez,
  aberto para escrita **só** de "Saiu para entrega" até o pedido ser **concluído ou cancelado**.
- **FR-002**: O chat do cliente MUST abrir pelo botão "Chat" do detalhamento do pedido (016,
  ~~"Chat (em breve)"~~); o do entregador, pela entrega no Painel do entregador (028).
- **FR-003**: As mensagens MUST ser só texto, de 1 a **250 caracteres** (contador "N/250"), sem
  anexos; o servidor MUST recusar mensagens fora do limite.
- **FR-004**: Com o app aberto, as mensagens MUST chegar ao outro lado em até **5 segundos**; fora
  da tela do chat, MUST aparecer o aviso curto da 020 ("Nova mensagem do entregador" ou "do
  cliente").
- **FR-005**: O entregador MUST ter as respostas rápidas da US2.
- **FR-006**: Depois de encerrado o pedido, o chat MUST ficar só leitura para o cliente e
  inacessível para o entregador.
- **FR-007**: O servidor MUST guardar as conversas por **6 meses** a partir do encerramento do
  pedido e apagá-las depois. Na exclusão de conta (021), as mensagens do cliente MUST ser
  anonimizadas ("Cliente removido") e mantidas até completar os 6 meses.
- **FR-008**: O painel de ADM (024) MUST ter a tela **Chats**, só leitura, com filtros por
  entregador, número do pedido e nome de usuário; cada conversa aberta MUST entrar no Registro de
  ações (024). A fila de revisão (025) MUST ter o atalho para o chat do pedido.
- **FR-009**: Só o cliente do pedido, o entregador da vez e o ADM MUST poder ver a conversa; o
  servidor MUST verificar isso em toda chamada (constitution, princípio VIII, 1.6.0).
- **FR-010**: Limite de **10 mensagens por minuto** por pessoa; reenvios da mesma mensagem MUST NOT
  duplicá-la.
- **FR-011**: Loading e erros MUST seguir a 004; o chat MUST seguir o Design System (tokens,
  Factory, temas claro e escuro).
- **FR-012** (segurança — **verificar no `/speckit-plan`**, portões de segurança de texto 1.5.0 e
  de acesso 1.6.0): a mensagem é **texto livre** e MUST ser tratada como dado não confiável:
  validada no servidor (tamanho, caracteres de controle e invisíveis removidos), gravada só por
  consulta parametrizada, exibida sempre como texto (sem links tocáveis, sem marcação), e os
  filtros do ADM usados só em consultas parametrizadas (curingas como texto comum). O plano MUST
  listar as rotas, os testes de acesso negado (cliente de outro pedido, entregador antigo) e os
  testes com textos maliciosos (009).

### Key Entities

- **Conversa**: pedido, cliente, entregador da vez, aberta em, encerrada em, apagar em (6 meses
  depois do encerramento).
- **Mensagem**: conversa, autor (cliente ou entregador), texto (até 250), data e hora, situação de
  envio, resposta rápida ou não.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: 95% das mensagens chegam ao outro lado em até 5 segundos com o app aberto.
- **SC-002**: 0 mensagens aceitas antes de "Saiu para entrega", depois do encerramento ou acima
  de 250 caracteres, em teste.
- **SC-003**: 0 acessos a conversas por quem não é o cliente do pedido, o entregador da vez ou ADM.
- **SC-004**: 0 conversas guardadas por mais de 6 meses depois do encerramento.
- **SC-005**: O ADM encontra a conversa de um pedido em no máximo 3 toques a partir do painel.

## Assumptions

- Depende da 016 (detalhamento e etapas), da 028 (Painel do entregador), da 024 (painel de ADM e
  registro), da 025 (fila de revisão), da 020 (aviso curto), da 021 (LGPD e exclusão) e da 004
  (erros).
- Sem pacote novo: as mensagens chegam pela mesma busca periódica das notificações (020), dentro
  do princípio X.
- Fotos, áudio, ligação, chat com a loja e o ADM escrevendo na conversa ficam **fora do escopo**.
- O som de mensagem nova segue a 012 (família do local), na onda 8.
