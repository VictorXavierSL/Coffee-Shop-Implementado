# Research: Carrinho Lateral, Carrinho Completo e Pagamento Simulado (007, onda 4)

Decisões do `/speckit-plan` da 007. "D-x" = decisão do dono; "R-x" = decisão técnica deste plano.

## D-A. Carrinho no servidor, por conta (dono, 2026-12-03)

- **Decision**: o carrinho passa a morar no servidor (tabelas `carts` e `cart_lines`), com as rotas
  `/me/cart`. O `CartStore` do app vira o **espelho** da última resposta do servidor (badge, painel
  e tela completa escutam o mesmo store).
- **Rationale**: 007 FR-002 e constitution V ("carrinho/pedido" vêm do servidor). Cupom (022) e
  personalização (023) precisam ser revalidados pelo servidor a cada mudança; o carrinho segue a
  conta entre aparelhos e sobrevive a fechar o app e à sessão expirada (004 B5) sem esforço.
- **Alternatives considered**: manter o carrinho só no app e o servidor só calcular
  (`/orders/quote`): diverge da spec e perde o carrinho ao fechar o app. Recusada pelo dono.

## R1. Escopo da onda 4 e notas cruzadas (ONDAS.md, regras 3 e 7)

| Item da 007 | Onda | Motivo |
|---|---|---|
| Carrinho no servidor, painel lateral, tela completa, Pix/crédito/débito, idempotência, estorno, cenários | 4 | dono da spec |
| FR-002 (022) "Adicionar cupom" | 4 | 022-A está na mesma onda; planejado na 022-A |
| FR-002 (023) linhas separadas por personalização com "Editar" | 4 | 023 na mesma onda; planejado na 023 |
| FR-013 (014) exigência de endereço no carrinho | 4 | ONDAS regra 3 (exemplo citado) |
| FR-014 (017) aviso de cancelamento e link de políticas | **5** | a 017 é da onda 5 (regra 3) |
| US1 cenário 2: "Acompanhar pedido" leva ao detalhamento (016) | **5** | na onda 4 vai à tela de acompanhamento atual (`order_tracking`) |
| Pix detalhado (tela, QR, prazo) | 4 | planejado na 015 |
| Cartão salvo: listar | 4 | aqui (D-B); cadastrar é da 011-A |
| Painel lateral fora do mapa (008) | 5 | o mapa ainda não existe; a regra fica registrada para a 008 |
| Testes de textos maliciosos na esteira (FR-015) | 7 | testes robustos ficam para a onda 7 (decisão do dono, 2026-12-03) |

## D-B. Cartão sempre por cartão salvo (confirmado pelo dono, 2026-12-03)

- **Decision**: o pagamento com crédito ou débito usa **um cartão salvo** da conta
  (`savedCardId`) + o código de segurança daquela compra (011 FR-004). A 007 traz a leitura
  (`GET /me/cards`) e o seed já dá à usuária de demonstração um cartão "Visa •••• 4242"; o cadastro
  ("Adicionar cartão", `POST /me/cards`) é da 011-A, logo depois na mesma onda.
- **Rationale**: o número completo nunca passa pelo pedido (007 FR-012), só no cadastro, que o
  descarta na hora. Evita um formulário de cartão "de uma vez só" na tela do pedido que a 011-A
  substituiria. A ordem da tabela da onda (007 antes da 011-A) continua valendo, porque a 007
  funciona sozinha com o cartão do seed.
- **Alternatives considered**: campos de cartão na própria tela do pedido (cartão avulso, não
  guardado): duplicaria o formulário da 011-A e faria o número completo passar por `POST /orders`.

## R2. Pagamento síncrono para cartão, sem segurar a transação

- **Decision**: `POST /orders` com crédito/débito: (1) transação curta cria o pedido
  `awaiting_payment`, a tentativa `pending` e a chave de idempotência; (2) **fora da transação**,
  chama o `PaymentGateway` com tempo limite de 15 s; (3) transação curta aplica o resultado.
  Resposta `201` com `payment.status` em `approved`, `declined` ou `refunded`. Se a resposta se
  perder e o app repetir com a mesma chave enquanto a tentativa ainda está `pending`, recebe o
  pedido com `payment.status = pending` e consulta `GET /orders/{id}` a cada 1 s até sair.
- **Rationale**: FR-004 (confirmar só depois do banco) e FR-007 (idempotência) sem travar o banco
  de dados durante 1–3 s de espera.
- **Alternatives considered**: tudo assíncrono com consulta (complica o cartão sem ganho);
  segurar a transação durante a espera (trava conexões).

## R3. Estados do pedido e do pagamento

- `orders.status` ganha `awaiting_payment` (aguardando o banco ou o Pix) e `not_paid` (recusado,
  estornado, Pix expirado ou cancelado: o pedido nunca foi confirmado e não aparece no histórico).
  Aprovado → `placed`, e o restante segue a máquina atual.
- `payment.status`: `pending → approved | declined`; `approved → refunded` (FR-005). A 015
  acrescenta `expired` e `cancelled` para o Pix.
- Aprovado: o servidor **esvazia o carrinho** na mesma transação. Recusado ou estornado: o carrinho
  fica como estava (US1 cenário 3).

## R4. Cenários de demonstração (FR-008, FR-009, US4)

- **Decision**: coluna interna `products.payment_scenario` (`always_approve`, `always_decline`,
  `refund_after_approval` ou nula), **nunca** exposta pela API. Ordem da função pura
  `PaymentScenario.decide(scenarios, random)`: algum `always_decline` → recusado; algum
  `refund_after_approval` → aprovado e depois estornado ("a confirmação do pedido falhou depois");
  todos `always_approve` → aprovado; senão aleatório com `PAYMENT_APPROVAL_RATE` (padrão 0.8).
- **Rationale**: US4 pede disparar aprovação, recusa **e estorno** de forma reproduzível; o
  `refund_after_approval` é o produto que demonstra o FR-006 (US1 cenário 4).
- Seed: Caffe Mocha e Americano "sempre aprova", Mocha Fusi "sempre recusa", Caffe Panna "sempre
  estorna"; Flat White, Caramel Machiato e Iced Latte são comuns (aleatório). Listados em
  `docs/SIMULACOES.md` com
  **como remover**: `PAYMENT_SIMULATION=random` ignora as marcas, e trocar o `SimulatedPaymentGateway`
  pela implementação real em `server/lib/src/payments/` (FR-010).

## R5. Ponto de extensão do banco (FR-010, constitution VII)

`abstract interface class PaymentGateway { Future<GatewayResult> charge(ChargeRequest); Future<void> refund(String attemptId, String reason); }`
com `SimulatedPaymentGateway(random, clock, delay 1–3 s)`. O app e o contrato não sabem qual
implementação está ligada. Tempo limite de 15 s (`PAYMENT_TIMEOUT_MS`): estoura → o servidor pede o
estorno do que tiver sido aprovado e responde `refunded` com o motivo "O banco não respondeu a
tempo. O valor foi estornado.".

## R6. Painel lateral (FR-001, prévia 04 grupo 2)

- **Decision**: componente de DS `CartPanel` (VM + Factory + Component) desenhado como painel que
  desliza da direita sobre um véu escuro, aberto por `AppNavigator.showCartPanel(...)`
  (`showGeneralDialog`), para funcionar em qualquer cena sem depender de `Scaffold`. Uma cena
  pequena `cart_panel` (cinco papéis) liga o painel ao servidor.
- **D-C (dono, 2026-12-03)**: o painel abre por um **botão**: o ícone de sacola com contador no
  topo da **Home**, de Detalhes, Catálogo, Favoritos e Busca. A aba **Sacola** da barra inferior
  continua abrindo o **carrinho completo** (cena `order`), como hoje e como o README descreve
  ("Home → sacola → Pedido"). ~~A aba Sacola abre o painel (prévia 04)~~: aqui a prévia 04 não vale,
  por decisão do dono. "Ver carrinho completo" fecha o painel e abre a cena `order`.
- **Alternatives considered**: `endDrawer` de cada `Scaffold` (exige o painel em cada tela e não
  serve para telas empilhadas); a aba Sacola abrindo o painel (prévia 04, recusada pelo dono).

## R7. Endereço obrigatório (FR-013, nota da 014)

O carrinho (painel e tela completa) lê `GET /me/address` (014-A). Sem endereço: aviso "Cadastre seu
endereço para finalizar o pedido", botão "Cadastrar endereço" (abre a cena `address_form` da 014-A
em modo "voltar à origem") e "Fazer pedido" desativado. Ao salvar, volta ao carrinho, que é relido
do servidor com os mesmos itens. O servidor também recusa: `422 address_required` (já existe).

## R8. Contrato 1.3.0 (MINOR) e compatibilidade

- `POST /orders`: `items` vira **opcional e obsoleto** (some na 2.0.0); sem `items`, o pedido é o
  carrinho do servidor. Assim a bateria 1.0.0–1.2.0 continua passando.
- `OrderStatus` ganha `awaiting_payment` e `not_paid`; `Order` ganha `payment`. O cliente já MUST
  ignorar campos desconhecidos; o app é atualizado na mesma onda.
- `/orders/quote` fica (obsoleta), sem uso pelo app.

## R9. Portão de segurança de texto (constitution 1.5.0, FR-015)

| Campo | Onde | Validação no servidor | Banco | Saída |
|---|---|---|---|---|
| `card.cvv` | `POST /orders` | só dígitos, 3 ou 4; nunca gravado nem registrado em log | não grava | nunca devolvido |
| `card.savedCardId` | `POST /orders` | `Validator.pathId`, conferido contra os cartões **da própria conta** | consulta parametrizada | — |
| `productId`, `size`, `quantity` | `/me/cart/items` | id no formato, tamanho em `S/M/L`, 1–20 | parametrizada | texto |
| `lineId` | caminho | `Validator.pathId`, só linhas do próprio carrinho | parametrizada | — |
| `address.*` | `POST /orders` | regras da 014-A (já existem) | parametrizada | texto |
| `Idempotency-Key` | cabeçalho | `^[A-Za-z0-9_-]{16,64}$` (já existe) | parametrizada | — |

- Todo SQL novo é `Sql.named` com parâmetros; nenhuma concatenação de texto.
- O registro de requisições já não grava corpos; o `SimulatedPaymentGateway` recebe só o valor,
  a forma, a bandeira e os 4 últimos dígitos (o CVV é conferido e descartado antes).
- Testes maliciosos (onda 7): `' OR '1'='1`, `<script>alert(1)</script>`, `\r\n`, `\u0000` e
  10 000 caracteres em `cvv`, `savedCardId`, `lineId`, `productId`; esperado `400 validation_error`
  sem eco do valor.

## R10. Portão de acesso (constitution 1.6.0)

| Rota | Papel | Regra |
|---|---|---|
| `GET /me/cart`, `POST /me/cart/items`, `PATCH`/`DELETE /me/cart/items/{lineId}` | cliente logado | só o carrinho do próprio token; linha de outro carrinho → `404 cart_line_not_found` |
| `GET /me/cards` | cliente logado | só os cartões da própria conta |
| `POST /orders`, `GET /orders/{id}` | cliente logado | só os pedidos e cartões do próprio token |

Nenhuma rota de ADM; nada vai ao registro de ações. Testes de acesso negado (onda 7): linha e
pedido de outra conta → 404; sem token → 401.

## R12. Tempo limite do app no envio do pedido (aprovado pelo dono, 2026-12-03)

- **Conflito**: o app troca qualquer requisição pelo "fora do ar" depois de **10 s** (ponto 47 da
  linha do tempo), mas a 007 dá ao banco até **15 s**. Um banco lento entre 10 e 15 s viraria
  "fora do ar" com o pagamento ainda em andamento.
- **Decision**: só o `POST /orders` com cartão usa tempo limite de **20 s** no app
  (15 s do banco + margem); se estourar, o app repete o `POST /orders` com a **mesma chave**
  (devolve o pedido no estado atual, R2) antes de mostrar qualquer erro. As demais rotas
  continuam com 10 s.
- **Alternatives considered**: baixar o limite do banco para 8 s (contraria a premissa da 007);
  manter 10 s (o cliente veria "fora do ar" com o pagamento aprovado depois).

## R11. Inter telas (004)

| Fluxo | Loading | Erro |
|---|---|---|
| Adicionar ao carrinho ("+", "Adicionar") | nenhum; badge atualiza ao voltar | mensagem curta "Não foi possível adicionar ao carrinho."; `product_unavailable` com o nome |
| Painel lateral: abrir | compacto no painel | compacto com "Tentar novamente" |
| Painel/tela: mudar quantidade | compacto no resumo | mensagem curta; o store volta ao último carrinho do servidor |
| Fazer pedido (cartão) | tela inteira `coffee_steaming` "Processando pagamento…" (sem o "fora do ar" dos 15 s: o servidor responde antes, R5) | resultado do pagamento (003) |
| `idempotency_key_reused` | — | "Voltar ao carrinho" (já existe no catálogo) |
| `total_changed` (preço mudou) | — | a tela do pedido mostra o total novo com o aviso "Os valores mudaram. Confira o total antes de pagar." e pede a confirmação de novo |
