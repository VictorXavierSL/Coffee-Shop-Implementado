# Contrato 1.1.0 — fatia da onda 2 (021-A)

Mesma fatia da [005](../../005-autenticacao-contas/contracts/auth-1.1.0.md): a onda 2 publica a
**1.1.0** uma vez só, com 005, 021-A e 014-A.

## Modelos

- `LegalDocument`: `type`, `version`, `title`, `body`, `effectiveAt`, `changesSummary?`.
- `LegalVersions`: `terms`, `privacy`, `credits` (só as versões e as datas).
- `User` ganha `termsAccepted` (bool).

## Rotas

| Método | Rota | Corpo | Sucesso | Erros |
|---|---|---|---|---|
| GET | `/legal` | — | `200 LegalVersions` | — |
| GET | `/legal/{type}` | — | `200 LegalDocument` | `404 not_found` (tipo fora da lista) |
| POST | `/auth/register` (005) | + `acceptedTerms: {termsVersion, privacyVersion}` | `201 AuthResult` | + `422 validation_error` (`details.acceptedTerms`), `409 terms_outdated` (`details`: versões vigentes) |
| POST | `/me/legal-acceptance` | `termsVersion`, `privacyVersion` (Bearer) | `200 User` (`termsAccepted: true`) | `409 terms_outdated`, `422 validation_error` |
| POST | `/demo/legal/{type}/publish` | `changesSummary` (`X-Demo-Key`, só `DEMO_MODE`) | `200 LegalDocument` (versão + 0.1) | `403 demo_disabled` (modo desligado ou chave errada, como o `/demo/reset` da 1.0.0) |

## Barreira

Toda rota autenticada, menos `GET /me`, `POST /me/legal-acceptance` e `POST /auth/logout`, responde
`403 terms_acceptance_required` (`details`: versões vigentes) quando a conta não aceitou as versões
vigentes dos Termos e da Política.

## Regras que a bateria confere

1. `GET /legal` e `GET /legal/{type}` respondem sem login; `type` desconhecido → `404`.
2. Cadastro sem `acceptedTerms` → `422`; com versão velha → `409 terms_outdated`; com a vigente →
   `201` e o aceite gravado.
3. Depois de publicar uma versão nova: `GET /products` com a sessão aberta → `403
   terms_acceptance_required`; `GET /me` responde com `termsAccepted: false`; depois do aceite, a
   rota volta a responder `200`.
4. Corpo dos documentos com `<script>` volta igual (texto), sem nenhuma transformação.
