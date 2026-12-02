# Data Model — 004 Inter Telas (onda 1)

Modelos do app (`lib/app/inter_screens/`).

## InterScreenKind

`loadingFull`, `loadingCompact`, `noInternet`, `serverDown`, `sessionExpired`, `paymentResult`,
`notFound`, `unavailable`, `fieldError`, `inlineMessage`, `partialError`, `unexpectedError`.

## InterScreenPriority (FR-008, maior primeiro)

`noInternet` 70 > `serverDown` 60 > `sessionExpired` 50 > `paymentResult` 40 > `notFound`/
`unavailable` 30 > `fieldError`/`inlineMessage` 20 > `partialError` 10. `unexpectedError` = 30.

## InterScreenSpec (linha do catálogo)

| Campo | Tipo | Regra |
|---|---|---|
| `code` | String | código do contrato ou situação do app (`timeout`, `network_error`, `no_internet`) |
| `kind` | InterScreenKind | |
| `animationId` | StateAnimationId? | da 003, só nas telas inteiras |
| `title`, `message` | String | de `inter_screen_texts.dart`; nunca código HTTP nem texto técnico (FR-007); sobre o servidor: "não responde"/"indisponível", nunca "desligado" (FR-015) |
| `action` | `retry` \| `goHome` \| `goMenu` \| `goLogin` \| `none` | FR-010: repete ou leva a destino seguro, sem descartar carrinho nem sessão válida |
| `priority` | int | de InterScreenPriority |

## LoadingRule

| Campo | Tipo | Valor |
|---|---|---|
| `flow` | String | Launch, Login, Home, Detalhes, Pedido, Acompanhamento (onda 1) |
| `label` | String? | frase da FR-002 (`null` no compacto) |
| `kind` | `full` \| `compact` | |
| `showAfterMs` | int | 300 |
| `minVisibleMs` | int | 600 |
| `timeoutMs` | int | 10000 (no `HttpApiClient`) |

## Catálogo da onda 1

Loading (FR-002): Launch "Preparando seu café…"; Login "Entrando…"; Home primeira carga
"Preparando seu cardápio…" e categoria/busca compacto; Detalhes "Moendo os grãos…"; Pedido
recalcular resumo compacto e enviar "Enviando seu pedido…"; Acompanhamento "Localizando seu
pedido…".

Erros: as linhas da FR-005 para sem internet, servidor não responde, `401 unauthorized` (onda 1:
vai ao login — research B5), `401 invalid_credentials`, `429 account_locked` ("Conta bloqueada por tentativas"), `400 validation_error`,
`404 product_not_found`, `404 not_found`, `404 order_not_found`, `400 empty_cart`,
`422 invalid_item`/`invalid_size`, `422 address_required`, "qualquer outro erro", mais as
linhas novas de research B6. Demais linhas: nas suas ondas.
