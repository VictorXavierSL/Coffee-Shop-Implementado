# Data Model: Cadastro de Cartões — parte A (011-A, onda 4)

Sem migração nova: a tabela `saved_cards` nasce na `007_cart_payment.sql` (ver
[data-model da 007](../007-carrinho-pagamento/data-model.md)). A 011-A só passa a **gravar** nela.

## `saved_cards` (lembrete)

`id`, `user_id`, `brand` (`visa`, `mastercard`, `elo`, `other`), `last4`, `holder_name`,
`expiry_month`, `expiry_year`, `created_at`. Nunca o número completo nem o CVV (FR-003).

Índice único `(user_id, brand, last4, expiry_month, expiry_year)` → repetido vira
`409 card_duplicate` (sem corrida entre dois cadastros simultâneos).

Limite de 5 por conta conferido dentro da transação, com `SELECT ... FOR UPDATE` na linha de
`users` da conta.

## Regras

- Ordem de validação no servidor: formato de cada campo (`400 validation_error` com todos os
  campos errados de uma vez) → validade vencida (`400`, `rule: expired`) → limite (`422
  card_limit`) → repetido (`409 card_duplicate`).
- `holder_name` gravado em maiúsculas e sem espaços duplicados.

## No app (`packages/core`)

| Item | Para quê |
|---|---|
| `SavedCard` (da 007) | resposta do cadastro |
| `CardDraft` | `number`, `holderName`, `expiry`, `cvv` só na memória da ViewModel |
| `CardFormat` (puro) | limpar número, Luhn, bandeira, agrupar de 4 em 4, validade, CVV; mensagens por campo (ajuda, o servidor decide) |
| `CardRepository.create(CardDraft)` | `POST /me/cards` |
