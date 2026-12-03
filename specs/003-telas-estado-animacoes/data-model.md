# Data Model — 003 Telas de Estado (onda 1)

Modelos de interface do Design System (não há dado de servidor nesta spec).

## StateAnimationId (enum)

| Id | Uso | Laço | Duração (ms) |
|---|---|---|---|
| `coffee_steaming` | loading e entrada/login | sim | 2800 por volta |
| `coffee_spilled` | algo deu errado | não | 2592 |
| `coffee_spilled_recover` | tentar de novo, deu certo | não | 2900 (inclui o café passando a partir de 1000) |
| `coffee_spilled_retry_fail` | tentar de novo, falhou | não | 1600 |
| `cup_empty` | não encontrado / indisponível | estática | — |
| `cup_empty_recover` | voltar ao cardápio | não | 2800 (café passando a partir de 900) |
| `server_down` | fora do ar | não | 2400 |
| `server_down_recover` | tentar de novo, deu certo | não | 3200 (café passando a partir de 1300) |
| `server_down_retry_fail` | tentar de novo, falhou | não | 900 |
| `no_internet` | sem internet (perda) | não | 2200 |
| `no_internet_return` | a rede voltou | não | 3150 (café passando a partir de 1250) |
| `payment_success` | pagamento aprovado | não | 2300 |
| `payment_failure` | recusado / estornado | não | 2300 |
| `coffee_pass` | café passando (saída e recuperações) | não | 1900 (saída do pagamento: 800) |

Reservados para ondas seguintes (mesma base): `order_cancelled` (5), `delivery_at_door` (5),
`account_review` e `account_blocked` (7).

## AnimationTimeline

| Campo | Tipo | Regra |
|---|---|---|
| `id` | StateAnimationId | único |
| `durationMs` | int | > 0 |
| `marks` | lista `{name, ms}` | ordenados, `0 ≤ ms ≤ durationMs`; iguais à 012 FR-014 |
| `loops` | bool | só `coffee_steaming` |

## StateViewViewModel (estendido)

| Campo | Tipo | Observação |
|---|---|---|
| `kind` | `loading` \| `empty` \| `error` \| `notFound` \| `unavailable` \| `serverDown` \| `noInternet` | |
| `title`, `message` | String? | vindos da ViewModel da cena (FR-007) |
| `action` | ActionButtonViewModel? | ação principal |
| `secondaryAction` | ActionButtonViewModel? | opcional |
| `animationId` | StateAnimationId | padrão por `kind` |
| `compact` | bool | só `loading` (versão compacta da 004) |
| `onRetry` | `Future<bool> Function()?` | recuperação animada (A6) |
| `onRecovered` | `VoidCallback?` | chamado depois do café passar |

## PaymentResultViewModel

| Campo | Tipo | Regra |
|---|---|---|
| `outcome` | `approved` \| `declined` \| `refunded` | |
| `title`, `message` | String | approved: "Compra concluída!" / "Seu pagamento foi confirmado e o pedido já está sendo preparado."; declined: "Não foi possível realizar a transação"; refunded: "Não foi possível concluir o pedido. O valor foi estornado." |
| `primary`, `secondary` | ActionButtonViewModel | approved: Acompanhar pedido · Voltar ao cardápio; declined: Tentar outra forma · Voltar ao cardápio; refunded: Voltar ao carrinho · Voltar ao cardápio |
| `onExitTo` | callback com o destino | chamado depois da saída contínua |

Regra: símbolo e texto só depois de a tela estar coberta (FR-001a); nunca avança sozinha
(FR-001b); nenhum botão descarta o carrinho.
