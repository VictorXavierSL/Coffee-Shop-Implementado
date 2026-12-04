# Contrato 1.6.0 — fatia da 026 (Painel de ADM, pessoas)

Todas exigem papel ADM (024). `★` = `X-Admin-Password` a cada ação.

| Método e caminho | Resposta | Erros |
|---|---|---|
| `GET /admin/users?q&status&role&cursor` | `{ items: AdminUserRow[], nextCursor }` | 400 |
| `GET /admin/users/{id}` | `AdminUserDetail` (nome, usuário, e-mail, provedor, criada, último acesso, situação, papel, pedidos, `hasPassword`, ações de ADM) | 404 |
| `POST /admin/users/{id}/password-reset` | `202` (código pela caixa da 005; nunca na resposta) | `409 no_password` |
| `POST /admin/users/{id}/unlock` | `204` | 404 |
| `POST /admin/users/{id}/suspend` ★ `{ reason }` | `200 AdminUserDetail` | 400, `409 order_in_progress`, `409 target_is_admin` |
| `POST /admin/users/{id}/reactivate` ★ | `200` | 409 |
| `PUT /admin/users/{id}/role` ★ `{ role }` | `200` (`details.codeSent` quando sem senha) | `409 last_admin`, `409 courier_busy`, `409 order_in_progress` |
| `GET /admin/couriers?q&status&cursor`, `GET /admin/couriers/{id}` | lista e ficha com contadores | — |
| `GET /admin/ratings?productId&rating&withComment&blocked&featured&kind` | `{ items, nextCursor }` | 400 |
| `POST /admin/ratings/{id}/block` `{ reason }`, `/unblock`, `/feature`, `DELETE /admin/ratings/{id}` | `200` / `204` | 404, 409 |

Mudança na 005: login de conta suspensa com credenciais certas → `403 account_suspended`
(`details.reason`); o `ProductReview` público ganha `featured: boolean`.

## Regras da bateria

1. Busca por e-mail encontra a Ana; `q=%` não lista todo mundo (curinga como texto).
2. Ficha sem `password`, `passwordHash`, token, cartão nem endereço completo.
3. Suspender sem senha → `403 reauth_required`; com senha e motivo → sessões da conta → `401`;
   login dela → `403 account_suspended` com o motivo; senha errada → `401` genérico.
4. Suspender com pedido em andamento → `409 order_in_progress`; conta ADM → `409 target_is_admin`.
5. Reativar → login volta a funcionar.
6. Tornar ADM e entrar → Painel; remover o último ADM → `409 last_admin`.
7. Conta Google que vira ADM → `details.codeSent: true` e o código na caixa da 005.
8. Bloquear avaliação → some do público e da média; desbloquear volta; destacar outra troca a
   atual; excluir → o cliente pode avaliar de novo.
9. Cliente em qualquer rota desta fatia → `403`; toda ação aparece na auditoria.
