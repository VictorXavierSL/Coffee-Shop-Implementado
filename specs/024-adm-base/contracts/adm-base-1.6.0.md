# Contrato 1.6.0 — fatia da 024 (Painel de ADM, base)

Todas as rotas `/admin/*` exigem token **e** papel ADM (conferido no banco a cada chamada).

| Método e caminho | Resposta | Erros |
|---|---|---|
| `GET /admin/dashboard` | `200 AdminDashboard { salesToday, ordersToday, openOrders, pendingReviews, computedAt }` | 401, `403 forbidden` |
| `GET /admin/orders?filter=today\|open\|all&status=&cursor&limit` | `200 { items: AdminOrderSummary[], nextCursor }` (20 por vez) | 400, 401, 403 |
| `GET /admin/orders/{id}` | `200 AdminOrder` (itens com personalização, valores, etapa, pagamento sem cartão além dos 4 últimos, entrega, histórico de etapas, cliente: nome e @usuário) | 401, 403, 404 |
| `GET /admin/audit?from&to&adminId&type&cursor&limit` | `200 { items: AuditEntry[], nextCursor }` | 400, 401, 403 |

Mudanças em rotas existentes:
- `POST /auth/external`, `POST /auth/remembered` e `POST /auth/resume` com conta ADM → `403 staff_password_only`
  ("Contas ADM entram só com senha."; `details.codeSent: true` quando a conta não tem senha).
- `POST /auth/login` de ADM: nunca devolve lembrete (`rememberToken` ausente).
- `User.role` já consta no schema (`cliente | adm | entregador`); nada muda nele.

Ações sensíveis (025, 026, 030): cabeçalho `X-Admin-Password`; falta ou senha errada → `403
reauth_required`; 5 erros → `429`.

## Regras da bateria

1. Cliente, entregador e sem token em cada rota `/admin/*` → `403` / `401`, e a tentativa do
   cliente fica em `access_denials` (contagem sobe).
2. `admin` → `200` em todas as rotas; `AdminDashboard` bate com a contagem direta do seed.
3. `/auth/external` com a conta Google que virou ADM → `403 staff_password_only`.
4. Login de ADM com "lembrar" → sem lembrete.
5. Conta rebaixada a cliente com sessão aberta → próxima chamada `/admin/*` → `403`.
6. `filter` desconhecido ou `cursor` adulterado → `400`.
7. `GET /admin/audit` mais novo primeiro, 20 por vez; `before`/`after` nunca trazem `password`,
   `token`, `number`, `cvv`.
8. `UPDATE`/`DELETE` direto no `audit_log` falha (teste de integração do servidor).

## Aba Demonstração (US4, FR-013)

- Todas as rotas `/demo/*` passam a exigir **papel ADM** (além de `DEMO_MODE=true`): sem token →
  `401`; cliente ou entregador → `403 forbidden` (registrado em `access_denials`).
- Exceções: `GET /demo/inbox` (recuperação de senha, sem sessão) e `POST /demo/reset` (aceita a
  chave de reset das suítes **ou** um ADM).
- Toda operação `/demo/*` feita por ADM grava `audit_log` (`action: demo.<operação>`).
- `GET /admin/demo` → `200 { enabled, operations: [...] }`, para o app montar a aba (com
  `DEMO_MODE=false`, `enabled: false` e a aba some).

9. Cliente chamando `POST /demo/orders/{id}/advance` → `403`; ADM → `200` e entrada no registro.
10. `GET /demo/inbox` continua sem papel ADM.
