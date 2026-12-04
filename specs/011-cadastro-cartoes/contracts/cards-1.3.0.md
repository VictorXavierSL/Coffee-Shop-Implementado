# Contrato 1.3.0 — fatia da 011-A (cadastro de cartão)

Quarta fatia da onda 4, na versão **1.3.0**. `GET /me/cards` e `SavedCard` já vêm da fatia da 007.

## Schema novo

```yaml
CardCreateRequest:
  required: [number, holderName, expiry, cvv]
  number: string maxLength 32     # dígitos, espaços e traços; o servidor limpa
  holderName: string maxLength 40
  expiry: string ^(0[1-9]|1[0-2])/[0-9]{2}$
  cvv: string ^[0-9]{3,4}$        # conferido e descartado
```

## Rota nova

| Método e caminho | Corpo | Resposta | Erros |
|---|---|---|---|
| `POST /me/cards` | `CardCreateRequest` | `201 SavedCard` (só mascarado) | `400 validation_error` (`fields`: `number` com `rule` `format`/`luhn`, `holderName`, `expiry` com `format`/`expired`, `cvv`); `409 card_duplicate`; `422 card_limit`; 401; 403 |

Não idempotente por chave: repetir o mesmo cartão devolve `409 card_duplicate`, o que é seguro
(nada duplica). `DELETE /me/cards/{id}` é da 011-B (onda 6).

## Regras para a bateria (grupo "cartões 1.3.0")

Cada caso usa uma conta nova criada pela própria bateria (a Ana do seed já tem o Visa 4242).

1. `4242 4242 4242 4242`, "Ana Souza", validade futura, CVV `123` → `201` com `brand: visa`,
   `last4: "4242"`, `holderName: "ANA SOUZA"`; nenhum campo da resposta contém
   `4242424242424242` nem `123`.
2. `5555-5555-5555-4444` → `mastercard`; `6362 9700 0045 7013` → `elo`; `3782 822463 10005` →
   `other`.
3. Luhn errado (`4242 4242 4242 4241`) → `400` com `number`/`luhn`.
4. Validade do mês atual → `201`; do mês anterior → `400` com `expiry`/`expired`.
5. CVV `12` → `400` com `cvv`.
6. Mesmo cartão duas vezes → `409 card_duplicate`; `GET /me/cards` continua com um.
7. Sexto cartão → `422 card_limit`.
8. Cartão criado por uma conta não aparece no `GET /me/cards` de outra.
