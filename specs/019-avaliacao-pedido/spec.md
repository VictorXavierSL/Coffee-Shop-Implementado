# Feature Specification: Tela de Avaliação do Pedido e dos Cafés

**Feature Branch**: `019-avaliacao-pedido` (sem branch git; diretório `specs/019-avaliacao-pedido`)

**Created**: 2026-12-02

**Status**: Draft

**Onda**: 5 — ver [ONDAS.md](../ONDAS.md)

**Padrão visual**: prévia 04 não mostra estas telas: usar os tokens e componentes do DS no mesmo estilo — ver [ONDAS.md](../ONDAS.md), regra 8

**Input**: User description: "Tela de avaliação de pedido/café. O usuário pode escolher avaliar
todo o pedido e apenas um por vez, ele pode escrever com até 250 caracteres uma avaliação de até 5
estrelas."

## Clarifications

### Session 2026-12-02 (antes da escrita da spec)

- Q: O que é "avaliar todo o pedido"? → A: Uma avaliação da **experiência do pedido**
  (atendimento, entrega, embalagem), separada das avaliações dos cafés. Fica guardada para a loja
  (painel de ADM a definir) e **não** aparece no cardápio. Os cafés são avaliados **um por vez**.
- Q: A 006 deixava qualquer cliente avaliar qualquer café, mesmo sem comprar. Continua? → A:
  **Não. Só quem comprou** avalia um café: é preciso um pedido recebido com aquele café. A 006 foi
  ajustada: a tela de detalhes mostra as avaliações e leva à avaliação pelo pedido.
- Q: A 006 permitia comentário de até 500 caracteres. Qual limite vale? → A: **250 caracteres em
  tudo** (café e pedido); a 006 foi ajustada.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Avaliar um café do pedido (Priority: P1)

Depois de receber o pedido, o cliente abre a tela de avaliação pelo detalhamento do pedido (016).
Ela lista os cafés do pedido; ele escolhe **um por vez**, dá de **1 a 5 estrelas** e pode escrever
um comentário de até **250 caracteres**. A avaliação aparece nos detalhes daquele café (006), com
o selo "Comprou este café".

**Why this priority**: é o coração do pedido do usuário e alimenta as avaliações que os outros
clientes leem no cardápio.

**Independent Test**: com um pedido entregue de dois cafés, avaliar só um deles com 4 estrelas e
um comentário, abrir os detalhes desse café e ver a avaliação e a média recalculada; voltar e ver
o outro café ainda como "Avaliar".

**Acceptance Scenarios**:

1. **Given** um pedido recebido, **When** o cliente toca em "Avaliar pedido" no detalhamento,
   **Then** a tela mostra o bloco "Como foi o pedido?" e a lista dos cafés do pedido, cada um com
   foto, nome, tamanho e o botão "Avaliar" (ou "Editar avaliação", se já avaliou).
2. **Given** a lista, **When** o cliente toca em "Avaliar" num café, **Then** abre a avaliação só
   daquele café, com as 5 estrelas, o campo de comentário e o contador "0/250".
3. **Given** nenhuma estrela marcada, **When** o cliente olha o botão "Enviar avaliação", **Then**
   ele está desativado (a nota é obrigatória; o comentário é opcional).
4. **Given** 4 estrelas e um comentário, **When** ele envia, **Then** vê "Obrigado pela
   avaliação!", volta à lista com o café marcado como avaliado, e a avaliação aparece nos detalhes
   do café com o selo "Comprou este café".
5. **Given** o comentário, **When** o cliente chega a 250 caracteres, **Then** o campo não aceita
   mais texto e o contador fica em "250/250".

---

### User Story 2 - Avaliar a experiência do pedido (Priority: P1)

Na mesma tela, o bloco **"Como foi o pedido?"** avalia o pedido como um todo (atendimento,
entrega, embalagem), também de 1 a 5 estrelas e com comentário de até 250 caracteres. Essa
avaliação vai para a loja e não aparece no cardápio.

**Why this priority**: o usuário pediu poder avaliar todo o pedido, e é o retorno que a loja tem
da entrega.

**Independent Test**: com um pedido entregue, avaliar só a experiência com 2 estrelas e um
comentário, e conferir que nenhum café ganhou avaliação e que a avaliação do pedido aparece como
enviada no detalhamento.

**Acceptance Scenarios**:

1. **Given** a tela de avaliação, **When** o cliente marca estrelas em "Como foi o pedido?" e
   envia, **Then** vê "Obrigado pela avaliação!" e o bloco passa a mostrar a nota dada, com
   "Editar".
2. **Given** a avaliação do pedido enviada, **When** alguém abre os detalhes de um café do pedido,
   **Then** ela **não** aparece lá (é só para a loja).
3. **Given** um pedido para retirada, **When** o cliente avalia o pedido, **Then** o bloco fala em
   atendimento e retirada (sem entrega).

---

### User Story 3 - Editar uma avaliação (Priority: P2)

O cliente pode voltar e mudar a nota ou o comentário de um café ou do pedido. Cada cliente tem
**uma avaliação por café** (a mais recente vale) e **uma por pedido**.

**Why this priority**: mantém a regra da 006 (uma avaliação editável por café) e evita
duplicatas.

**Independent Test**: avaliar um café, editar a nota de 5 para 3 e ver a média dos detalhes mudar;
comprar o mesmo café em outro pedido e ver que "Avaliar" abre a avaliação já existente para
editar.

**Acceptance Scenarios**:

1. **Given** um café já avaliado, **When** o cliente toca em "Editar avaliação", **Then** a nota e
   o comentário aparecem preenchidos e podem ser trocados.
2. **Given** o mesmo café em dois pedidos, **When** o cliente avalia pelo segundo pedido, **Then**
   a avaliação existente é editada (não nasce uma segunda).
3. **Given** a edição enviada, **When** alguém abre os detalhes do café, **Then** vê a avaliação
   nova, com a data da edição, e a média recalculada.

---

### User Story 4 - Convite para avaliar (Priority: P3)

Quando o pedido é recebido, o detalhamento do pedido (016) mostra um cartão discreto "Avalie seu
pedido" que leva à tela de avaliação. Nos detalhes de um café comprado e ainda não avaliado, um
link "Avaliar este café" leva à avaliação dele.

**Why this priority**: aumenta o número de avaliações, mas a tela funciona sem o convite.

**Independent Test**: concluir um pedido e ver o cartão no detalhamento; abrir os detalhes de um
café comprado e não avaliado e ver o link; de um café nunca comprado, não ver o link.

**Acceptance Scenarios**:

1. **Given** um pedido recebido e não avaliado, **When** o cliente abre o detalhamento, **Then** vê
   o cartão "Avalie seu pedido"; depois de avaliar o pedido e todos os cafés, o cartão some.
2. **Given** um café que o cliente nunca comprou, **When** ele abre os detalhes do café, **Then**
   vê as avaliações, sem opção de avaliar, e a frase "Só quem comprou pode avaliar."

### Edge Cases
n- Moderação (026): o ADM pode bloquear, desbloquear, excluir e destacar avaliações de café, e
  ler ou excluir avaliações do pedido. Avaliação bloqueada aparece ao autor como "Oculta pela
  moderação"; excluída libera o cliente para avaliar de novo.
n- Conta excluída (021): as avaliações continuam na média, mas aparecem como "Cliente", sem nome,
  sem foto e sem o selo ligado à pessoa.

- Pedido não recebido (em andamento, cancelado, recusado, estornado ou em validação humana, 016 e
  017): o botão "Avaliar pedido" não aparece.
- Pedido marcado como entregue por prazo (016, sem confirmação): pode ser avaliado.
- Comentário só com espaços: salvo só com a nota (006).
- Comentário colado com mais de 250 caracteres: o campo guarda só os 250 primeiros e avisa
  "O comentário pode ter até 250 caracteres."; o servidor também recusa acima de 250.
- Emojis e acentos contam como um caractere cada, como o cliente os vê.
- Café que saiu do cardápio: ainda pode ser avaliado pelo pedido; a avaliação fica guardada.
- Sem internet ou servidor sem resposta ao enviar: o texto digitado **não se perde**; o app mostra
  a inter tela da 004 e, ao voltar, a avaliação continua preenchida para enviar de novo.
- Toque duplo em "Enviar avaliação": uma avaliação só (o envio é idempotente).
- Conteúdo ofensivo: fora do escopo de moderação automática nesta versão (fica para o painel de
  ADM a definir).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: O app MUST ter uma **tela de avaliação do pedido**, aberta pelo botão "Avaliar
  pedido" do detalhamento do pedido (016), disponível só em pedidos **recebidos** (entregues,
  concluídos ou retirados).
- **FR-002**: A tela MUST ter o bloco **"Como foi o pedido?"** (avaliação da experiência do
  pedido) e a **lista dos cafés do pedido**, cada um avaliado **separadamente**, um por vez.
- **FR-003**: Toda avaliação MUST ter nota de **1 a 5 estrelas** (obrigatória) e comentário
  **opcional de até 250 caracteres**, com contador visível ("N/250"). O limite MUST ser checado no
  app e no servidor.
- **FR-004**: Só quem comprou MUST poder avaliar um café: o servidor MUST recusar a avaliação de um
  café que o cliente não recebeu em nenhum pedido.
- **FR-005**: Cada cliente MUST ter **uma avaliação por café** (editável; a do segundo pedido edita
  a existente) e **uma avaliação por pedido** (editável).
- **FR-006**: As avaliações de café MUST aparecer nos detalhes do café (006), com o selo **"Comprou
  este café"**, e entrar na média e no total calculados pelo servidor.
- **FR-007**: A avaliação do pedido MUST NOT aparecer no cardápio nem nos detalhes dos cafés; ela
  fica guardada para a loja (o painel de ADM que a mostra está fora do escopo).
- **FR-008**: Depois de enviar, o app MUST mostrar "Obrigado pela avaliação!" e marcar o item como
  avaliado, com a opção "Editar".
- **FR-009**: O detalhamento do pedido (016) MUST mostrar o cartão "Avalie seu pedido" enquanto o
  pedido recebido tiver algo sem avaliar; os detalhes de um café comprado e não avaliado MUST
  mostrar o link "Avaliar este café".
- **FR-010**: Todos os dados MUST vir do servidor e as rotas MUST entrar no contrato da 001 antes
  da implementação (constitution, princípios V e VI).
- **FR-011**: O envio MUST ser idempotente, e um envio que falhou MUST manter o que o cliente
  digitou.
- **FR-012**: As estrelas MUST seguir o componente de estrelas do Design System (006), nos temas
  claro e escuro, e os toques MUST seguir os sons da 012 (estrelas = `selecao`, enviar =
  `primario`).
- **FR-013**: Loading e erros MUST seguir a 004: loading compacto no botão "Enviar avaliação";
  mensagens no formulário para nota ausente e comentário longo.
- **FR-014** (segurança de texto — **verificar no `/speckit-plan`**, pedido do usuário em
  2026-12-02): Todo comentário de avaliação (café e pedido, até 250 caracteres) MUST ser
  tratado como **dado não confiável**: validado no servidor (tamanho máximo, formato e
  caracteres permitidos; a validação do app só ajuda o cliente e nunca substitui a do servidor)
  e MUST NOT ser interpretado como comando em nenhuma camada. O plano MUST mostrar como a feature
  se protege de **injeção de SQL** (consultas ao banco sempre parametrizadas, nunca montadas
  juntando texto), além de: comentário exibido a todos os clientes nos detalhes do café sempre
  como texto puro (nunca como marcação, script ou link clicável, contra XSS e golpes),
  caracteres invisíveis e de controle removidos, emojis contados como o cliente os vê, e quais
  testes com textos maliciosos (ex.: `' OR '1'='1`, `<script>alert(1)</script>`, quebras de
  linha, caracteres de controle e textos gigantes) entram na esteira (009).

### Key Entities

- **Avaliação de café**: cliente, café, pedido de origem (o mais recente), nota (1 a 5),
  comentário (até 250), data de criação e de edição. Uma por cliente por café.
- **Avaliação do pedido**: cliente, pedido, nota (1 a 5), comentário (até 250), data de criação e de
  edição. Uma por pedido. Visível só para a loja.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: O cliente avalia um café em no máximo **3 toques** a partir do detalhamento do pedido
  ("Avaliar pedido", "Avaliar" no café, "Enviar avaliação"), sem contar as estrelas e o texto.
- **SC-002**: 0 avaliações de café aceitas de clientes que não compraram o café, em teste.
- **SC-003**: 0 comentários com mais de 250 caracteres salvos, em teste pelo app e direto no
  servidor.
- **SC-004**: Em 100% dos testes, cada cliente tem no máximo 1 avaliação por café e 1 por pedido.
- **SC-005**: 0 avaliações de pedido aparecendo nos detalhes dos cafés.
- **SC-006**: Em teste de falha de rede, 100% dos textos digitados continuam preenchidos depois que
  a conexão volta.

## Assumptions

- Depende das features 001 (rotas), 002 (servidor), 004 (erros), 006 (avaliações e estrelas nos
  detalhes do café), 012 (sons) e 016 (detalhamento e estados do pedido). Entra como **019**, sem
  renumerar, inteira na **onda 5**, com a 016; na onda 3, a 006 mostra as avaliações só para
  leitura (ver `specs/ONDAS.md`).
- As avaliações de demonstração do seed (006) passam a pertencer a clientes de demonstração com
  pedidos recebidos daqueles cafés, para respeitar a FR-004.
- A avaliação pode ser feita ou editada sem prazo nesta versão.
- Avaliar o entregador separadamente, fotos na avaliação, respostas da loja, curtidas e moderação
  automática ficam **fora do escopo**.
- As prévias visuais (01–04) não mostram esta tela e não foram alteradas.
