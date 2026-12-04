# Research — 024 (Painel de ADM, base)

- **R1 — Papel conferido no banco em toda chamada.** O middleware `requireRole` lê `users.role`
  pelo `userId` da sessão. Alternativa (papel no token) descartada: não derruba a sessão quando o
  papel muda (US1 cenário 4). Custo: 1 consulta por chamada de ADM, aceitável.
- **R2 — Recusa genérica.** Cliente, entregador ou ADM rebaixado → `403 forbidden` ("Acesso
  negado."), sem dizer que a rota existe; grava `access_denials` (conta, método, rota, data). ADM
  rebaixado com sessão aberta: o app recebe `403 admin_required` no painel e volta ao login.
- **R3 — Só com senha.** `/auth/external`, `/auth/remembered` e `/auth/resume` com conta ADM → `403
  staff_password_only`; login com senha de ADM ignora o "lembrar". Conta ADM sem senha: o
  servidor dispara o código da 005 (`password_reset`) e responde `403 staff_password_only` com
  `details.codeSent: true`.
- **R4 — Índices do dia.** Fuso de Palmas (`America/Araguaina`, UTC−3 fixo): `[00:00, 24:00)` local
  convertido para UTC. Vendas = soma de `payment_attempts.amount` aprovados do dia − reembolsos
  concluídos do dia; pedidos = aprovados criados no dia; em aberto = aprovados não fechados
  (`OrderStatusMachine.closed`); análises = `delivery_reviews` sem decisão.
- **R5 — Registro só de acréscimo.** Tabela `audit_log` com trigger `BEFORE UPDATE OR DELETE`
  que levanta erro; `admin_username` copiado no momento (sobrevive à exclusão da conta, edge case).
  `before`/`after` em `JSONB`, montados pelo servidor e passados por `AuditLog.redact` (tira
  `password`, `token`, `number`, `cvv`).
- **R6 — Senha de novo.** Cabeçalho `X-Admin-Password` (nunca no corpo nem no log), conferido com
  o hash e com o limitador da 010 (`pwd:<id>`, 5 erros → `429`). Falta ou erro → `403
  reauth_required`. (Decisão A-1: a cada ação sensível, plan.md.)
- **R7 — Paginação.** Cursor opaco `created_at|id` como o histórico da 010; 20 por vez.
- **R8 — App.** Mesma app e mesmo login; `PostLoginRouter` decide pela `User.role` (o servidor já
  manda `role` no `User`); cenas de ADM não registram o `NotificationPoller` nem o carrinho.
