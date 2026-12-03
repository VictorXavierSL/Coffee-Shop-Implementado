# Research: Promoções e Cupons de Desconto — parte A (022-A, onda 4)

A 022 é dividida em partes (ONDAS.md, regra 4). Este plano cobre a **parte A**; o da 022-B (onda
6) vai estendê-lo.

## R1. Escopo das partes e notas cruzadas

| Item | Parte | Onda |
|---|---|---|
| US2 tela Promoções (banner → lista, destaque, salvar cupom, ver cafés, vazio) | A | 4 |
| US1 cupom no pedido (aplicar, remover, mensagens, revalidar, consumir na aprovação) | A | 4 |
| FR-009 cupom de boas-vindas `BEMVINDO10` na conta nova | A | 4 |
| FR-012 bloqueio de 15 min após 10 códigos inválidos em 1 h | A | 4 |
| FR-013 seed com um cupom por caso | A | 4 |
| Atalho "Meus cupons" na tela do pedido (FR-004) | A | 4 (lista simples dos disponíveis dentro de "Adicionar cupom", R2) |
| US3 / FR-010 tela "Meus cupons" no perfil ("Disponíveis", "Usados e expirados", "Vence hoje", "Usar") | **B** | 6 |
| FR-011 código e desconto no detalhamento (016), comprovante e NFC-e (018) | — | **5** (o pedido já grava o código e o valor aqui) |
| Edge case cancelamento devolve o cupom (017) | — | **5** |
| FR-013a criar e editar pelo ADM (025) | — | **7** |
| Edge case conta excluída apaga os cupons (021-B) | — | **6** (já coberto pelo `ON DELETE CASCADE` desta migração) |

## R2. "Adicionar cupom" na tela do pedido (decisão deste plano, a confirmar pelo dono)

- **Decision**: "Adicionar cupom" abre uma folha inferior com o campo de código e, abaixo, "Seus
  cupons": a lista dos cupons **disponíveis** da conta (`GET /me/coupons`), cada um com a regra, a
  validade e "Usar". É o "atalho para Meus cupons" da FR-004 na onda 4; a tela completa "Meus
  cupons" (com usados e expirados, "Vence hoje") é da 022-B.
- **Rationale**: o SC-002 ("aplicar em no máximo 3 toques pelo Meus cupons") e o cupom de
  boas-vindas precisam de um caminho sem digitar já nesta onda; a rota de leitura é a mesma que a
  022-B vai usar.
- **Alternatives considered**: esperar a onda 6 para o atalho (o boas-vindas só funcionaria
  digitando o código).

## R3. Cálculo do desconto (FR-005, edge cases)

Função pura `CouponPricing.apply(lines, coupon, deliveryFeeCents)` no servidor:

1. Base = soma dos `lineTotal` (com extras da 023) das linhas **participantes** (sem lista = todas).
2. Percentual: `round(base × pct / 100)` (meio para cima, no centavo); fixo: `min(valor, base)`.
3. Total = subtotal + taxa de entrega − desconto; se ficar abaixo de R$ 1,00, o desconto é reduzido
   até o total dar R$ 1,00 (nunca alcança a taxa).
4. Arredondamento só no fim; tudo em centavos inteiros.

`PriceSummary` ganha `coupon: {code, amount, label}|null`; `discount`/`discountLabel` continuam
sendo o desconto da **taxa de entrega** (compatibilidade com a 1.0.0). Total do contrato =
`subtotal + deliveryFee − coupon.amount`.

## R4. Validação e mensagens (FR-003, FR-007)

- Normalização: aparar, remover espaços internos, maiúsculas; depois `^[A-Z0-9]{4,20}$`, senão
  `400 validation_error` (conta como tentativa inválida).
- Ordem das recusas (todas `422`, `code` próprio e a mensagem da FR-007): não existe ou de outra
  conta → `coupon_not_found`; ainda não começou → `coupon_not_started` ("Este cupom vale a partir
  de DD/MM."); expirado → `coupon_expired`; limite de usos da conta → `coupon_already_used`; sem
  cafés participantes → `coupon_no_products`; valor mínimo → `coupon_min_not_met` ("Este cupom vale
  para pedidos a partir de R$ X.").
- Busca **exata** e parametrizada (`WHERE code = @code`), sem `LIKE`.

## R5. Tentativas (FR-012)

- Tabela `coupon_attempts (user_id, created_at)`: só códigos que **não** estão na carteira da
  conta e terminam em `coupon_not_found` ou `validation_error` contam.
- 10 em 1 h → bloqueio de 15 min a partir da 10ª: `429 too_many_attempts` ("Muitas tentativas.
  Tente de novo mais tarde.", `Retry-After`). Cupons da carteira da conta continuam funcionando
  durante o bloqueio.

## R6. Revalidação (FR-006) e consumo (FR-008)

- Toda resposta `Cart` revalida o cupom aplicado; se deixou de valer, sai do carrinho e vem o
  aviso `coupon_removed` com o motivo (ex.: "O cupom CAFE10 saiu: o pedido ficou abaixo de R$
  20,00.").
- `POST /orders` revalida dentro da transação; se o cupom saiu, `409 total_changed` (contrato da
  007) com o carrinho já sem o cupom e o aviso; o app mostra e pede a confirmação de novo.
- O pedido grava `coupon_code` e `coupon_discount`. O cupom só vira **usado** quando o pagamento é
  **aprovado** (cartão: na transação do resultado; Pix: na transação do `PixSettler`); a corrida
  entre dois pedidos simultâneos é resolvida pela reserva do R7.
- Recusado, estornado, Pix expirado ou cancelado: o cupom não é consumido e continua no carrinho.

## R7. Uso simultâneo (SC-004)

- **Decision**: o cupom é **reservado na criação** do pedido, com trava na linha da carteira
  (`FOR UPDATE`): a carteira guarda `reserved_order_id`; enquanto a reserva estiver ativa (pedido
  `awaiting_payment`), outro pedido com o mesmo cupom recebe `coupon_already_used`. Pagamento não
  aprovado libera a reserva; aprovado transforma em `used`.
- **Rationale**: conferir só na aprovação deixaria um pagamento já feito com um desconto que não
  vale mais; a reserva resolve a corrida antes de cobrar.
- **Alternatives considered**: conferir só na aprovação e estornar a diferença (complexo e confuso
  para o cliente).
- Cupons públicos (`CAFE10`) entram na carteira na primeira aplicação, para a reserva e o limite
  por conta funcionarem igual.

## R8. Boas-vindas (FR-009)

- `CouponIssuer.welcome(userId)` chamado na mesma transação que cria a conta (cadastro por e-mail,
  Google e Apple da 005): cria `BEMVINDO10` na carteira, só da conta, 10% nos produtos, válido por
  30 dias, regra extra **primeiro pedido** (`first_order_only`: recusado com `coupon_already_used`
  se a conta já tem pedido aprovado).
- Seed: as contas de demonstração sem pedidos (Bia, Caio, Davi) recebem `BEMVINDO10`; a Ana não
  (já tem pedidos).

## R9. Promoções (FR-001, FR-002, US2)

- `promotions` ganha regra em texto, início e fim, `coupon_id` (obrigatório: sem desconto
  automático, FR-002) e destaque (`position`). `GET /promotions` passa a devolver só as **ativas**,
  em ordem de destaque; a Home usa a primeira no banner e **some com o banner** quando a lista vem
  vazia.
- Banner → cena nova `promotions` com a promoção do banner em destaque no topo (`highlightId`).
- "Salvar cupom" → `PUT /me/coupons/{code}` (idempotente); o card mostra "Salvo".
- "Ver cafés" → cena nova `promotion_products` com os cafés participantes (`ProductListTile`, "+"
  pelo carrinho do servidor, toque abre os detalhes). SC-005: banner → cafés em 2 toques.
- Vazio: "Nenhuma promoção agora. Volte em breve!" com o café fumegante parado (`coffee_steaming`
  no quadro final).
- Imagem da promoção: `imageUrl` do servidor ou a ilustração padrão do DS.

## R10. Portão de segurança de texto (constitution 1.5.0, FR-015)

| Campo | Validação no servidor | Banco | Saída |
|---|---|---|---|
| `code` (aplicar e salvar) | normalização + `^[A-Z0-9]{4,20}$`; conta tentativa | busca exata parametrizada, sem curingas | sempre como texto |
| `promotionId` (caminho) | `Validator.pathId` | parametrizada | — |

Textos de promoção vêm do seed (e, na onda 7, do ADM, que terá a mesma validação). Testes
maliciosos (onda 7): `' OR '1'='1`, `%`, `_`, `<script>alert(1)</script>`, `\r\n`, `\u0000` e
10 000 caracteres no código → `400` e contam como tentativa; o 11º → `429`.

## R11. Portão de acesso (constitution 1.6.0)

| Rota | Papel | Regra |
|---|---|---|
| `GET /promotions`, `GET /promotions/{id}/products` | cliente logado | públicas para qualquer cliente |
| `GET /me/coupons`, `PUT /me/coupons/{code}` | cliente logado | só a carteira do próprio token |
| `PUT`/`DELETE /me/cart/coupon` | cliente logado | só o próprio carrinho; cupom de outra conta = "não encontrado" (não revela que existe) |

Sem rota de ADM nesta parte.
