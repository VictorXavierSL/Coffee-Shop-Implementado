# Feature Specification: Cancelar Pedido

**Feature Branch**: `017-cancelar-pedido` (sem branch git; diretório `specs/017-cancelar-pedido`)

**Created**: 2026-12-02

**Status**: Draft

**Onda**: 5 — ver [ONDAS.md](../ONDAS.md)

**Padrão visual**: prévia 04 não mostra estas telas: usar os tokens e componentes do DS no mesmo estilo — ver [ONDAS.md](../ONDAS.md), regra 8

**Input**: User description: "Cancelar pedido: na tela de detalhamento terá um botão de cancelar
pedido, que só pode ficar disponível caso o pedido não esteja em rota de entrega, onde ele deverá
confirmar que deseja cancelar. Tocando uma animação de café derramando triste, dizendo que o
pedido foi cancelado com sucesso. A API deve computar isso e deve esperar para dar a opção de
reembolsar o pedido com apenas o valor do produto. O usuário deve ser avisado ao finalizar o
pedido que, caso cancele, o valor de entrega não será reembolsado. (Como a última spec já definiu
muita coisa, use-a como prioridade nas divergências com esta, mas pergunte quando tiver dúvidas.)"

## Clarifications

### Session 2026-12-02 (antes da escrita da spec)

- Q: Divergência com a 016, que deixava "cancelar o pedido pelo cliente" fora do escopo? → A: A
  016 tem prioridade em tudo o que já define (etapas, confirmação dupla, cancelamentos pelo
  entregador); esta spec só **acrescenta** o cancelamento pelo cliente, que a 016 tinha deixado
  para depois.
- Q: Como funciona o reembolso depois do cancelamento? → A: O servidor registra o cancelamento e,
  quando o banco simulado o confirma, a tela do pedido mostra o botão **"Solicitar reembolso de
  R$ X"**. O cliente toca e o estorno segue o fluxo da 007.
- Q: Até quando um pedido para retirada pode ser cancelado? → A: Em "Pedido confirmado" e
  "Preparação"; some em "Pronto para retirada". As políticas MUST informar a taxa de
  cancelamento de **10% do valor dos produtos**, que vale também para a entrega (onde, além dela,
  a taxa de entrega não é devolvida).
- Q: Quando a taxa de 10% entra? → A: **Depois que o preparo começa.** Em "Pedido confirmado", o
  reembolso é de 100% dos produtos; em "Preparação" e "Aguardando entregador", de 90% dos
  produtos. Na entrega, a taxa de entrega nunca é devolvida.
- Q: A animação é a mesma do erro "algo deu errado"? → A: **Não**, é uma versão própria,
  `order_cancelled`, para não parecer uma falha.

### Session 2026-12-02 (clarify)

- Q: O pagamento em dinheiro vale para entrega? → A: ~~Não, dinheiro só na retirada~~ →
  substituída pela resposta abaixo.
- Q: O dinheiro continua na retirada? → A: **Não. O dinheiro sai das formas de pagamento do
  app.** Na retirada, um cliente que pague em dinheiro e não apareça deixa o café pronto sem como
  cobrar a taxa de 10% sem cobrar pelo sistema. Todo pedido é pago por Pix ou cartão, então todo
  cancelamento tem reembolso. Ajustadas também a 007 e a 004.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Cancelar um pedido que ainda não saiu (Priority: P1)

Na tela de detalhamento do pedido (016), enquanto o pedido não saiu para entrega, o cliente vê o
botão **"Cancelar pedido"**. Ao tocar, uma janela de confirmação mostra quanto será devolvido e o
que fica retido. Se ele confirmar, o servidor registra o cancelamento, a tela toca a animação do
café derramando triste e mostra **"Pedido cancelado com sucesso."**

**Why this priority**: é o pedido do usuário; sem isso, quem desistiu não tem saída pelo app.

**Independent Test**: fazer um pedido com entrega, abrir o detalhamento em "Preparação", tocar em
"Cancelar pedido", conferir os valores na janela, confirmar e ver a animação, a mensagem e o
pedido como cancelado; avançar outro pedido até "Saiu para entrega" e ver que o botão sumiu.

**Acceptance Scenarios**:

1. **Given** um pedido com entrega em "Pedido confirmado", "Preparação" ou "Aguardando
   entregador", **When** o cliente abre o detalhamento, **Then** vê o botão "Cancelar pedido".
2. **Given** um pedido em "Saiu para entrega" ou depois, **When** o cliente abre o detalhamento,
   **Then** o botão "Cancelar pedido" não aparece.
3. **Given** o cliente tocou em "Cancelar pedido", **When** a janela de confirmação abre, **Then**
   ela mostra "Cancelar este pedido?", o valor que será devolvido, o que fica retido (taxa de
   entrega e, se houver, a taxa de cancelamento de 10%), o link "Políticas de cancelamento e
   reembolso" e os botões "Sim, cancelar" e "Manter pedido".
4. **Given** a janela aberta, **When** o cliente toca em "Manter pedido", **Then** a janela fecha
   e nada muda.
5. **Given** a janela aberta, **When** o cliente toca em "Sim, cancelar" e o servidor confirma,
   **Then** a animação `order_cancelled` toca em tela inteira e termina com "Pedido cancelado com
   sucesso.", e o pedido aparece como cancelado no detalhamento.
6. **Given** um pedido para retirada, **When** está em "Pedido confirmado" ou "Preparação",
   **Then** o botão aparece; em "Pronto para retirada", não.

---

### User Story 2 - Solicitar o reembolso dos produtos (Priority: P1)

Depois que o cancelamento é confirmado pelo servidor e pelo banco simulado, o detalhamento do
pedido mostra o botão **"Solicitar reembolso de R$ X"**, com o valor só dos produtos (menos a
taxa de cancelamento, se o preparo já tinha começado). O cliente toca e o estorno é feito pelo
fluxo da 007; a tela passa a mostrar "Reembolso solicitado" e, depois, "Reembolsado".

**Why this priority**: o dinheiro de volta é a outra metade do cancelamento.

**Independent Test**: cancelar um pedido de R$ 30,00 em produtos e R$ 5,00 de entrega em "Pedido
confirmado" e ver "Solicitar reembolso de R$ 30,00"; cancelar outro igual em "Preparação" e ver
R$ 27,00; tocar e ver o estorno concluído.

**Acceptance Scenarios**:

1. **Given** um pedido cancelado em "Pedido confirmado", **When** o servidor confirma o
   cancelamento, **Then** o detalhamento mostra "Solicitar reembolso de R$ X" com 100% do valor
   pago pelos produtos, sem a taxa de entrega.
2. **Given** um pedido cancelado em "Preparação" ou "Aguardando entregador", **When** o botão
   aparece, **Then** o valor é 90% do valor pago pelos produtos, e a tela mostra a taxa de
   cancelamento retida.
3. **Given** o cancelamento ainda processando, **When** o cliente olha o detalhamento, **Then** vê
   "Processando o cancelamento…" e o botão de reembolso ainda não aparece.
4. **Given** o botão de reembolso, **When** o cliente toca, **Then** o estorno segue o fluxo da 007
   (pendente → estornado), a tela mostra "Reembolso solicitado" e depois "Reembolsado: R$ X".
5. **Given** o reembolso já solicitado, **When** o cliente toca de novo ou repete por falha de
   rede, **Then** nenhum segundo estorno é feito (idempotência).
6. **Given** qualquer pedido cancelado (todos são pagos por Pix ou cartão), **When** o servidor
   confirma o cancelamento, **Then** sempre há um botão de reembolso com o valor da FR-006.

---

### User Story 3 - Aviso ao finalizar o pedido (Priority: P2)

Antes de tocar em "Fazer pedido", o cliente vê um aviso de que, se cancelar, a taxa de entrega
não será devolvida e, depois que o preparo começar, 10% do valor dos produtos fica retido.

**Why this priority**: o cliente precisa saber das regras antes de pagar; vem depois do
cancelamento em si.

**Independent Test**: abrir a tela completa do pedido (007) com entrega e com retirada e conferir
o aviso e o link das políticas em cada uma.

**Acceptance Scenarios**:

1. **Given** um pedido com entrega na tela completa do pedido, **When** o cliente chega ao botão
   "Fazer pedido", **Then** vê, logo acima, "Se você cancelar, a taxa de entrega não será
   reembolsada. Depois que o preparo começar, 10% do valor dos produtos fica retido." e o link
   "Políticas de cancelamento e reembolso".
2. **Given** um pedido para retirada, **When** o cliente chega ao botão, **Then** o aviso fala só
   da taxa de 10% depois do início do preparo.
3. **Given** o link, **When** o cliente toca nele, **Then** abre o texto das políticas e, ao
   voltar, o pedido continua como estava.

---

### User Story 4 - Ler as políticas de cancelamento e reembolso (Priority: P3)

Um texto simples, nos temas do app, explica quando dá para cancelar, quanto é devolvido em cada
etapa, as taxas retidas, como e quando o reembolso cai, e os cancelamentos feitos pelo entregador
(016). É aberto pelo aviso do pedido, pela janela de confirmação e pela mensagem "Pedido recusado.
Consulte nossas políticas de reembolso." da 016.

**Why this priority**: dá transparência às regras, mas o cancelamento funciona sem ele.

**Independent Test**: abrir as políticas pelos três caminhos e conferir que as regras do texto
são as mesmas da janela de confirmação.

**Acceptance Scenarios**:

1. **Given** qualquer um dos três links, **When** o cliente toca, **Then** abre o mesmo texto de
   políticas.
2. **Given** o texto, **When** o cliente o lê, **Then** encontra a tabela de etapas e valores
   devolvidos da FR-006 e a etiqueta "Demonstração".

### Edge Cases

- O cliente confirma o cancelamento no momento em que o pedido muda para "Saiu para entrega": o
  servidor recusa e o app mostra "Seu pedido já saiu para entrega e não pode mais ser cancelado."
  O pedido segue normalmente (016).
- O pedido muda de etapa com a janela aberta (ex.: de "Pedido confirmado" para "Preparação"): o
  valor do reembolso na janela é atualizado antes da confirmação; o servidor sempre usa a etapa
  do momento em que recebe o pedido de cancelamento.
- Sem internet ao confirmar: vale a `no_internet` (004); o cancelamento só conta depois que o
  servidor o recebe, sem cancelar duas vezes.
- Servidor não responde ao confirmar: `server_down` (004); ao tentar de novo, o mesmo pedido de
  cancelamento é repetido (idempotência).
- Cancelamento recusado pelo banco simulado: o pedido fica cancelado, o botão de reembolso não
  aparece, e a tela mostra "Não foi possível processar o reembolso agora. Tente mais tarde." com
  "Tentar de novo".
- Pedido em análise humana (016) ou já cancelado pelo entregador: sem botão de cancelar.
- Pedido pago por Pix ainda pendente (015): cancelar a tela do Pix não é esta feature; esta só
  vale para pedidos com pagamento aprovado.
- Desconto: o reembolso usa o valor **pago** pelos produtos (depois do desconto). (022) O cupom
  usado volta a "Disponível" se ainda estiver na validade. (023) Os adicionais pagos entram no
  valor dos produtos.
- Arredondamento: valores sempre em R$ com 2 casas, arredondados para o centavo mais próximo.
- Sons desligados ou reduzir movimento: a animação aparece sem som, ou é trocada por um
  esmaecimento até a mensagem (como na 016).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: A tela de detalhamento do pedido (016) MUST mostrar o botão **"Cancelar pedido"**
  só enquanto o pedido não está em rota: com entrega, em "Pedido confirmado", "Preparação" e
  "Aguardando entregador"; para retirada, em "Pedido confirmado" e "Preparação".
- **FR-002**: O botão MUST abrir uma **janela de confirmação** com o valor a devolver, o que fica
  retido, o link das políticas e os botões "Sim, cancelar" e "Manter pedido". O cancelamento MUST
  acontecer só depois de "Sim, cancelar".
- **FR-003**: O **servidor** MUST decidir se o cancelamento é permitido, pela etapa do pedido no
  momento em que recebe o pedido, e MUST calcular os valores (constitution, princípio V). O app
  MUST NOT calcular o reembolso por conta própria; ele mostra o que o servidor devolve.
- **FR-004**: Depois de "Sim, cancelar" e da confirmação do servidor, o app MUST tocar a animação
  **`order_cancelled`** em tela inteira: uma xícara com carinha triste que tomba devagar e derrama
  o café, sem a queda do erro `coffee_spilled`, terminando com **"Pedido cancelado com
  sucesso."** e os botões "Ver pedido" e "Voltar ao cardápio". A animação MUST ser separada e
  substituível (003, FR-005).
- **FR-005**: A animação MUST ter som sincronizado pela linha do tempo única da 012 (FR-014), com
  tolerância de ±50 ms, macio e triste, sem soar como erro.
- **FR-006**: O valor do reembolso MUST seguir esta regra:

  | Tipo | Etapa no cancelamento | Devolvido | Retido |
  |---|---|---|---|
  | Entrega | Pedido confirmado | 100% do valor pago pelos produtos | Taxa de entrega |
  | Entrega | Preparação ou Aguardando entregador | 90% do valor pago pelos produtos | Taxa de entrega + 10% dos produtos |
  | Retirada | Pedido confirmado | 100% do valor pago pelos produtos | — |
  | Retirada | Preparação | 90% do valor pago pelos produtos | 10% dos produtos |

- **FR-006a** (025, 2026-12-02): Os **10%** e a **taxa de entrega** da FR-006 MUST vir da
  configuração de taxas do ADM (025): ~~10% fixo~~ → taxa de cancelamento configurável (0% a 50%,
  padrão 10%). Cada pedido usa as taxas do momento da compra, e o aviso da FR-010 e as políticas
  da FR-011 MUST mostrar o valor configurado.
- **FR-007**: Depois que o servidor confirma o cancelamento com o banco simulado, o detalhamento
  MUST mostrar o botão **"Solicitar reembolso de R$ X"**; enquanto isso, "Processando o
  cancelamento…". O botão MUST continuar disponível no pedido até ser usado.
- **FR-008**: O reembolso MUST usar o fluxo de estorno da 007 (pendente → estornado, com chave de
  idempotência), voltar para a mesma forma de pagamento e mostrar "Reembolso solicitado" e depois
  "Reembolsado: R$ X". Repetir o toque MUST NOT gerar um segundo estorno.
- **FR-009**: Como o app **não aceita dinheiro** (007, FR-003), todo pedido é pago por Pix ou
  cartão antes do preparo, e todo cancelamento MUST ter reembolso pela FR-006 e a taxa de
  cancelamento quando o preparo já começou.
- **FR-010**: A tela completa do pedido (007) MUST mostrar, acima de "Fazer pedido", o aviso das
  regras de cancelamento (taxa de entrega não reembolsada, quando houver entrega; 10% depois do
  início do preparo) e o link "Políticas de cancelamento e reembolso".
- **FR-011**: O app MUST ter um texto de **Políticas de cancelamento e reembolso**, aberto pelo
  aviso do pedido, pela janela de confirmação e pela mensagem de pedido recusado da 016, com as
  regras da FR-006, a forma de reembolso, os cancelamentos pelo entregador (016) e a etiqueta
  "Demonstração". O texto MUST vir do servidor, como os demais dados.
- **FR-012**: Um pedido cancelado pelo cliente MUST aparecer no detalhamento (016) com o status
  "Cancelado por você" no lugar das barras, os itens, o resumo e a situação do reembolso, e no
  histórico do perfil (010) com o status "Cancelado".
- **FR-013**: Se o servidor recusar o cancelamento porque o pedido já saiu, o app MUST mostrar
  "Seu pedido já saiu para entrega e não pode mais ser cancelado." e manter o pedido como está.
- **FR-014**: O pedido de cancelamento MUST ser idempotente: repeti-lo (rede instável, toque
  duplo) MUST NOT cancelar duas vezes nem gerar dois reembolsos.
- **FR-015**: O cancelamento pelo cliente MUST NOT entrar na fila de análise humana da 016; os
  cancelamentos e recusas pelo entregador seguem a 016 sem mudança.
- **FR-016**: As regras, as taxas, os textos e a animação MUST estar documentados no README, em
  `docs/SIMULACOES.md` (banco simulado no cancelamento) e em `docs/ASSETS.md` (animação e som).
- **FR-017**: (018) Cancelar um pedido com nota emitida MUST cancelar a nota (evento simulado) e
  o comprovante MUST passar a mostrar "CANCELADO", o valor devolvido e as taxas retidas.

### Key Entities

- **Cancelamento**: pedido, quem cancelou (cliente; os do entregador estão na 016), etapa no
  momento, data, valor dos produtos pago, valor devolvido, taxa de entrega retida, taxa de
  cancelamento retida e situação (processando, confirmado, recusado pelo banco).
- **Reembolso**: cancelamento, valor, forma de pagamento de destino, chave de idempotência e
  situação (disponível, solicitado, reembolsado, falhou).
- **Políticas de cancelamento e reembolso**: texto com versão e data, servido pelo servidor.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: O cliente cancela um pedido em no máximo **2 toques** a partir do detalhamento
  ("Cancelar pedido" e "Sim, cancelar").
- **SC-002**: Em 100% dos testes, o botão "Cancelar pedido" aparece só nas etapas da FR-001 e
  nunca a partir de "Saiu para entrega" (ou "Pronto para retirada").
- **SC-003**: Em 100% dos testes das 4 linhas da FR-006, o valor do botão de reembolso é igual ao
  da regra, ao centavo.
- **SC-004**: 0 reembolsos em dobro em testes com toques repetidos e rede instável.
- **SC-005**: Em teste com usuários, 90% dizem, antes de pagar, que a taxa de entrega não volta se
  cancelarem.
- **SC-006**: A animação `order_cancelled` passa no teste de sincronia da 012 (FR-015) com todos
  os marcos dentro de ±50 ms.

## Assumptions

- Depende das features 001 (rotas de cancelamento, reembolso e políticas no contrato), 002
  (servidor), 003 (animação), 004 (loading e erros), 007 (estorno e aviso no pedido), 012 (som) e
  **016** (detalhamento do pedido, que tem prioridade nas divergências). Entra como **017**, sem
  renumerar, na **onda 5**, com a 016 (ver `specs/ONDAS.md`).
- O banco simulado confirma o cancelamento em 1 a 3 segundos, como o pagamento da 007.
- Linha do tempo de referência da `order_cancelled` (o plano pode ajustar, mudando animação e som
  juntos): 0 ms a xícara com carinha triste começa a inclinar (porcelana rangendo baixinho) ·
  600 ms tomba (tilintar suave) · 800 ms o café começa a derramar devagar (líquido lento) ·
  1800 ms a poça fica completa (nota descendente suave, "triste") · 2000 ms aparece "Pedido
  cancelado com sucesso.".
- O reembolso fica disponível sem prazo para ser solicitado, nesta versão de demonstração.
- Cancelar um Pix ainda não pago (015), cancelar só parte dos itens e o painel de ADM ficam
  **fora do escopo**.
- As prévias visuais (01–04) não mostram esta feature e não foram alteradas.
