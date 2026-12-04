# Contrato 1.6.0 — fatia da 030 (perfil em análise e bloqueado)

Mudanças:
- Login, external, remembered e resume, **com credenciais certas**: `403 account_under_review`
  ("Seu perfil está em análise.") ou `403 account_suspended` (`details.reason`). Credenciais
  erradas: `401 invalid_credentials` (sem mudança).
- Qualquer rota autenticada de conta em análise ou bloqueada → o mesmo `403`, e as sessões da conta
  são encerradas.
- ADM: `POST /admin/users/{id}/review` ★ `{ note? }` e `POST /admin/users/{id}/review/end` ★ →
  `200 AdminUserDetail`; erros `409 order_in_progress`, `409 courier_busy`, `409 last_admin`.

## Regras da bateria

1. `cliente_analise` com a senha certa → `403 account_under_review` sem `reason`; senha errada →
   `401`.
2. `cliente_bloqueado` com a senha certa → `403 account_suspended` com o motivo; senha errada → `401`.
3. ADM coloca a Ana em análise → o token dela passa a receber `403 account_under_review`; encerrar
   → login volta a funcionar.
4. Em análise e depois suspensa → `account_suspended`.
5. Nota de 501 caracteres → `400`; a nota nunca aparece nas respostas para o cliente.
6. Colocar em análise o último ADM → `409 last_admin`; com pedido em andamento → `409`.
