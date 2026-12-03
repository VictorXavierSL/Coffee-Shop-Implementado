# Data Model: Busca de Produtos e Catálogo Filtrado por Tipo (onda 3)

**Spec**: [spec.md](spec.md) | **Research**: [research.md](research.md) | Estende o
[data model da 006](../006-catalogo-detalhes-produto/data-model.md).

## Migração `server/migrations/006_search.sql`

### `products` (alterada)

| Mudança | Tipo | Regra |
|---|---|---|
| + `search_name` | `TEXT NOT NULL DEFAULT ''` | nome normalizado (minúsculas, sem acento), gravado pelo servidor |
| + `search_text` | `TEXT NOT NULL DEFAULT ''` | nome, subtítulo, descrição e nome do grão, normalizados |
| índice | `(category_id, position, id)` | catálogo filtrado e paginado |

A migração não sabe normalizar em SQL; o servidor preenche as duas colunas ao aplicar o seed (e o
upgrade da 006 já restaura a base). Um teste confere que nenhum produto fica com `search_name`
vazio.

### Normalização (`SearchText.normalize`, servidor e app)

1. tirar caracteres de controle;
2. minúsculas;
3. trocar letras acentuadas pela base (`á à â ã ä` → `a`, `ç` → `c`, `é ê` → `e`...);
4. juntar espaços repetidos e tirar os das pontas.

A mesma função existe em `packages/core` (para o app decidir se o termo tem 2 ou mais
caracteres) e no servidor (para validar e buscar). Uma tabela de casos comum testa as duas.

## No app (`packages/core`)

| Modelo | Campos |
|---|---|
| `ProductPage` (novo) | `items` (`Product`), `total`, `nextOffset?` |
| `SearchHistoryStore` (interface nova) | `Future<List<String>> read()`, `add(String term)` (sem repetir pela forma normalizada, a mais nova primeiro e com a grafia dela, no máximo 5), `clear()` |
| `MemorySearchHistory` (novo) | na web e nos testes |

No app (`lib/app/secure_search_history.dart`): `SecureSearchHistory`, com o
`flutter_secure_storage`, chave `coffee.search_history` (lista em JSON), no Android e no iOS.
Apagado em "Limpar" e no logout.

Repositório: `CatalogRepository.page({q, categoryId, offset})` e `CatalogRepository.popular()`.

## Seed

Sem dados novos. Resultados esperados com o seed da 006 (notas calculadas: Mocha 4,8, Caramel
4,7, Flat White 4,3, Fusi 4,3, Panna 4,0, Americano 4,0, Iced Latte sem nota). Ficam fixados na
bateria do contrato (regra 3):

| Termo | Resultado (na ordem) | Por quê |
|---|---|---|
| `mocha` | Mocha Fusi, Caffe Mocha | nome começa; nome contém |
| `latte` | Iced Latte, Caffe Mocha | nome contém; descrição ("latte art") |
| `cafe` | Americano | subtítulo "Café longo" sem acento; "Caffe" não contém "cafe" |
| `cerrado` | Caffe Mocha | grão "Arábica Cerrado Mineiro" |
| `minas` | Flat White, Iced Latte | grão "Sul de Minas"; desempate pela nota |
| `leite` | Caffe Mocha, Caramel Machiato, Flat White, Mocha Fusi, Americano, Iced Latte | todos pela descrição; nota, depois nome |
| `zzz`, `%` | nenhum | `%` é texto comum |

O Iced Latte aparece na busca, marcado "Indisponível" (FR-005).
