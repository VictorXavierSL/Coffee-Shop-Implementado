# Contrato 1.5.0 — fatia da 021-B (meus dados e excluir conta)

Rotas com token e barreira de termos.

```yaml
ReauthRequest:                 # um dos dois
  password?: string(1..128)    # conta com senha
  grant?: string               # conta Google/Apple: autorização simulada do provedor (005)
AccountDeletionPreview:
  required: [deletes, keeps, orderInProgress, refundAvailable, confirmWith]
  deletes: string[]            # "perfil e foto", "endereço", "cartões", ...
  keeps: string[]              # "pedidos e notas fiscais, sem o seu nome"
  orderInProgress: boolean
  refundAvailable: Money|null  # reembolso disponível não solicitado (017)
  confirmWith: enum [password, word]   # word = digitar EXCLUIR
AccountDeletionRequest:
  password?: string(1..128)
  word?: string(1..20)         # "EXCLUIR"
  acceptRefundLoss: boolean    # obrigatório true quando refundAvailable != null
```

| Método e caminho | Corpo | Resposta | Erros |
|---|---|---|---|
| `POST /me/data-export` | `ReauthRequest` | `200 application/json` (arquivo, `Content-Disposition: attachment; filename="meus-dados-AAAA-MM-DD.json"`) | 400 (`password: invalid`/`grant: invalid`), 401, 403, `429 export_too_soon` |
| `GET /me/deletion` | — | `200 AccountDeletionPreview` | 401, 403 |
| `POST /me/delete` | `AccountDeletionRequest` | `204` | 400 (`password: invalid`, `word: invalid`), 401, 403, `409 order_in_progress`, `409 refund_not_accepted`, `409 last_admin`, 429 |

## Regras

1. Exportar com a senha certa → `200`, JSON válido com `perfil`, `endereco`, `cartoes` (só bandeira,
   4 últimos, nome, validade), `pedidos`, `pagamentos`, `avaliacoes`, `favoritos`, `notificacoes`,
   `cupons`, `aceites`.
2. O arquivo **não** contém `password_hash`, senha, tokens, número completo de cartão nem CVV
   (busca pelos valores conhecidos do seed).
3. Senha errada → `400`; segunda exportação em menos de 1 hora → `429 export_too_soon` com
   "Você já baixou seus dados há pouco. Tente de novo em alguns minutos.".
4. Texto do cliente iniciado por `=` sai com apóstrofo na frente.
5. `GET /me/deletion` com pedido em andamento → `orderInProgress: true`; `POST /me/delete` →
   `409 order_in_progress` ("Você tem um pedido em andamento. Espere a entrega ou cancele o
   pedido antes de excluir a conta.") e nada muda.
6. Reembolso disponível e `acceptRefundLoss: false` → `409 refund_not_accepted`; com `true` → exclui.
7. Exclusão certa → `204`; o token atual e os outros recebem `401`; login com o e-mail e com o
   usuário → credenciais inválidas; um cadastro novo com o mesmo e-mail e usuário funciona.
8. Depois da exclusão, o pedido antigo continua existindo sem dono, e a avaliação do café aparece
   como "Cliente"; perfil, endereço, cartões, favoritos e notificações sumiram.
9. Conta Google/Apple confirma com `word: "EXCLUIR"` (espaços nas pontas ignorados); outra palavra → `400`.
10. `POST /demo/reset` recria as contas de demonstração excluídas.
