# Contrato 1.2.0: catálogo da onda 3 (fatia da 006)

**Base**: contrato 1.1.0 (`packages/api_contract/openapi.yaml`). **Mudança**: MINOR (só
acréscimos). Vira YAML no `openapi.yaml`, entra no `docs/API_CHANGELOG.md` e em `docs/API.md`
antes do simulador, do servidor e do app (princípio VI). `X-Contract-Version: 1.2.0`.

Todas as rotas desta fatia exigem login (`Authorization: Bearer`) e passam pela barreira dos
termos da 021-A (`403 terms_acceptance_required`).

## 1. `Product` ganha grão, perfil e volume

Em `GET /products`, `GET /products/{id}`, `GET /me/favorites` e `GET /me/recommendation`:

```json
{
  "id": "p_caffe_mocha",
  "name": "Caffe Mocha",
  "rating": 4.8,
  "reviewCount": 4,
  "sizes": [
    { "code": "S", "price": 12.90, "ml": 150 },
    { "code": "M", "price": 14.90, "ml": 250 },
    { "code": "L", "price": 17.90, "ml": 350 }
  ],
  "bean": { "id": "bean_cerrado", "name": "Arábica Cerrado Mineiro", "origin": "Cerrado Mineiro (MG)", "roast": "medium", "illustration": "bag_classic" },
  "profile": { "bitterness": 3.5, "sweetness": 3.0, "acidity": 1.0, "body": 4.5 }
}
```

- `bean`: objeto ou `null`. `roast`: `light`, `medium` ou `dark`.
- `profile`: objeto ou `null`; cada índice é número de 0 a 5 em passos de 0,5, ou `null`
  (ausente: o app oculta).
- `sizes[].ml`: inteiro de 30 a 1000.
- `rating` e `reviewCount` passam a ser **calculados** das avaliações (mesmo formato da 1.0.0):
  `rating` com 1 casa, `0` sem avaliações.

## 2. `GET /products/{id}/reviews`

| Parâmetro | Regra |
|---|---|
| `limit` (opcional) | inteiro 1–20, padrão 5 |
| `offset` (opcional) | inteiro 0–10000, padrão 0 |

**`200 OK`**

```json
{
  "average": 4.8,
  "total": 4,
  "items": [
    { "id": "rv_01", "authorName": "Luana C.", "rating": 5, "comment": "O chocolate não esconde o café.", "createdAt": "2026-11-28T18:00:00Z" },
    { "id": "rv_02", "authorName": "Marina R.", "rating": 5, "comment": null, "createdAt": "2026-11-25T10:00:00Z" }
  ],
  "nextOffset": 5
}
```

- Ordem: da mais recente para a mais antiga (desempate por `id`).
- `authorName`: primeiro nome + inicial do sobrenome, montado pelo servidor.
- `comment`: texto puro ou `null`. `nextOffset`: `null` quando não há mais.
- Sem avaliações: `average: 0`, `total: 0`, `items: []`, `nextOffset: null`.

Erros: `400 validation_error` (id, `limit` ou `offset` fora da regra), `401`, `403
terms_acceptance_required`, `404 product_not_found`.

## 3. Favoritos

### `GET /me/favorites`

**`200 OK`**: `{ "items": [Product, ...] }`, do favoritado mais recente ao mais antigo, inclusive
cafés indisponíveis (`isAvailable: false`). Erros: `401`, `403 terms_acceptance_required`.

### `PUT /me/favorites/{productId}`

Favorita. **`204 No Content`**, também quando já era favorito (idempotente). Sem corpo.
Erros: `400 validation_error`, `401`, `403`, `404 product_not_found`.

### `DELETE /me/favorites/{productId}`

Desfavorita. **`204 No Content`**, também quando não era favorito (idempotente).
Erros: `400 validation_error`, `401`, `403`. (Produto inexistente → `204`: não há o que remover.)

## 4. `GET /me/recommendation`

**`200 OK`**

```json
{
  "product": { "id": "p_caffe_panna", "name": "Caffe Panna", "...": "Product completo" },
  "reason": "your_orders",
  "basedOn": { "productId": "p_americano", "name": "Americano" },
  "relation": "category",
  "chance": 0.25
}
```

- `reason`: `your_orders` (com `basedOn` e `relation`: `category` ou `bean`) ou `most_ordered`
  (`basedOn` e `relation` vêm `null`).
- `chance`: de 0 a 1 (`RECOMMENDATION_CHANCE` do servidor). O **app** sorteia se mostra.
- Mesma conta e mesmos dados → mesma indicação (determinística).

**`204 No Content`**: nenhum café disponível para indicar. Erros: `401`, `403
terms_acceptance_required`.

## Regras para a bateria (`contract_suite.dart`)

1. Todo produto tem `sizes[].ml` e as chaves `bean` e `profile` (valor ou `null`); índices em
   passos de 0,5.
2. `rating` e `reviewCount` do produto batem com `average` e `total` de `/reviews`.
3. `/reviews`: paginação com `limit`/`offset` sem repetir nem pular itens; `nextOffset` `null`
   no fim; `limit`/`offset` inválidos → `400`; produto inexistente → `404`.
4. Favoritos: `PUT` duas vezes → um item só; `DELETE` duas vezes → `204`; a lista sobrevive a um
   login novo (outra sessão); a conta B não vê os favoritos da A; inexistente no `PUT` → `404`.
5. Indicação: Ana → Caffe Panna (`your_orders`, `category`, `basedOn` Americano); Davi →
   Caffe Mocha (`most_ordered`); `chance` entre 0 e 1; produto indicado sempre disponível.
6. Sem token → `401` em todas as rotas novas; textos maliciosos no `productId` → `400`.
