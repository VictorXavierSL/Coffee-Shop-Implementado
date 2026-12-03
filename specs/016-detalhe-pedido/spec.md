# Feature Specification: Tela de Detalhamento do Pedido

**Feature Branch**: `016-detalhe-pedido` (sem branch git; diretório `specs/016-detalhe-pedido`)

**Created**: 2026-12-02

**Status**: Draft

**Onda**: 5 — ver [ONDAS.md](../ONDAS.md)

**Padrão visual**: prévia 04, grupo 4 (acompanhamento); o detalhamento usa os tokens e componentes do DS — ver [ONDAS.md](../ONDAS.md), regra 8

**Input**: User description: "Tela de Pedido/detalhamento do pedido: uma tela onde lista os
produtos, semelhante aos apps como Amazon e Mercado Livre, onde no topo terá o sistema com 5 barras
de progresso sequenciais de: preparação, aguardando entregador, saiu para entrega e estamos na
porta (quando o pedido estiver na porta, irá passar a animação deslizante de café, só que com uma
motinha, e tocará um som de buzininha com a mensagem 'Seu Café Está na porta'). Esta tela pode
comportar um chat com o entregador, mas ainda está em discussão, já que iria exigir um design
inteiro só para os ADMs da loja (em validação ainda)."

## Clarifications

### Session 2026-12-02 (antes da escrita da spec)

- Q: São 5 barras, mas foram citadas 4 etapas. Qual é a 5ª? → A: **"Pedido confirmado"**, no
  início: 1 Pedido confirmado → 2 Preparação → 3 Aguardando entregador → 4 Saiu para entrega →
  5 Estamos na porta.
- Q: Como fica o chat com o entregador? → A: **Espaço reservado**: a tela mostra um botão
  "Chat (em breve)" desativado, sem implementar o chat nem o lado dos ADMs da loja. (→ **029**, 2026-12-02:
  o chat existe, aberto de "Saiu para entrega" até o encerramento do pedido.)
- Q: Como esta tela se encaixa com o mapa (008) e o histórico (010)? → A: O **mapa da 008
  continua existindo**; esta é uma **tela nova, à parte**, com um botão **"Acompanhar pedido"**
  que leva ao mapa. As outras specs são adequadas para chegar a esta tela.

### Session 2026-12-02 (clarificações da spec)

- Q: Depois de "Estamos na porta", como o pedido vira "entregue"? → A: **Confirmação dupla,
  cliente e entregador.** Se o entregador marca "entregue", o pedido segue como entregue (e o
  cliente vê, porque outra pessoa pode ter recebido). Se o cliente marca "Recebi meu café", o
  app confirma para ele, mas o sistema guarda que falta a confirmação do entregador; o pedido só
  fica **concluído** quando os dois confirmam. Divergência entre os dois → **"validação humana
  necessária"** no painel de ADM (~~a definir~~ → **025**, revisão de pedidos). Prazos: o entregador ignora por mais de **1 hora**
  depois do cliente confirmar → o sistema conclui só com a confirmação do cliente; o pedido fica
  em "Estamos na porta" por mais de 1 hora sem nenhuma confirmação → é marcado como entregue.
- Q: (mesma resposta) E se o pedido não for recebido? → A: O cliente pode **recusar** o pedido na
  porta, e o entregador marca "recusado"; o entregador também pode marcar **"cliente não
  atendeu"** ou **"cliente ausente"**. Nos três casos o pedido é **cancelado** e o valor é
  **devolvido** ao cliente. Ordem de prioridade para análise humana: divergência → pedido não
  recebido → aguardando confirmação. O cliente **não vê** quando o entregador marca "não
  entregue" contra a confirmação dele (fica para a análise humana), mas **vê** quando ele marca
  "entregue".
- Q: O que o cliente vê quando o entregador marca "cliente ausente" ou "não atendeu"? → A: **O
  motivo**, junto com o estorno. (Atualizado na sessão da 028: "não atendeu" virou "cliente ausente", e o
  estorno só vem com a decisão do ADM.)
- Q: O app tem um botão "Recusar pedido"? → A: **Não.** Só o entregador registra a recusa; o app
  mostra "Pedido recusado" com "Consulte nossas políticas de reembolso."
- Q: Quais etapas um pedido para retirada mostra? → A: **3 barras**: "Pedido confirmado" →
  "Preparação" → "Pronto para retirada", sem a animação da motinha.

### Session 2026-12-02 (028, painel do entregador)

- Q: Quais marcações o entregador tem? → A: **Cliente recebeu** (entregue), **Cliente ausente** e
  **Recusado**. ~~"Não entregue"~~ e ~~"Cliente não atendeu"~~ passam a ser **"Cliente ausente"**
  (significam a mesma coisa). As marcações vêm do Painel do entregador (028); as operações de
  demonstração continuam para testes.
- Q: "Cliente ausente" cancela na hora? → A: **Não.** ~~Cancela e estorna~~ → vai para a
  **revisão humana** sem quebrar o fluxo: o entregador pode tentar de novo mais tarde, e o **ADM
  dá a palavra final** (025). Com o "Recebi meu café" já dado, é **divergência**.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Ver o andamento do pedido nas 5 barras (Priority: P1)

Depois de concluir a compra, o cliente abre o pedido e vê, no topo, 5 barras de progresso em
sequência, cada uma com o nome da etapa: Pedido confirmado, Preparação, Aguardando entregador,
Saiu para entrega e Estamos na porta. As barras das etapas já vencidas ficam cheias, a da etapa
atual fica destacada (enchendo) e as seguintes ficam vazias. Junto das barras, o cliente vê o
nome da etapa atual e o tempo estimado.

**Why this priority**: é o centro do pedido do usuário; responde "onde está meu café?" sem abrir
o mapa.

**Independent Test**: fazer um pedido com entrega, abrir a tela e avançar o status pela operação
de demonstração (002, FR-012): a cada avanço, a próxima barra enche e o texto da etapa muda, sem
reabrir a tela.

**Acceptance Scenarios**:

1. **Given** um pedido recém-confirmado, **When** o cliente abre a tela, **Then** vê as 5 barras
   com a 1ª ("Pedido confirmado") cheia, a 2ª ("Preparação") destacada e as demais vazias.
2. **Given** a tela aberta, **When** o status do pedido avança no servidor, **Then** em até 10
   segundos a barra seguinte enche com uma animação curta e o nome da etapa e o tempo estimado
   mudam.
3. **Given** um pedido em "Saiu para entrega", **When** o cliente abre a tela, **Then** as barras
   1 a 3 estão cheias, a 4ª destacada e a 5ª vazia.
4. **Given** qualquer etapa, **When** o cliente lê as barras, **Then** a ordem é sempre a mesma
   e nenhuma barra fica cheia antes da anterior.

---

### User Story 2 - Ver os produtos e o resumo do pedido (Priority: P1)

Abaixo das barras, como nos apps de compra (Amazon, Mercado Livre), a tela lista os produtos do
pedido: foto, nome, tamanho (P/M/G com ml), quantidade e preço de cada um. Depois vem o resumo:
subtotal, desconto, taxa de entrega e total em R$, a forma de pagamento (com os 4 últimos dígitos,
se cartão), o endereço de entrega, o número e a data do pedido.

**Why this priority**: o cliente precisa conferir o que comprou e quanto pagou; é a outra metade
do pedido do usuário.

**Independent Test**: fazer um pedido com dois produtos de tamanhos diferentes e conferir, na
tela, cada item, os valores e o total iguais aos do carrinho no momento da compra.

**Acceptance Scenarios**:

1. **Given** um pedido com "Caffe Mocha M ×2" e "Flat White P ×1", **When** a tela abre, **Then**
   os dois itens aparecem com foto, nome, tamanho com ml, quantidade e preço em R$.
2. **Given** o pedido, **When** o cliente rola até o resumo, **Then** vê subtotal, desconto (se
   houver), taxa de entrega, total, forma de pagamento, endereço, número e data do pedido.
3. **Given** um pedido pago com cartão, **When** o resumo aparece, **Then** mostra só a bandeira
   e os 4 últimos dígitos (nunca o número completo nem o CVV).
4. **Given** um produto que saiu do cardápio depois da compra, **When** a tela abre, **Then** ele
   continua listado com os dados e o preço do momento da compra.

---

### User Story 3 - "Seu café está na porta!" (Priority: P2)

Quando o pedido chega à etapa "Estamos na porta", a tela toca a animação do café passando (a
mesma onda líquida do pagamento aprovado), agora com uma **motinha** andando sobre a onda, e um
som de **buzininha**. Quando o café termina de passar, a tela revela a mensagem **"Seu café está
na porta!"** em destaque, com a 5ª barra cheia.

**Why this priority**: é o momento mais esperado do pedido e dá a identidade do app, mas o pedido
pode ser acompanhado sem ele.

**Independent Test**: com a tela aberta, avançar o status até "Estamos na porta" e ver a
animação com a motinha, ouvir a buzininha no momento certo e ler a mensagem; fechar e abrir de
novo a tela e ver que a animação não se repete.

**Acceptance Scenarios**:

1. **Given** a tela aberta em "Saiu para entrega", **When** o status muda para "Estamos na
   porta", **Then** o café passa pela tela com a motinha, a buzininha toca sincronizada com ela e,
   ao final, aparece "Seu café está na porta!".
2. **Given** o pedido mudou para "Estamos na porta" com a tela fechada, **When** o cliente abre a
   tela pela primeira vez depois disso, **Then** a animação toca uma vez ao abrir.
3. **Given** a animação já foi vista neste pedido, **When** o cliente abre a tela de novo,
   **Then** a tela abre direto no estado final (mensagem e 5ª barra cheia), sem repetir.
4. **Given** os sons do app desligados ou o aparelho no silencioso (012), **When** a animação
   toca, **Then** ela aparece completa, sem a buzininha.
5. **Given** a preferência de reduzir movimento do aparelho, **When** o pedido chega à porta,
   **Then** a animação é trocada por um esmaecimento curto até a mensagem.

---

### User Story 4 - Ir para o mapa e ver o espaço do chat (Priority: P2)

Na tela, o botão **"Acompanhar pedido"** leva ao mapa de entrega da 008, que mostra o trajeto e o
entregador. Ao lado, um botão **"Chat (em breve)"**, desativado, reserva o lugar do chat com o
entregador, que ainda está em validação.

**Why this priority**: o mapa já existe na 008; esta tela só precisa levar até ele. O chat é só
um espaço reservado.

**Independent Test**: tocar em "Acompanhar pedido" e chegar ao mapa do mesmo pedido; voltar e
estar de novo na tela do pedido; tocar em "Chat (em breve)" e ver que nada acontece.

**Acceptance Scenarios**:

1. **Given** um pedido com entrega em andamento, **When** o cliente toca em "Acompanhar pedido",
   **Then** o mapa da 008 abre com o trajeto e o entregador desse pedido.
2. **Given** o mapa aberto a partir desta tela, **When** o cliente volta, **Then** retorna a esta
   tela, com as barras atualizadas.
3. **Given** o botão "Chat (em breve)", **When** o cliente toca nele, **Then** nada abre e não
   toca som (botão desativado, 012); a tela pode mostrar a dica "O chat com o entregador chega em
   breve."
   (→ **029**: o botão vira **"Chat"**, ativo de "Saiu para entrega" até o encerramento, e só
   leitura depois; antes disso, desativado com "O chat abre quando o pedido sair para entrega.".)

---

### User Story 5 - Confirmar a entrega, com o entregador (Priority: P2)

Na etapa "Estamos na porta", a tela mostra o botão **"Recebi meu café"**. A entrega é confirmada
pelos dois lados: o cliente, no app, e o entregador (no lado do entregador, simulado no
servidor nesta versão). Quando um dos dois confirma, o cliente vê o pedido como entregue; o
pedido só fica concluído de vez quando os dois confirmam, ou quando vence o prazo de 1 hora. Se
o entregador marcar "recusado", o pedido é cancelado e o valor devolvido; se marcar "cliente
ausente", o pedido vai para a revisão do ADM e o entregador pode tentar de novo (028).

**Why this priority**: fecha o ciclo do pedido com segurança para o cliente e para a loja; vem
depois de acompanhar e de ver o pedido.

**Independent Test**: com operações de demonstração do entregador, testar cada caminho: só o
cliente confirma; só o entregador confirma; os dois confirmam; cliente confirma e entregador marca
"cliente ausente" (divergência); entregador marca ausente (nova tentativa) e recusado; e os dois
prazos de 1 hora.

**Acceptance Scenarios**:

1. **Given** um pedido em "Estamos na porta", **When** o cliente toca em "Recebi meu café",
   **Then** o app confirma ("Pedido entregue. Bom café!"), as 5 barras ficam cheias e o botão
   some; no servidor, o pedido fica aguardando a confirmação do entregador.
2. **Given** o cliente ainda não confirmou, **When** o entregador marca "entregue", **Then** o
   cliente vê "Pedido entregue" (mesmo que outra pessoa tenha recebido) e pode ainda tocar em
   "Recebi meu café".
3. **Given** os dois confirmaram, **When** o cliente abre o pedido, **Then** ele aparece como
   concluído, sem pendências.
4. **Given** o cliente confirmou e o entregador marcou "cliente ausente", **When** isso acontece,
   **Then** o cliente continua vendo "Pedido entregue" (sem ver a marcação do entregador) e o
   pedido entra na fila de **validação humana necessária** com prioridade de divergência.
5. **Given** o cliente confirmou e o entregador não respondeu, **When** passa 1 hora, **Then** o
   pedido é concluído só com a confirmação do cliente.
6. **Given** um pedido em "Estamos na porta" sem nenhuma confirmação, **When** passa 1 hora,
   **Then** o pedido é marcado como entregue.
7. **Given** o entregador marca "cliente ausente" (sem confirmação do cliente), **When** isso
   acontece, **Then** o pedido **não** é cancelado: vai para a revisão do ADM (025), o cliente vê
   "O entregador não encontrou você no endereço. Ele vai tentar de novo em breve." e o entregador
   pode tentar de novo; só a decisão do ADM cancela e estorna ("Não encontramos você no endereço.
   O valor foi estornado.").
8. **Given** o cliente recusou o pedido na porta, **When** o entregador marca "recusado",
   **Then** o pedido é cancelado, o valor é devolvido e o cliente vê "Pedido recusado. Consulte
   nossas políticas de reembolso."

---

### User Story 6 - Pedidos encerrados (Priority: P3)

O mesmo detalhamento serve para pedidos encerrados, abertos pelo histórico do perfil (010): um
pedido entregue mostra as 5 barras cheias e o status final; um pedido com pagamento recusado ou
estornado mostra o status final no lugar das barras, com os itens e o resumo.

**Why this priority**: reaproveita a tela para o histórico; vem depois do acompanhamento.

**Independent Test**: no histórico de um cliente de demonstração, abrir um pedido entregue e um
estornado e conferir o que cada um mostra.

**Acceptance Scenarios**:

1. **Given** um pedido entregue, **When** é aberto pelo histórico, **Then** mostra o estado final
   de entregue (ver FR-004), os itens e o resumo, e o botão "Acompanhar pedido" não aparece.
2. **Given** um pedido com pagamento estornado, **When** é aberto, **Then** no lugar das barras
   aparece "Pagamento estornado" (ou "Pagamento recusado"), com os itens e o resumo.
3. **Given** um pedido cancelado na entrega (ausente, por decisão do ADM, ou recusado), **When** é aberto,
   **Then** no lugar das barras aparece o motivo de FR-026 ou FR-027, com os itens e o resumo.

### Edge Cases

- O status pula etapas (ex.: de "Preparação" direto para "Saiu para entrega", porque a tela
  ficou fechada): as barras intermediárias enchem em sequência rápida, nunca fora de ordem.
- Sem internet com a tela aberta: vale a tela `no_internet` da 004; quando a rede volta, a tela
  volta com o status mais recente.
- Servidor não responde ao abrir: tela `server_down` (004). Se ele falhar só numa atualização com
  a tela já aberta, a tela mantém o último status e mostra um aviso discreto "Não foi possível
  atualizar agora.", sem tela de erro.
- Pedido inexistente ou de outro cliente: tela `cup_empty` "Não encontramos este pedido." (004).
- Serviço de mapa fora (008): o botão "Acompanhar pedido" continua funcionando; o mapa abre no
  plano B.
- A animação da porta toca e o cliente sai da tela no meio: ela é considerada vista (não repete).
- Pedido com muitos itens: a lista rola; as barras continuam visíveis no topo da tela ao rolar.
- O painel lateral do carrinho (007) aparece nesta tela, como nas demais telas de compra, menos
  durante a animação da porta (tela inteira).
- Temas claro e escuro: barras, lista e animação seguem os tokens do Design System.
- O cliente toca em "Recebi meu café" sem internet: vale a `no_internet`; a confirmação só conta
  depois que o servidor a recebe (o toque é repetido quando a rede volta).
- Entregador e cliente confirmam ao mesmo tempo: o pedido fica concluído uma vez só.
- O entregador marca "cliente ausente" depois de o cliente ter confirmado: é divergência
  (FR-025), não cancelamento.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: O app MUST ter uma **tela de detalhamento do pedido**, separada do mapa da 008, que
  mostra no topo **5 barras de progresso sequenciais**, nesta ordem e com estes nomes: "Pedido
  confirmado", "Preparação", "Aguardando entregador", "Saiu para entrega" e "Estamos na porta".
- **FR-002**: Cada barra MUST ter três estados visuais: **cheia** (etapa concluída), **atual**
  (destacada, enchendo) e **vazia** (etapa futura). Uma barra MUST NOT ficar cheia antes da
  anterior.
- **FR-003**: O status do pedido MUST vir **do servidor** (constitution, princípio V). O contrato
  da 001 MUST ter os estados do pedido correspondentes às 5 etapas (hoje o pedido tem só 4:
  feito, em preparo, a caminho e entregue), "pronto para retirada", os estados finais (entregue,
  concluído, cancelado com o motivo) e a confirmação de entrega; o avanço continua pela operação
  explícita de demonstração (002, FR-012).
- **FR-004**: Depois de "Estamos na porta", o pedido MUST ser encerrado pela **confirmação
  dupla** (cliente e entregador), pelos prazos ou pelo cancelamento, conforme FR-021 a FR-029.
  Para o cliente, um pedido entregue mostra as 5 barras cheias e "Pedido entregue".
- **FR-005**: Com a tela aberta, o app MUST atualizar o status sozinho, em até **10 segundos**
  depois da mudança no servidor, sem o cliente recarregar a tela. A barra que muda MUST encher com
  uma animação curta.
- **FR-006**: Junto das barras, a tela MUST mostrar o nome da etapa atual e o tempo estimado de
  entrega vindo do servidor (o mesmo da 008).
- **FR-007**: Abaixo das barras, a tela MUST listar os produtos do pedido, cada um com foto,
  nome, tamanho (P/M/G com ml), quantidade e preço, e um resumo com subtotal, desconto, taxa de
  entrega, total (sempre em R$, padrão brasileiro), forma de pagamento, endereço de entrega,
  número e data do pedido. (022) O desconto MUST mostrar o código do cupom. (023) Cada produto
  MUST mostrar o resumo da personalização (leite, açúcar, adicionais e observação).
- **FR-008**: Os itens e valores MUST ser os **do momento da compra**, mesmo que o produto ou o
  preço mudem depois no cardápio.
- **FR-009**: Dados de cartão MUST aparecer só como bandeira e 4 últimos dígitos (007 FR-012 e
  011).
- **FR-010**: Quando o pedido chega a "Estamos na porta", a tela MUST tocar a animação
  **`delivery_at_door`**: o café passando da 003 (`coffee_pass`, a mesma onda líquida do pagamento
  aprovado) com uma **motinha** andando sobre a onda, seguida da mensagem **"Seu café está na
  porta!"**. A animação MUST ser separada e substituível como as demais (003, FR-005).
- **FR-011**: A animação da porta MUST tocar **uma única vez por pedido**: na mudança de status
  com a tela aberta ou na primeira abertura da tela depois dela. Depois disso, a tela abre direto
  no estado final.
- **FR-012**: A animação da porta MUST ter o som de **buzininha** de moto, macio, sincronizado com
  a motinha pela linha do tempo única da 012 (FR-014), com tolerância de ±50 ms, e seguir as
  regras de som da 012 (família `entrega`, silencioso, "Sons do app" e créditos).
- **FR-013**: A tela MUST ter o botão **"Acompanhar pedido"**, que abre o **mapa da 008** do mesmo
  pedido; voltar do mapa MUST retornar a esta tela. O botão MUST aparecer só em pedidos com
  entrega em andamento.
- **FR-014**: A tela MUST ter um botão **"Chat"** (~~"Chat (em breve)" desativado, espaço
  reservado~~ → **029**, 2026-12-02): desativado até "Saiu para entrega", ativo até o pedido ser
  concluído ou cancelado e só leitura depois. A conversa, as mensagens e a tela de chats do ADM
  são definidas na 029.
- **FR-015**: Pedidos com pagamento recusado ou estornado MUST mostrar o status final no lugar
  das barras ("Pagamento recusado" / "Pagamento estornado"), com os itens e o resumo.
- **FR-016**: Pedidos **para retirada** MUST mostrar **3 barras**: "Pedido confirmado",
  "Preparação" e "Pronto para retirada", sem a animação da porta, sem o botão "Recebi meu café"
  e com o mapa (se aberto) só com a loja e "Retire aqui" (008). O pedido retirado mostra as 3
  barras cheias e "Pedido retirado".
- **FR-017**: A tela MUST ser aberta pelo botão "Acompanhar pedido" do resultado do pagamento
  aprovado (003) e pelo toque em qualquer pedido do histórico do perfil (010).
- **FR-018**: Loading e erros MUST seguir a 004: "Carregando seu pedido…" em tela inteira na
  abertura; falha numa atualização com a tela aberta mostra só um aviso discreto, mantendo o
  último status.
- **FR-019**: A tela MUST seguir o Design System (tokens, temas claro e escuro) e a arquitetura
  de cenas MVVM (constitution, princípios I a IV). Os textos MUST vir da ViewModel.
- **FR-020**: A tela, as etapas, a animação da porta e o botão de chat (029) MUST estar
  documentados no README (lista de telas) e em `docs/ASSETS.md` (animação e som).
- **FR-021**: Na etapa "Estamos na porta", a tela MUST mostrar o botão **"Recebi meu café"**. Ao
  tocar, o app MUST confirmar ao cliente ("Pedido entregue. Bom café!") e o servidor MUST guardar
  a confirmação do cliente, ainda aguardando a do entregador.
- **FR-022**: O lado do entregador MUST poder marcar o pedido como: **entregue** ("Cliente
  recebeu"), **cliente ausente** ou **recusado** (~~não entregue~~ e ~~cliente não atendeu~~ →
  "cliente ausente", 2026-12-02). ~~Nesta versão não há app do entregador~~ → as marcações vêm do
  **Painel do entregador (028)**; as **operações de demonstração** do servidor continuam para
  testes, documentadas em `docs/SIMULACOES.md`.
- **FR-023**: O pedido MUST ficar **concluído** quando cliente e entregador confirmam a entrega.
  Quando só o entregador confirma, o cliente MUST ver "Pedido entregue" (outra pessoa pode ter
  recebido) e ainda pode confirmar.
- **FR-024**: Se o cliente confirmou e o entregador não confirmar em até **1 hora**, o servidor
  MUST concluir o pedido só com a confirmação do cliente. Se o pedido ficar em "Estamos na porta"
  por mais de **1 hora** sem nenhuma confirmação, o servidor MUST marcá-lo como entregue. Se só
  o entregador confirmou e o cliente não confirmar em 1 hora, o pedido MUST ser concluído com a
  confirmação do entregador (assumido, como espelho da primeira regra).
- **FR-025**: Se o cliente confirmou e o entregador marcar **cliente ausente** (~~não entregue~~), o servidor MUST
  colocar o pedido em **"validação humana necessária"**. O cliente MUST NOT ver a marcação do
  entregador nesse caso; para ele, o pedido continua "Pedido entregue".
- **FR-026**: Se o entregador marcar **cliente ausente** (sem confirmação do cliente), o pedido
  MUST NOT ser cancelado na hora (~~cancelado e estornado~~, mudado em 2026-12-02 com a 028): ele
  entra na fila de análise humana (grupo 2), o cliente MUST ver "O entregador não encontrou você no
  endereço. Ele vai tentar de novo em breve." e o entregador pode tentar de novo. Se o ADM (025)
  decidir cancelar, o valor MUST ser estornado (fluxo da 007, regra da FR-027a) e o cliente MUST ver
  "Não encontramos você no endereço. O valor foi estornado." A decisão do ADM prevalece sobre a
  marcação do entregador.
- **FR-027**: Se o entregador marcar **recusado** (o cliente recusou na porta), o pedido MUST ser
  cancelado, o valor MUST ser devolvido e o cliente MUST ver "Pedido recusado. Consulte nossas
  políticas de reembolso." O app MUST NOT ter um botão para o cliente recusar o pedido.
- **FR-027a** (025, 2026-12-02): Nos cancelamentos da FR-026 (decididos pelo ADM) e da FR-027, o valor devolvido MUST
  seguir a regra da 017 para "depois do preparo" (produtos menos a **taxa de cancelamento
  configurada** pelo ADM na 025; a taxa de entrega fica retida), salvo decisão "Estornar tudo" na
  revisão do ADM (025).
- **FR-028**: O servidor MUST manter uma **fila de análise humana**, na ordem de prioridade:
  1 divergência entre cliente e entregador · 2 pedido não recebido (cliente ausente,
  com nova tentativa possível, ou recusado) · 3 aguardando confirmação. ~~O painel de ADM que mostra essa fila está fora do
  escopo (a definir)~~ → a fila é mostrada e decidida na **025** (ADM, revisão de pedidos,
  2026-12-02); a operação de demonstração continua para testes.
- **FR-029**: Cancelamentos e estornos desta feature MUST aparecer na tela no lugar das barras,
  como em FR-015, com o motivo de FR-026 ou FR-027.
- **FR-030**: (017) A tela MUST receber o botão **"Cancelar pedido"** e a situação do reembolso
  definidos na 017. A mensagem "Consulte nossas políticas de reembolso." (FR-027) MUST levar ao
  texto de políticas da 017.
- **FR-031**: (018) A tela MUST receber os botões **"Baixar comprovante"** e **"Nota fiscal"**
  (NFC-e simulada, PDF e XML) definidos na 018, em todo pedido com pagamento aprovado.
- **FR-032**: (019) Em pedidos recebidos, a tela MUST ter o botão **"Avaliar pedido"** e o cartão
  "Avalie seu pedido" enquanto houver algo sem avaliar, levando à tela de avaliação da 019.

### Key Entities

- **Pedido**: número, data, itens, tipo de entrega (entrega ou retirada), endereço, forma de
  pagamento, resumo de valores, status atual, tempo estimado e se a animação da porta já foi
  vista.
- **Confirmação de entrega**: quem confirmou (cliente, entregador), quando, a marcação do
  entregador (entregue, cliente ausente, recusado; ~~não entregue, não atendeu~~), as tentativas e como o pedido foi
  encerrado (pelos dois, só pelo cliente após 1 h, por prazo sem confirmação, cancelado).
- **Item da fila de análise humana**: pedido, motivo (divergência, não recebido, aguardando
  confirmação), prioridade e data de entrada; visível só pelo lado da loja.
- **Etapa do pedido**: nome exibido, ordem (1 a 5) e estado (cheia, atual, vazia); vem do status
  do pedido no servidor.
- **Item do pedido**: produto, foto, tamanho com ml, quantidade e preço do momento da compra.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Em teste com usuários, 90% dizem em que etapa está o pedido em menos de 5 segundos
  depois de abrir a tela.
- **SC-002**: Em 100% dos avanços de status com a tela aberta, a barra certa enche em até 10
  segundos, sem o cliente recarregar.
- **SC-003**: Em 100% dos pedidos, os itens, a quantidade e o total da tela são iguais aos do
  carrinho no momento da compra.
- **SC-004**: A animação da porta toca exatamente **1 vez** por pedido, e a buzininha cai no seu
  marco com tolerância de ±50 ms no teste de sincronia (012, FR-015).
- **SC-005**: O cliente chega ao mapa do pedido com **1 toque** a partir desta tela, e volta a
  ela com 1 toque.
- **SC-006**: Nenhum dado de cartão além da bandeira e dos 4 últimos dígitos aparece na tela
  (0 ocorrências em teste).
- **SC-007**: Nos testes de todos os caminhos de encerramento (US5), 100% terminam no estado previsto:
  concluído, entregue por prazo, validação humana necessária ou cancelado com estorno.
- **SC-008**: Em 100% das divergências, o cliente vê "Pedido entregue" e a marcação do entregador
  aparece 0 vezes para ele.

## Assumptions

- Depende das features 001 (estados do pedido e rota de detalhe no contrato), 002 (servidor e
  avanço de status), 003 (`coffee_pass`), 004 (loading e erros), 007 (pedido), 008 (mapa) e 012
  (sons); é usada pela 010 (histórico). Entra como **016**, sem renumerar, na **onda 5**, com a 008
  (ver `specs/ONDAS.md`).
- A tela atual de acompanhamento (`order_tracking`, com o mapa) segue como a tela do mapa da 008;
  esta é uma cena nova.
- Atualização do status: o app pergunta ao servidor a cada poucos segundos enquanto a tela está
  aberta (o meio exato fica para o plano); notificações fora do app estão **fora do escopo**.
  As notificações **dentro do app** (sino na Home e aviso curto no topo) são definidas na
  **020**, para cada mudança de etapa e cancelamento deste pedido.
- O texto pedido "Seu Café Está na porta" foi escrito como **"Seu café está na porta!"**, no
  padrão de maiúsculas das outras mensagens do app.
- Linha do tempo de referência da animação da porta (o plano pode ajustar, mudando animação e
  som juntos; registrada na 012, FR-014): 0 ms o café e a motinha começam a passar (líquido
  passando e um ronco baixo de moto, assumido) · 750 e 950 ms buzininha ("bi-bi"),
  quando a motinha cruza o meio da tela · 1900 ms o café termina de passar e a mensagem aparece.
- ~~Chat com o entregador~~ (→ **029**), ~~painel de ADM da loja (incluindo a tela da fila de análise humana)~~
  (→ definido nas specs **024–027**, 2026-12-02), ~~app do entregador~~ (→ Painel do entregador, **028**) e avaliar o entregador separadamente
  estão **fora do escopo**. ~~Avaliar a
  entrega~~ → definido na **019** (avaliação da experiência do pedido). ~~Comprovante em arquivo~~ →
  definido na **018** (2026-12-02): botões "Baixar comprovante" e "Nota fiscal" nesta tela.
  ~~Cancelar o pedido pelo cliente~~ → definido na **017** (2026-12-02): botão "Cancelar pedido"
  nesta tela enquanto o pedido não está em rota, com reembolso só dos produtos.
- Os prazos de 1 hora valem no uso normal; no modo de demonstração eles podem ser encurtados por
  configuração do servidor, para testar sem esperar (valor no plano).
- ~~O texto das "políticas de reembolso" ainda não existe~~ → definido na 017 (Políticas de
  cancelamento e reembolso).
- ~~O "não entregue" genérico (FR-025) só se aplica quando o cliente já confirmou~~ → (028) só
  existem "cliente recebeu", "cliente ausente" e "recusado"; "cliente ausente" com o cliente já
  confirmado é divergência.
- As prévias visuais (01–04) não mostram esta tela e não foram alteradas.
