# Contrato 1.5.0 — fatia da 010 (perfil e histórico)

Primeira fatia da **onda 6** (versão **1.5.0**). Rotas com token e barreira de termos.

## Schemas

```yaml
User:                       # alterado
  hasPassword: boolean      # novo
ProfileUpdate:   { name?: string(1..80), username?: string(3..20) }   # minProperties 1, sem extras
EmailChange:     { email: string(<=254), password?: string(1..128) }
PasswordChange:  { currentPassword?: string(1..128), newPassword: string(8..128) }
OrderSummary:
  required: [id, number, createdAt, status, itemsSummary, itemCount, total, paymentMethod, cardLast4]
  cardLast4: string|null    # ^[0-9]{4}$
OrderHistoryPage: { items: OrderSummary[], nextCursor: string|null }
```

## Rotas

| Método e caminho | Corpo | Resposta | Erros |
|---|---|---|---|
| `PATCH /me` | `ProfileUpdate` | `200 User` | 400, 401, 403, `409 username_taken` |
| `PUT /me/email` | `EmailChange` | `200 User` (e-mail novo já confirmado, simulado) | 400 (`password: invalid`), 401, 403, `409 email_taken`, 429 |
| `PUT /me/password` | `PasswordChange` | `204` (outras sessões encerradas) | 400 (`currentPassword: invalid`/`required`, `newPassword: weak`), 401, 403, 429 |
| `GET /me/orders?cursor&limit` | — | `200 OrderHistoryPage` | 400 (`cursor`/`limit`), 401, 403 |

## Regras da bateria "perfil 1.5.0"

1. `PATCH /me` muda nome e usuário; `GET /me` devolve os novos; login com o usuário novo funciona.
2. Usuário de outra conta (sem diferenciar maiúsculas) → `409 username_taken`; nada muda.
3. Corpo vazio, campo extra ou formato inválido → `400 validation_error` no campo certo.
4. `PUT /me/email` com a senha certa troca o e-mail; o login aceita o novo e recusa o antigo.
5. E-mail de outra conta → `409 email_taken`; senha errada → `400` (`password: invalid`).
6. `PUT /me/password` com a senha atual errada → `400` e a senha antiga continua.
7. Troca certa → `204`; a sessão atual continua; outra sessão da mesma conta recebe `401`.
8. Conta Google/Apple: `hasPassword = false`; `PUT /me/password` sem `currentPassword` cria a senha
   e `hasPassword` vira `true`.
9. `GET /me/orders`: só pedidos do dono, do mais novo ao mais antigo, 10 por página, cursor sem
   repetir nem pular; `itemsSummary` no formato "Produto Tamanho ×Qtd + N itens"; `total` igual ao
   do detalhe do pedido; cartão só com `cardLast4`.
10. Conta sem pedidos → `items: []`, `nextCursor: null`.
