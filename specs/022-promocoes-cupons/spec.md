# Feature Specification: Promoções e Cupons de Desconto

**Feature Branch**: `022-promocoes-cupons` (sem branch git; diretório `specs/022-promocoes-cupons`)

**Created**: 2026-12-02

**Status**: Draft

**Onda**: 4 (parte A) e 6 (parte B) — ver [ONDAS.md](../ONDAS.md)

**Padrão visual**: prévia 04 não mostra estas telas: usar os tokens e componentes do DS no mesmo estilo — ver [ONDAS.md](../ONDAS.md), regra 8

**Input**: User description: "Promoções ou cupom. O contrato (001/002) já cita promoções, mas não
há uma tela para elas."

## Clarifications

### Session 2026-12-02 (antes da escrita da spec)

- Q: O que entra em promoções e cupom? → A: **Tela de promoções** (aberta pelo banner da Home),
  **campo de cupom no pagamento** e **cupons na conta** ("Meus cupons", com cupom de boas-vindas
  e cupons salvos das promoções). Promoções automáticas (aplicadas sem código) ficam **fora do
  escopo**: toda promoção vira desconto por meio de um cupom.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Aplicar um cupom no pagamento (Priority: P1)

Na tela completa do pedido (007), o cliente toca em "Adicionar cupom", digita um código (ex.:
`CAFE10`) ou escolhe um de "Meus cupons", e o desconto aparece no resumo antes de pagar.

**Why this priority**: é o jeito de o desconto chegar de fato ao pedido; sem isso, promoções são
só vitrine.

**Independent Test**: com o usuário de demonstração, colocar R$ 30,00 em cafés no carrinho, aplicar
`CAFE10` e ver "Desconto (CAFE10) − R$ 3,00" e o total recalculado; pagar e conferir o desconto
no detalhamento (016) e no comprovante (018).

**Acceptance Scenarios**:

1. **Given** um carrinho com itens, **When** o cliente aplica um cupom válido, **Then** o servidor
   recalcula e o resumo mostra o código, o desconto em R$ e o novo total.
2. **Given** um cupom aplicado, **When** o cliente toca em "Remover", **Then** o desconto sai e o
   total volta ao valor sem cupom.
3. **Given** um cupom inválido, expirado, já usado, de outra conta ou com valor mínimo não
   atingido, **When** o cliente aplica, **Then** vê a mensagem específica (FR-007) e o carrinho
   não muda.
4. **Given** um cupom aplicado, **When** o carrinho muda e deixa de cumprir a regra (ex.: abaixo
   do valor mínimo), **Then** o cupom é removido sozinho com o aviso "O cupom CAFE10 saiu: o
   pedido ficou abaixo de R$ 20,00.".
5. **Given** um cupom aplicado, **When** o pagamento é aprovado, **Then** o cupom fica "Usado"
   naquele pedido.

---

### User Story 2 - Ver as promoções (Priority: P1)

Tocar no banner da Home abre a tela **Promoções**, com os cards das promoções ativas: imagem,
título, regra em linguagem simples, validade e o cupom ligado. Cada card permite **salvar o
cupom** em "Meus cupons" e ver os cafés da promoção.

**Why this priority**: é a tela que falta para o banner que o contrato já tem.

**Independent Test**: tocar no banner, ver a lista, abrir "Leve 2, pague 1", salvar o cupom,
tocar em "Ver cafés" e chegar à lista dos cafés participantes; abrir "Meus cupons" e ver o cupom
salvo.

**Acceptance Scenarios**:

1. **Given** a Home com o banner, **When** o cliente toca nele, **Then** abre Promoções, com a
   promoção do banner em destaque no topo.
2. **Given** um card, **When** o cliente toca em "Salvar cupom", **Then** o cupom vai para "Meus
   cupons" e o botão vira "Salvo".
3. **Given** um card de promoção ligada a cafés específicos, **When** o cliente toca em "Ver
   cafés", **Then** vê só os cafés participantes, e cada um abre os detalhes (006).
4. **Given** nenhuma promoção ativa, **When** a tela abre, **Then** aparece "Nenhuma promoção
   agora. Volte em breve!" com o café fumegante parado, e o banner some da Home.

---

### User Story 3 - Meus cupons (Priority: P2)

No perfil (010), "Meus cupons" lista os cupons da conta: o de **boas-vindas**, dado ao criar a
conta, e os salvos das promoções, cada um com regra, validade e situação.

**Why this priority**: facilita usar o cupom sem decorar o código; vem depois do campo e da
vitrine.

**Independent Test**: criar uma conta nova e ver o cupom `BEMVINDO10` em "Meus cupons"; usá-lo
num pedido e vê-lo como "Usado"; esperar a validade de outro (modo de demonstração) e vê-lo como
"Expirado".

**Acceptance Scenarios**:

1. **Given** uma conta recém-criada (005, por qualquer meio), **When** abre "Meus cupons",
   **Then** vê o cupom de boas-vindas (10% no primeiro pedido, válido por 30 dias).
2. **Given** "Meus cupons", **When** a lista aparece, **Then** os cupons estão em "Disponíveis"
   (que vencem antes primeiro) e "Usados e expirados" (últimos 90 dias).
3. **Given** um cupom disponível, **When** o cliente toca em "Usar", **Then** vai ao pedido com o
   cupom já aplicado (se o carrinho cumprir a regra) ou vê o motivo.
4. **Given** um cupom que vence em menos de 24 horas, **When** a lista aparece, **Then** ele mostra
   a etiqueta "Vence hoje".

### Edge Cases

- Dois cupons no mesmo pedido: não é permitido; aplicar outro troca o atual, com confirmação.
- Pedido cancelado (017) com cupom: se o cupom ainda estiver na validade, ele volta a
  "Disponível"; se venceu, fica "Expirado". O reembolso usa o valor **pago** (já com desconto),
  como diz a 017.
- Pagamento recusado ou estornado (007): o cupom não é consumido e continua aplicado ao carrinho.
- Cupom que venceu entre aplicar e pagar: o servidor recusa, remove o cupom e o app mostra o aviso
  antes de pedir de novo a confirmação.
- Muitas tentativas de códigos inválidos: depois de **10 em 1 hora**, o campo fica bloqueado por 15
  minutos ("Muitas tentativas. Tente de novo mais tarde."), contra adivinhação de códigos.
- O desconto nunca alcança a **taxa de entrega** (como no reembolso da 017) e o total a pagar nunca
  fica abaixo de **R$ 1,00**: se passaria, o desconto é reduzido até esse limite.
- Código digitado com espaços ou letras minúsculas: vale como o mesmo código (` cafe10 ` =
  `CAFE10`).
- Promoção encerrada com cupom salvo: o cupom segue a validade dele, não a do card.
- Conta excluída (021): os cupons dela são apagados.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: O banner da Home (006) MUST abrir a tela **Promoções**, com as promoções ativas
  vindas do servidor (constitution, princípio V), cada uma com imagem, título, regra, validade,
  cupom ligado, "Salvar cupom" e, se houver, "Ver cafés".
- **FR-002**: Cada promoção MUST estar ligada a um **cupom**; não há desconto automático sem
  cupom.
- **FR-003**: Um cupom MUST ter: código (letras e números, 4 a 20 caracteres, sem diferença entre
  maiúsculas e minúsculas), tipo de desconto (**percentual** ou **valor fixo em R$**), valor
  mínimo de produtos (opcional), cafés participantes (opcional; sem lista, vale para todos; (025)
  ampliado para compatibilidade por **tipo**, **tamanho** e **produto específico**, combinados por
  "e"),
  início e fim da validade, limite de usos por conta (padrão 1) e se é público ou só de uma conta.
- **FR-004**: A tela completa do pedido (007) MUST ter "Adicionar cupom", com campo de código e
  atalho para "Meus cupons"; **um cupom por pedido**. O carrinho lateral mostra o desconto
  aplicado, sem o campo.
- **FR-005**: O desconto MUST ser calculado **só pelo servidor**, só sobre os **produtos**
  participantes (nunca sobre a taxa de entrega), arredondado para o centavo, e o total a pagar
  MUST NOT ficar abaixo de R$ 1,00.
- **FR-006**: O servidor MUST revalidar o cupom ao mudar o carrinho e na hora do pagamento; um
  cupom que deixou de valer MUST ser removido com aviso.
- **FR-007**: Cada recusa MUST ter mensagem própria: código não existe ("Cupom não encontrado."),
  expirado ("Este cupom expirou."), ainda não começou ("Este cupom vale a partir de DD/MM."), já
  usado ("Você já usou este cupom."), valor mínimo ("Este cupom vale para pedidos a partir de
  R$ X."), sem cafés participantes no carrinho ("Nenhum café do carrinho participa deste cupom.")
  e de outra conta (mesma mensagem de "não encontrado", para não revelar que existe).
- **FR-008**: O cupom MUST ser consumido só quando o pagamento é aprovado; cancelamento (017)
  dentro da validade MUST devolvê-lo a "Disponível".
- **FR-009**: Toda conta nova (005) MUST receber o cupom de boas-vindas `BEMVINDO10` (10% nos
  produtos do **primeiro pedido**, válido por 30 dias), só da conta.
- **FR-010**: O perfil (010) MUST ter "Meus cupons", com "Disponíveis" e "Usados e expirados"
  (últimos 90 dias), validade, regra e "Usar".
- **FR-011**: Detalhamento do pedido (016), comprovante e NFC-e simulada (018) MUST mostrar o
  código do cupom e o desconto em R$.
- **FR-012**: Depois de 10 códigos inválidos em 1 hora, a conta MUST ficar 15 minutos sem poder
  aplicar códigos digitados (cupons de "Meus cupons" continuam funcionando).
- **FR-013**: O seed (002) MUST trazer promoções e cupons de demonstração cobrindo cada caso: um
  percentual (`CAFE10`), um de valor fixo, um com valor mínimo, um só para cafés específicos (a
  promoção "Leve 2, pague 1" do banner atual vira cupom, ex.: `LEVE2`), um expirado e um que ainda
  não começou, documentados no README.
- **FR-013a** (025): Promoções e cupons MUST poder ser criados e editados pelo ADM (025), além
  do seed.
- **FR-014**: Loading e erros MUST seguir a 004 (catálogo ajustado com os casos desta spec).
- **FR-015** (segurança de texto — **verificar no `/speckit-plan`**, portão de segurança de texto
  da constitution 1.5.0): o código do cupom digitado MUST ser tratado como dado não confiável:
  normalizado e validado no servidor (só letras e números, até 20 caracteres), buscado sempre
  por consulta parametrizada (nunca juntando texto), sem curingas, exibido sempre como texto, e
  com limite de tentativas (FR-012). O plano MUST listar os testes com textos maliciosos que
  entram na esteira (009).

### Key Entities

- **Promoção**: título, imagem, regra em texto, início e fim, ordem de destaque, cupom ligado,
  cafés participantes.
- **Cupom**: código, tipo e valor do desconto, valor mínimo, cafés participantes, validade, limite
  de usos por conta, público ou de uma conta.
- **Cupom da conta**: conta, cupom, origem (boas-vindas ou salvo de promoção), situação
  (disponível, usado, expirado), pedido em que foi usado.
- **Desconto do pedido**: pedido, cupom, valor em R$.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Em 100% dos testes, o desconto mostrado no carrinho é igual ao do pedido pago, do
  detalhamento e do comprovante, ao centavo.
- **SC-002**: O cliente aplica um cupom em no máximo 3 toques a partir da tela do pedido (pelo
  "Meus cupons").
- **SC-003**: 0 pedidos pagos com desconto sobre a taxa de entrega, com total abaixo de R$ 1,00 ou
  com dois cupons.
- **SC-004**: 0 usos de cupom acima do limite por conta, mesmo com pedidos simultâneos.
- **SC-005**: Do banner até os cafés de uma promoção em no máximo 2 toques.

## Assumptions

- Depende da 001 e da 002 (contrato e seed), da 005 (conta nova), da 006 (banner da Home), da 007
  (carrinho e pagamento), da 010 (perfil), da 016, da 017 e da 018 (resumo, cancelamento e
  documentos) e da 004 (erros). Entra como **022**, sem renumerar, em duas partes:
  **022-A** (Promoções, cupom no pedido, boas-vindas) na onda 4, com a 007, e **022-B** ("Meus
  cupons") na onda 6, com a 010; código do cupom no 016, 017 e 018 na onda 5 (ver
  `specs/ONDAS.md`).
- Descontos e cupons são simulados para estudo, como o resto do app; nenhum valor é cobrado (021).
- Promoções automáticas, cupons de frete grátis, indicação de amigos e notificações de promoção
  (020) ficam **fora do escopo**.
- Os valores de demonstração (10%, R$ 20,00 de mínimo etc.) são ajustáveis no seed.
