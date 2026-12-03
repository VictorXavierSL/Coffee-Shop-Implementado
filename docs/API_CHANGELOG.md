# Histórico do contrato da API

Fonte única: [`packages/api_contract/openapi.yaml`](../packages/api_contract/openapi.yaml).

## Regra de versão

| Mudança | Versão | Exemplo |
|---|---|---|
| Campo opcional novo, rota nova, código de erro novo | **MINOR** (1.0.0 → 1.1.0) | `expiresAt` na sessão |
| Remover ou renomear campo ou rota, mudar tipo ou significado | **MAJOR** (1.x → 2.0.0), com aprovação do dono | trocar dólar por real |
| Só texto (descrição, exemplo) | **PATCH** (1.0.0 → 1.0.1) | corrigir uma mensagem |

O app **ignora campos desconhecidos**, então uma mudança MINOR não quebra versões antigas do
app. A versão vai em `info.version`, em `GET /v1/health` e no cabeçalho `X-Contract-Version`.

## 1.0.0 — 2026-12-02

Primeira versão com número (onda 1, specs 001 e 002). Antes havia só a descrição em
`docs/API.md`, sem versão.

**Incompatíveis com o contrato antigo:**

- prefixo **`/v1`** em todas as rotas;
- valores em **real (R$)** e novos preços de demonstração (antes eram dólares do Figma);
- `GET /orders/{id}` **não altera mais** o pedido; o avanço passou para
  `POST /demo/orders/{id}/advance`;
- `paymentMethod` passa a ser `pix`, `credit` ou `debit` (sem dinheiro);
  outro valor → `422 invalid_payment_method`;
- pedir produto indisponível → `422 product_unavailable` (antes era aceito);
- `POST /orders` exige o cabeçalho `Idempotency-Key`; a mesma chave com outro conteúdo →
  `422 idempotency_key_reused`;
- tipo errado no corpo → `400 validation_error` (antes podia virar erro interno);
- dados de demonstração em Palmas-TO (endereço da Ana, entregador Carlos Lima).

**Compatíveis (acréscimos):**

- `expiresAt` na sessão (token vale 24 h);
- `username` e `role` no usuário;
- `details` no envelope de erro (`fields`, `retryAfterSeconds`);
- `GET /health`, `POST /demo/orders/{id}/advance`, `POST /demo/reset`;
- `429 account_locked` (5 senhas erradas → 15 min), `403 demo_disabled`,
  `405 method_not_allowed`, `413 payload_too_large`, `415 unsupported_media_type`,
  `500 internal_error`, `503 service_unavailable`;
- cabeçalhos `X-Contract-Version` (toda resposta) e `Idempotent-Replayed` (repetição de pedido).
