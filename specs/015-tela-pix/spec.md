# Feature Specification: Tela do Pix com QR Code e Chave Copia e Cola

**Feature Branch**: `015-tela-pix` (sem branch git; diretório `specs/015-tela-pix`)

**Created**: 2026-12-02

**Status**: Draft

**Onda**: 4 — ver [ONDAS.md](../ONDAS.md)

**Padrão visual**: prévia 04, grupo 3 (pagamento); a tela do Pix usa os tokens e componentes do DS — ver [ONDAS.md](../ONDAS.md), regra 8

**Input**: User description: "Para o menu de pagamento, será adicionada mais uma tela para exibir o
código QR e a chave Pix com um botão de copiar rápido, e o sistema, quando concluído, irá para a
aba de confirmação/negação de pagamento."

> **Ordem de implementação:** recebe o número **015** sem renumerar, mas é feita junto da **007**
> (pagamento), porque detalha a etapa do Pix que a 007 já prevê ("para Pix, vê um código fictício
> para pagar"). Usa as telas de resultado da 003 e as regras de som da 012. **Onda 4**, com a 007;
> o som entra na onda 8 (ver `specs/ONDAS.md`).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Pagar com Pix pelo QR Code ou pela chave (Priority: P1)

O cliente escolhe Pix na tela de pagamento e toca em "Fazer pedido". Abre a tela do Pix com o
valor, o QR Code, o código Pix "copia e cola" e um botão "Copiar código". Ele copia com um toque
(ou mostra o QR para outro aparelho) e a tela fica aguardando o pagamento, com o tempo restante.
Quando o banco simulado confirma, o app vai sozinho para a tela de resultado.

**Why this priority**: é o pedido principal e a forma de pagamento mais usada no Brasil.

**Independent Test**: fazer um pedido com Pix, ver QR, código e valor, tocar em "Copiar código",
colar o texto em outro lugar e conferir que é igual ao exibido; esperar a confirmação simulada e
ver a tela de pagamento aprovado.

**Acceptance Scenarios**:

1. **Given** o pagamento com Pix escolhido, **When** o cliente toca em "Fazer pedido", **Then** o
   servidor cria o pedido como pendente e o app abre a tela do Pix com: valor em R$, QR Code,
   código "copia e cola", botão "Copiar código", tempo restante e a etiqueta "Demonstração".
2. **Given** a tela do Pix, **When** o cliente toca em "Copiar código", **Then** o código vai para a
   área de transferência e aparece a confirmação "Código copiado!" por cerca de 2 segundos; tocar
   de novo copia de novo.
3. **Given** a tela do Pix aberta, **When** o banco simulado confirma o pagamento, **Then** o app
   sai sozinho da tela do Pix para a tela de **pagamento aprovado** (003), sem o cliente tocar em
   nada.
4. **Given** a tela do Pix aberta, **When** o banco simulado nega o pagamento (cenário "sempre
   recusa" da 007), **Then** o app vai sozinho para a tela de **pagamento recusado** (003).

---

### User Story 2 - Pix expirado ou cancelado (Priority: P2)

Se o cliente não paga dentro do prazo, o Pix expira e ele pode gerar um novo ou escolher outra
forma de pagamento. Ele também pode desistir antes do prazo.

**Why this priority**: todo Pix de cobrança tem validade; sem isso o pedido ficaria pendente para
sempre.

**Independent Test**: abrir a tela do Pix, deixar o tempo acabar (ou usar o atalho de demonstração
que encurta o prazo) e ver a tela de Pix expirado; gerar um novo Pix e ver um código diferente.

**Acceptance Scenarios**:

1. **Given** o tempo restante zerado sem pagamento, **When** o prazo acaba, **Then** o app mostra
   a tela de resultado não concluído (003, `payment_failure`) com "O Pix expirou. Nenhum valor foi
   cobrado." e os botões "Gerar novo Pix" e "Voltar ao carrinho".
2. **Given** a tela de Pix expirado, **When** o cliente toca em "Gerar novo Pix", **Then** recebe
   um código e um QR novos, com o prazo reiniciado, para o mesmo pedido.
3. **Given** a tela do Pix, **When** o cliente toca em "Escolher outra forma de pagamento",
   **Then** confirma a desistência, o Pix é cancelado no servidor e ele volta ao pagamento com o
   carrinho mantido.

---

### User Story 3 - Voltar ao Pix depois de sair do app (Priority: P2)

O cliente copia o código, sai do app para abrir o app do banco e volta. A tela do Pix continua de
onde parou, com o tempo restante certo, ou já mostra o resultado se o pagamento foi confirmado
enquanto ele estava fora.

**Why this priority**: copiar e ir ao app do banco é o uso real do "copia e cola"; o app não pode
perder o Pix nessa ida e volta.

**Independent Test**: copiar o código, mandar o app para segundo plano por 30 segundos e voltar;
ver o mesmo Pix com o tempo descontado; repetir deixando a confirmação simulada acontecer fora do
app e ver o resultado ao voltar.

**Acceptance Scenarios**:

1. **Given** o app em segundo plano durante o Pix, **When** o cliente volta, **Then** vê o mesmo
   código e o tempo restante atualizado pelo servidor.
2. **Given** o pagamento confirmado enquanto o app estava fora, **When** o cliente volta, **Then**
   vai direto para a tela de resultado.
3. **Given** o app fechado e aberto de novo com um Pix pendente e no prazo, **When** o cliente
   abre o pedido (ou o carrinho), **Then** é levado de volta à tela do Pix.

### Edge Cases

- **Tocar em "Fazer pedido" duas vezes**: gera um só Pix (identificador único por tentativa, 007
  FR-007).
- **Sem internet na tela do Pix**: vale a tela de sem internet (004); ao voltar a rede, o app
  consulta o servidor e mostra o estado atual do Pix (aguardando, pago ou expirado).
- **Servidor não responde** na tela do Pix: vale a tela de fora do ar (004); o Pix continua valendo
  no servidor e o prazo continua correndo.
- **Copiar falha** (área de transferência indisponível): o app mostra "Não foi possível copiar.
  Toque e segure o código para copiar." e o código fica selecionável.
- **Pagamento confirmado no último segundo** do prazo: vale o que o servidor registrou primeiro;
  nunca aparecem as duas telas (aprovado e expirado).
- **Preço mudou** antes de gerar o Pix: vale o valor recalculado pelo servidor (007), mostrado na
  tela do Pix.
- **Tela pequena ou fonte grande**: o QR continua inteiro e legível, e o código pode ser rolado.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Ao confirmar um pedido com Pix, o app MUST abrir a **tela do Pix**, nos temas do app,
  com: valor total em R$, **QR Code**, **código Pix "copia e cola"** por extenso, botão **"Copiar
  código"**, **tempo restante**, situação "Aguardando pagamento…", a etiqueta **"Demonstração"** e
  o link "Escolher outra forma de pagamento".
- **FR-002**: O QR Code, o código e o prazo MUST ser **gerados pelo servidor** (princípio V); o QR
  exibido MUST representar exatamente o mesmo código mostrado e copiado.
- **FR-003**: O botão "Copiar código" MUST copiar o código inteiro com **um toque**, mostrar
  "Código copiado!" por cerca de 2 segundos e poder ser usado de novo; o próprio código também
  MUST poder ser selecionado e copiado à mão.
- **FR-004**: O Pix é **simulado** (constitution, princípio VII): o código MUST seguir o formato
  de um Pix "copia e cola", mas com dados de demonstração que **não podem ser pagos de verdade**
  em nenhum banco, e a tela MUST deixar isso claro com a etiqueta "Demonstração".
- **FR-005**: Enquanto a tela estiver aberta, o app MUST acompanhar a situação do Pix no servidor
  e, quando o pagamento for **confirmado** ou **negado**, MUST sair sozinho para a tela de
  resultado correspondente da 003 (`payment_success` ou `payment_failure`), com a mesma animação,
  sons (012) e botões já definidos.
- **FR-006**: A confirmação simulada MUST acontecer **sozinha** depois de um tempo curto e
  aleatório, seguindo os cenários da 007 (FR-008: "sempre recusa", "sempre aprova" e 80% de
  aprovação). Para apresentações, a tela MUST ter o atalho de demonstração "Simular pagamento
  agora", documentado e removível.
- **FR-007**: O Pix MUST ter **prazo de validade** (padrão: 10 minutos), mostrado em contagem
  regressiva que vem do servidor. Ao expirar sem pagamento, o pedido fica não pago, nada é
  cobrado e o app mostra a tela de resultado não concluído com "O Pix expirou. Nenhum valor foi
  cobrado." e os botões "Gerar novo Pix" e "Voltar ao carrinho".
- **FR-008**: "Gerar novo Pix" MUST criar um código novo para o **mesmo pedido**, com o prazo
  reiniciado; o código anterior MUST deixar de valer.
- **FR-009**: "Escolher outra forma de pagamento" MUST pedir confirmação, cancelar o Pix no
  servidor e voltar à tela de pagamento com o carrinho mantido.
- **FR-010**: Sair e voltar ao app (segundo plano ou reabertura) MUST NOT perder o Pix: o app
  retoma a tela com o tempo restante do servidor ou vai direto ao resultado, se ele já saiu.
- **FR-011**: Um Pix pago MUST NOT ser pago de novo, e um pedido MUST ter no máximo um Pix válido
  por vez.
- **FR-012**: A espera do Pix MUST NOT usar a regra de tempo limite do banco da 007 (15 s) nem o
  loading de tela inteira da 004: a tela do Pix é a própria espera, e vale o prazo do FR-007.
- **FR-013**: As novas situações e erros (Pix expirado, Pix cancelado, falha ao copiar) MUST entrar
  no contrato (001), no catálogo da 004 e em `docs/SIMULACOES.md` (como a confirmação é simulada,
  o tempo, o atalho de demonstração e **como trocar por um Pix real**).
- **FR-014** (020): Se o cliente sair da tela do Pix com ele pendente, o servidor MUST criar a
  notificação "Seu Pix expira em 2 minutos" 2 minutos antes de expirar (só se continuar
  pendente), que leva de volta a esta tela; com o cliente nesta tela, o aviso curto não aparece.

### Key Entities

- **Cobrança Pix**: pedido, valor, código "copia e cola", imagem do QR, prazo de validade,
  situação (aguardando, pago, negado, expirado, cancelado), data de criação e de conclusão, e o
  identificador único da tentativa.
- **Pedido** (007): passa a ter a cobrança Pix ativa, quando a forma for Pix.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Em 100% dos testes, o texto copiado pelo botão é idêntico ao código exibido e ao
  conteúdo lido do QR.
- **SC-002**: Copiar o código exige **1 toque**, e a confirmação "Código copiado!" aparece em menos
  de meio segundo.
- **SC-003**: Depois da confirmação simulada, a tela de resultado aparece em até 3 segundos, sem
  nenhum toque do cliente.
- **SC-004**: 0 pedidos pagos duas vezes e 0 Pix ativos ao mesmo tempo para o mesmo pedido.
- **SC-005**: Em 100% das idas e voltas ao app durante o Pix, o mesmo código e o tempo restante
  correto são mostrados.
- **SC-006**: Em teste com usuários, 90% encontram e usam o botão de copiar em menos de 5 segundos.
- **SC-007**: 0 códigos de demonstração podem ser pagos de verdade em um banco.

## Assumptions

- Depende de 001 (contrato), 002 (servidor), 003 (telas de resultado), 004 (catálogo), 007
  (pagamento, cenários e idempotência) e 012 (sons).
- Prazo padrão do Pix: **10 minutos**; tempo da confirmação simulada: **entre 5 e 15 segundos**
  depois de abrir a tela. Valores a confirmar no plano.
- O código de demonstração segue o formato do Pix "copia e cola" (BR Code), com uma chave
  aleatória fictícia e o recebedor "Coffee Shop Demonstração"; a forma de garantir que ele não
  seja pagável é definida no plano.
- Gerar o QR no app pode exigir um pacote; o QR deve preferencialmente vir pronto do servidor,
  para não abrir exceção ao princípio X. A decisão fica para o `/speckit-plan`.
- O som do botão "Copiar código" segue a 012 (tipo `selecao`, local `carrinho`), e a ida para o
  resultado usa as transições e sons da 003/012.
- Pix real (gateway de verdade) continua fora do escopo, como "a definir".
