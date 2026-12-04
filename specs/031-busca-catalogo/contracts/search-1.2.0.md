# Contrato 1.2.0: fatia da busca e do catálogo (031)

Segunda fatia da versão **1.2.0** (a primeira é a da 006:
[catalog-1.2.0.md](../../006-catalogo-detalhes-produto/contracts/catalog-1.2.0.md)). Vira YAML
no `packages/api_contract/openapi.yaml`, com `docs/API.md` e `API_CHANGELOG.md` na mesma fatia.

## `GET /catalog/products`

Cliente logado (Bearer), com os termos aceitos. Não altera nada.

| Parâmetro | Regra |
|---|---|
| `q` | opcional; 2–50 caracteres depois de tirar controle e espaços das pontas; fora disso → `400 VALIDATION_ERROR` (vazio ou só espaços conta como ausente) |
| `categoryId` | opcional; padrão de id; inválido → `400`; inexistente → lista vazia |
| `limit` | 1–20, padrão 20 |
| `offset` | 0–10000, padrão 0 |

Resposta `200`:

```json
{
  "items": [ { "...": "Product 1.2.0 (o mesmo do GET /products)" } ],
  "total": 7,
  "nextOffset": null
}
```

`nextOffset` é `offset + items.length` quando há mais itens, senão `null`.

## `GET /catalog/popular`

Cliente logado. Até 5 `Product` disponíveis, do mais pedido ao menos pedido (soma das quantidades
de todos os pedidos; empate pela ordem do cardápio). Resposta `200`: `{ "items": [Product] }`.

## Regras da bateria (`contract_suite.dart`, grupo "busca 1.2.0")

1. **Acesso**: as duas rotas sem token → `401`; termos pendentes → `403`.
2. **Validação**: `q` com 1 caractere, 51 caracteres e 10 000 caracteres → `400`; `limit` 0,
   21, `-1`, `abc` → `400`; `offset` `-1`, 10001 → `400`; `categoryId` com `'`, `<`, espaço →
   `400`. Nunca `500`.
3. **Resultados com o seed** (tabela do [data-model](../data-model.md)): `mocha`, `latte`,
   `cafe`, `Café` (igual a `cafe`), `cerrado`, `minas`, `leite`, `zzz` e `%` devolvem exatamente
   os ids na ordem fixada.
4. **Paginação**: `q=leite&limit=4` → 4 itens, `total: 6`, `nextOffset: 4`; com `offset=4` → 2
   itens e `nextOffset: null`; juntar as páginas dá a lista da regra 3 sem repetir.
5. **Catálogo**: sem `q`, `total: 7` na ordem do cardápio; `categoryId=latte` → Caffe Mocha,
   Flat White, Iced Latte (`total: 3`); `categoryId=nao_existe` → `items: []`, `total: 0`.
6. **Mais pedidos**: `GET /catalog/popular` devolve Caffe Mocha primeiro (mais pedido do seed,
   006 R6) e no máximo 5 itens, sem indisponíveis.
7. **Texto malicioso**: `' OR '1'='1`, `<script>alert(1)</script>`, `_` e quebra de linha →
   `400` ou lista vazia; nunca a lista inteira.
8. **Somente leitura**: chamar as duas rotas não muda o `GET /products` nem as notas.
