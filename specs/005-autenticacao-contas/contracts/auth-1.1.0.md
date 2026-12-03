# Contrato 1.1.0 — fatia da onda 2 (005)

Acréscimos ao `packages/api_contract/openapi.yaml` (1.0.0 → **1.1.0**, MINOR). Prefixo `/v1`,
envelope de erro, datas em UTC e `X-Contract-Version` como na 1.0.0. Na implementação, este texto
vira YAML no `openapi.yaml` e casos na bateria `contract_suite.dart` **antes** do simulador e do
servidor (regra 2 do `ONDAS.md`). Histórico em `docs/API_CHANGELOG.md`.

## Modelos

- `User` ganha `provider` (`password` | `google` | `apple`) e `emailConfirmed` (bool).
  `avatarUrl` passa a apontar para `/v1/avatars/{id}` (ou `null`).
- `RememberedAccount`: `name`, `avatarUrl?`, `loginHint`, `provider`, `sessionActive`.
- `AuthResult` (login, cadastro, externo, resume): `token`, `expiresAt`, `user`, e
  `rememberToken` **só** quando o pedido trouxe `"remember": "body"` (celular nativo). Na web o
  lembrete vai no cookie `cs_remember` (`HttpOnly; SameSite=Strict; Path=/v1/auth`).

## Rotas

| Método | Rota | Corpo | Sucesso | Erros |
|---|---|---|---|---|
| POST | `/auth/login` | `identifier` (ou `email`, apelido da 1.0.0), `password`, `remember?` | `200 AuthResult` | `401 invalid_credentials` "Usuário ou senha incorretos.", `429 account_locked`, `429 too_many_attempts`, `422 validation_error` |
| POST | `/auth/register` | `name`, `username`, `email`, `password`, `remember?` | `201 AuthResult` + `emailConfirmation: "auto_approved"` | `409 email_taken`, `409 username_taken`, `422 validation_error` (`details.password`: `min_length`, `letter`, `digit`), `429 too_many_attempts` |
| POST | `/auth/external` | `provider`, `grant`, `remember?` | `200 AuthResult` | `401 invalid_grant`, `422 validation_error`, `429 too_many_attempts` |
| POST | `/auth/remembered` | `rememberToken?` (nativo; web usa o cookie) | `200 RememberedAccount` | `404 remembered_not_found` (apaga o cookie) |
| POST | `/auth/resume` | `rememberToken?` | `200 AuthResult` (token novo; lembrete girado) | `401 session_expired` (o lembrete continua: tela de senha), `404 remembered_not_found` |
| POST | `/auth/logout` | — (Bearer) | `204` (revoga sessão e lembrete; apaga o cookie) | `401 unauthorized` |
| POST | `/auth/password/forgot` | `identifier` | `202` `{message: "Se existir uma conta, enviamos um código."}` — sempre | `422 validation_error`, `429 too_many_attempts` |
| POST | `/auth/password/reset` | `identifier`, `code`, `newPassword` | `204` | `400 invalid_code` "Código inválido ou vencido. Peça um novo.", `422 validation_error`, `429 too_many_attempts` |
| PUT | `/me/avatar` | binário `image/jpeg` ou `image/png`, até 5 MB (Bearer) | `200 User` | `413 payload_too_large`, `415 unsupported_media_type`, `401 unauthorized` |
| DELETE | `/me/avatar` | — (Bearer) | `200 User` | `401 unauthorized` |
| GET | `/avatars/{id}` | — | `200` imagem, `nosniff` | `404 not_found` |
| GET | `/demo/inbox?to=` | — (só `DEMO_MODE`) | `200` `{messages: [{subject, body, createdAt}]}` (até 5) | `403 demo_disabled` com o modo desligado (como o `/demo/reset` da 1.0.0) |

## Regras que a bateria confere

1. Login: a mesma resposta (código, texto e tempo dentro de ±100 ms) para conta inexistente e senha
   errada; e-mail e usuário da mesma conta somam no mesmo contador; a 6ª tentativa → `429`.
2. 21ª falha do mesmo IP em 15 min (contas diferentes) → `429 too_many_attempts`.
3. `forgot`: o mesmo `202` e o mesmo corpo para conta que existe, que não existe e pedido antes de
   60 s; nenhuma rota fora da `/demo/inbox` devolve o código.
4. `reset`: código errado, vencido, usado e esgotado devolvem o mesmo `400 invalid_code`; depois do
   sucesso, o token antigo dá `401` e o `resume` dá `404`.
5. `resume` com um lembrete já girado → `404` e o aparelho fica revogado.
6. Resposta com cookie: `HttpOnly`, `SameSite=Strict`, `Path=/v1/auth`; CORS com
   `Access-Control-Allow-Credentials: true` só para as origens permitidas.
7. Nenhuma resposta tem `password`, `passwordHash`, `code` ou o hash do lembrete.
8. Foto: PNG com conteúdo HTML → `415`; 5 MB + 1 byte → `413`; a foto servida tem o
   `Content-Type` certo e `nosniff`.
