# Contrato 1.1.0 — fatia da onda 2 (014-A)

Mesma fatia da [005](../../005-autenticacao-contas/contracts/auth-1.1.0.md) e da
[021-A](../../021-termos-privacidade/contracts/legal-1.1.0.md).

## Modelos

- `DeliveryAddress` (novo; o `Address` da 1.0.0 — `title`, `line` — não muda, princípio VI): `cep`, `street`, `district`, `block`, `lot`, `complement?`, `reference?`, `city`,
  `state`, `pointStatus` (`pending` | `confirmed`), `formatted`.
- `CepResult`: `street?`, `district?`, `city`, `state`, `source` (`viacep` | `cache` | `fallback`).
- `User` ganha `hasAddress` (bool) e `deliveryAddress` (`DeliveryAddress` ou `null`); `User.address` (1.0.0) continua igual, derivado do endereço salvo.

## Rotas

| Método | Rota | Corpo | Sucesso | Erros |
|---|---|---|---|---|
| GET | `/cep/{cep}` | — (Bearer) | `200 CepResult` | `422 invalid_cep` "Informe um CEP com 8 dígitos.", `404 cep_not_found` "CEP não encontrado. Confira os números.", `422 outside_service_area` "Entregamos apenas em Palmas - TO.", `429 too_many_attempts` |
| PUT | `/me/address` | `cep`, `street`, `district`, `block`, `lot`, `complement?`, `reference?` (Bearer) | `200 DeliveryAddress` | os mesmos do `/cep` + `422 validation_error` (`details.block`: "Informe a quadra.", `details.lot`: "Informe o lote.") |

## Regras que a bateria confere

1. CEP de Palmas (pelo provedor simulado nos testes) → `200` com rua e setor; CEP de outra cidade →
   `422 outside_service_area`; CEP inexistente → `404`.
2. Provedor fora do ar → `200` com `source: "fallback"` e sem rua/setor, **nunca** `503`.
3. `PUT /me/address` refaz a validação (ignora `city`/`state` vindos do app) e o `GET /me` passa a
   ter `hasAddress: true`.
4. A segunda consulta do mesmo CEP vem de `cache` (o provedor não é chamado de novo).
5. Textos maliciosos nos campos → `422` ou guardados e devolvidos como texto puro.
