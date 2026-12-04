# Contrato 1.5.0 — fatia da 011-B (Meus cartões)

| Método e caminho | Resposta | Erros |
|---|---|---|
| `DELETE /me/cards/{id}` | `204` | 401, 403, `404 card_not_found` ("Cartão não encontrado.") |

## Regras

1. Remover um cartão próprio → `204`; ele some de `GET /me/cards` e não pode mais pagar
   (`POST /orders` com ele → `404 card_not_found`, já da 007).
2. Remover de novo ou remover cartão de outra conta → `404 card_not_found`.
3. Pedidos antigos pagos com o cartão continuam mostrando os 4 últimos dígitos.
