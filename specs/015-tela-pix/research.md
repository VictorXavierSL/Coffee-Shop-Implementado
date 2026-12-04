# Research: Tela do Pix com QR Code e Chave Copia e Cola (015, onda 4)

Estende a 007 (checkout, idempotência, cenários, `PaymentInfo`). "D-x" = decisão do dono; "R-x" =
decisão técnica deste plano.

## D-A. QR gerado no servidor com o pacote `qr` (dono, 2026-12-03)

- **Decision**: o servidor usa o pacote **`qr`** (Dart puro, licença BSD-3) para montar a matriz
  do QR a partir do mesmo texto do código "copia e cola"; a API devolve a matriz (`size` e linhas
  de `0`/`1`) e o DS desenha com `CustomPainter`. O app **não** ganha pacote.
- **Rationale**: FR-002 (o QR representa exatamente o código mostrado e copiado) e a preferência da
  própria spec pelo QR pronto do servidor. Pacote testado evita erro num codificador próprio.
- **Emenda**: constitution **2.2.0** (princípio X, lista de dependências do servidor), aprovada
  pelo dono.
- **Alternatives considered**: codificador próprio (≈400 linhas, mais risco); `qr_flutter` no app
  (exceção no app, contra a spec).

## R1. Escopo na onda 4 (ONDAS.md, regras 3 e 5)

| Item | Onda |
|---|---|
| Tela do Pix, QR, código, copiar, prazo, confirmação sozinha, expirar, gerar novo, desistir, voltar ao app | 4 |
| FR-014 (020) notificação "Seu Pix expira em 2 minutos" | **5** (a 020 é da onda 5) |
| Sons do "Copiar código" e da ida ao resultado (012) | **8** |
| Testes de textos maliciosos e de acesso negado | 7 |

## R2. Código "copia e cola" de demonstração que não pode ser pago (FR-004, SC-007)

- **Decision**: BR Code no formato EMV-QRCPS (campos `00`, `26` com GUI `br.gov.bcb.pix`, `52`,
  `53=986`, `54` valor, `58=BR`, `59` "COFFEE SHOP DEMONSTRACAO", `60` "PALMAS", `62` com o
  `txid`, `63` CRC16-CCITT). A **chave** é o e-mail `pix@coffeeshop.invalid`: o domínio `.invalid`
  é reservado (RFC 2606) e nunca pode existir, então nenhum banco aceita essa chave no DICT.
  Cada cobrança tem um `txid` aleatório de 25 caracteres, o que faz o código mudar a cada "Gerar
  novo Pix".
- **Rationale**: parece um Pix real (dá para colar e ver o formato), mas é impagável por
  construção, não por sorte. A etiqueta "Demonstração" deixa isso claro na tela.
- **Alternatives considered**: chave aleatória (EVP) inventada: poderia, em tese, coincidir com
  uma chave real.
- Classe pura `BrCode.build(amountCents, txid)` com teste de unidade do CRC (vetor conhecido
  "123456789" → `0x29B1`).

## R3. Confirmação simulada sem `GET` com efeito (FR-005, FR-006, constitution VI)

- **Decision**: ao criar a cobrança, o servidor já sorteia o **resultado** (cenários da 007,
  `PaymentScenario.decide`) e o **momento** (`settles_at` = agora + 5 a 15 s,
  `PIX_SETTLE_SECONDS`). Um `PixSettler` no servidor (`Timer.periodic` de 1 s) aplica, numa
  transação com `FOR UPDATE SKIP LOCKED`, as cobranças `awaiting` vencidas: pago → pedido
  `placed`, carrinho esvaziado; negado → `not_paid`. O `GET` só lê.
- Expiração: o mesmo `PixSettler` marca `expired` as cobranças com `expires_at` vencido e ainda
  `awaiting`. "Pago no último segundo": a transação que trava a linha primeiro vence; a outra
  encontra o estado final e não faz nada (edge case; nunca as duas telas).
- Atalho "Simular pagamento agora" (`POST /demo/orders/{id}/pix/settle`, só com `DEMO_MODE=true`):
  põe `settles_at = agora`; o resultado continua o sorteado (respeita "sempre recusa").
- **Alternatives considered**: liquidar no `GET` (viola o princípio VI); WebSocket/SSE (mais
  infraestrutura, sem ganho na demonstração).

## R4. Acompanhamento no app (FR-005, FR-010, FR-012)

- A tela consulta `GET /orders/{id}/pix` a cada **2 s** (SC-003: resultado em até 3 s) e a cada
  volta ao primeiro plano (`AppLifecycleListener.onResume`). A contagem regressiva é local, mas
  **reiniciada** pelo `secondsLeft` de cada resposta (o relógio do servidor manda).
- Sem o loading de tela inteira nem os 15 s do "fora do ar" (FR-012): erros de rede na consulta
  seguem a 004 (sem internet / fora do ar por cima) e, ao voltar, a consulta seguinte mostra o
  estado atual.
- Reabrir o app com Pix pendente (US3 cenário 3): `Cart.pendingPayment` (`orderId`, `expiresAt`)
  vem em `GET /me/cart`; o painel lateral e a tela completa mostram "Você tem um Pix aguardando
  pagamento" com "Ver Pix", e "Fazer pedido" fica desativado enquanto ele estiver valendo (um Pix
  válido por pedido e o carrinho não muda de dono no meio do pagamento).

## R5. Gerar novo e desistir (FR-008, FR-009, FR-011)

- `POST /orders/{id}/pix/renew`: só com a cobrança `expired` (ou `awaiting`, para trocar o
  código): cancela a anterior (`cancelled`), cria outra com `txid`, prazo e sorteio novos, mesmo
  pedido. Pedido `not_paid` por expiração volta a `awaiting_payment`.
- `POST /orders/{id}/pix/cancel`: cobrança `awaiting` → `cancelled`, pedido `not_paid`; idempotente
  (repetir devolve o mesmo estado). Já paga → `409 pix_already_paid`.
- Um pedido nunca tem duas cobranças `awaiting` (índice único parcial).

## R6. Cópia (FR-003)

`Clipboard.setData` do Flutter (sem pacote). Sucesso → "Código copiado!" por 2 s. Falha →
"Não foi possível copiar. Toque e segure o código para copiar." e o código fica em `SelectableText`.

## R7. Portão de segurança de texto (constitution 1.5.0)

A 015 **não tem campo digitado**. Entradas: `orderId` no caminho (`Validator.pathId`, só pedidos
do próprio token) e nenhum corpo. Saída: o código é montado só com dados do servidor (valor,
`txid` alfanumérico, textos fixos ASCII sem acento) e exibido como texto. Testes maliciosos (onda
7): `orderId` com `' OR '1'='1`, `../`, `<script>` e 10 000 caracteres → `400 validation_error`.

## R8. Portão de acesso (constitution 1.6.0)

| Rota | Papel | Regra |
|---|---|---|
| `GET /orders/{id}/pix`, `POST .../renew`, `POST .../cancel` | cliente logado | só pedidos do próprio token; de outra conta → `404 order_not_found` |
| `POST /demo/orders/{id}/pix/settle` | cliente logado + `DEMO_MODE` | mesma regra; desligado → `403 demo_disabled` |

Sem rota de ADM; nada vai ao registro de ações.

## R9. Inter telas e textos (004)

| Situação | Tela |
|---|---|
| Aguardando | tela do Pix: "Aguardando pagamento…", tempo restante, etiqueta "Demonstração" |
| Pago | resultado `payment_success` (003), botões da 007 |
| Negado | resultado `payment_failure`, botões "Tentar outra forma" + "Voltar ao cardápio" |
| Expirado | resultado `payment_failure` com "O Pix expirou. Nenhum valor foi cobrado." e "Gerar novo Pix" + "Voltar ao carrinho" |
| Desistir | diálogo "Escolher outra forma de pagamento? O Pix atual será cancelado." → volta ao pedido |
| Erros novos no catálogo | `pix_expired`, `pix_already_paid`, `pix_not_found` |
