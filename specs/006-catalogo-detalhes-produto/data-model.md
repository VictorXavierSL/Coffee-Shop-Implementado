# Data Model: Catálogo, Detalhes do Grão, Avaliações, Favoritos e Indicação do Dia (onda 3)

**Spec**: [spec.md](spec.md) | **Research**: [research.md](research.md)

## Migração `server/migrations/005_catalog.sql`

### `beans` (nova)

| Coluna | Tipo | Regra |
|---|---|---|
| `id` | `TEXT` PK | `^[a-z0-9_]{1,40}$` |
| `name` | `TEXT NOT NULL` | 2–60 caracteres |
| `origin` | `TEXT NOT NULL` | 2–60 caracteres |
| `roast` | `TEXT NOT NULL` | `light`, `medium` ou `dark` (na tela: clara, média, escura) |
| `illustration` | `TEXT NOT NULL` | chave da arte do saco no DS, `^[a-z0-9_]{1,40}$` (research R9) |

### `products` (alterada)

| Mudança | Tipo | Regra |
|---|---|---|
| + `bean_id` | `TEXT NULL REFERENCES beans (id)` | café sem grão → o app oculta o cartão do grão |
| + `bitterness`, `sweetness`, `acidity`, `body` | `NUMERIC(2,1) NULL` | `BETWEEN 0 AND 5` e passo de 0,5 (`v * 2 = trunc(v * 2)`); `NULL` = índice ausente (oculto), diferente de 0 |
| − `rating`, `review_count` | removidas | passam a ser calculadas das avaliações (research R2) |

### `product_sizes` (alterada)

| Mudança | Tipo | Regra |
|---|---|---|
| + `ml` | `INT NOT NULL` | `BETWEEN 30 AND 1000`; a migração preenche S = 150, M = 250, L = 350 |

### `favorites` (nova)

| Coluna | Tipo | Regra |
|---|---|---|
| `user_id` | `TEXT NOT NULL REFERENCES users (id) ON DELETE CASCADE` | |
| `product_id` | `TEXT NOT NULL REFERENCES products (id) ON DELETE CASCADE` | |
| `created_at` | `TIMESTAMPTZ NOT NULL` | relógio do servidor |
| PK | `(user_id, product_id)` | um favorito por café; `PUT` repetido não duplica |
| índice | `(user_id, created_at DESC)` | lista da caixa de favoritos |

### `product_reviews` (nova; a 019 grava, a 026 modera)

| Coluna | Tipo | Regra |
|---|---|---|
| `id` | `TEXT` PK | `^[a-z0-9_]{1,40}$` |
| `product_id` | `TEXT NOT NULL REFERENCES products (id) ON DELETE CASCADE` | |
| `user_id` | `TEXT NOT NULL REFERENCES users (id) ON DELETE CASCADE` | |
| `rating` | `SMALLINT NOT NULL` | 1–5 |
| `comment` | `TEXT NULL` | 1–250 caracteres e não só espaços (`btrim(comment) <> ''`); vazio vira `NULL` |
| `created_at`, `updated_at` | `TIMESTAMPTZ NOT NULL` | |
| único | `(product_id, user_id)` | uma avaliação por cliente por café (editável na 019) |
| índice | `(product_id, created_at DESC, id)` | lista e paginação |

Colunas da 019 (pedido de origem) e da 026 (bloqueio, destaque) **não** entram agora (regra 7).

### Média e total (consulta única)

`rating` = `round(avg(rating)::numeric, 1)` (meio para cima) ou `0` sem avaliações;
`reviewCount` = `count(*)`. Usada na vitrine, nos detalhes e no resumo das avaliações.

### `settings` e configuração

Variável nova do servidor (`server/.env.example`): `RECOMMENDATION_CHANCE`, número de 0 a 1,
padrão `0.25` (decisão do dono). Fora da faixa → o servidor não sobe e cita a variável.

### Reset e upgrade

- `SeedBase.dataTables` ganha `product_reviews`, `favorites` e `beans`.
- `upgradeIfOutdated`: com contas e **sem grãos**, restaura ao seed atual uma vez (research R13).

## Seed

### Grãos

| id | Nome | Origem | Torra | Arte |
|---|---|---|---|---|
| `bean_cerrado` | Arábica Cerrado Mineiro | Cerrado Mineiro (MG) | média | `bag_classic` |
| `bean_sul_minas` | Arábica Sul de Minas | Sul de Minas (MG) | clara | `bag_light` |
| `bean_mogiana` | Bourbon Amarelo | Alta Mogiana (SP) | média | `bag_classic` |
| `bean_conilon` | Conilon Capixaba | Espírito Santo | escura | `bag_dark` |
| `bean_chapada` | Arábica Chapada Diamantina | Chapada Diamantina (BA) | média | `bag_light` |

### Cafés: grão e índices (amargor, doçura, acidez, corpo)

| Café | Categoria | Grão | Amargor | Doçura | Acidez | Corpo |
|---|---|---|---|---|---|---|
| Caffe Mocha | Latte | Cerrado | 3,5 | 3 | 1 | 4,5 |
| Flat White | Latte | Sul de Minas | 3 | 1,5 | 2 | 3,5 |
| Mocha Fusi | Machiato | Mogiana | 4 | 2,5 | 1 | 4 |
| Caffe Panna | Americano | Conilon | 4,5 | 3,5 | 0,5 | 4 |
| Caramel Machiato | Machiato | Chapada | 2 | 4,5 | 1,5 | 3 |
| Americano | Americano | Conilon | 4 | **0** (5 grãos claros) | 2,5 | 3 |
| Iced Latte (indisponível) | Latte | Sul de Minas | 2,5 | 2 | **ausente** (oculto) | 2,5 |

Volumes: P 150 ml, M 250 ml, G 350 ml em todos (ajustáveis por café).

### Clientes de demonstração das avaliações (não entram no app; research R3)

| id | Nome exibido | Pedidos entregues no seed (retirada) |
|---|---|---|
| `u_r1` | Carla M. | `ord_0901`: Caffe Mocha M ×2, Flat White M ×1 · `ord_0902`: Caramel Machiato M ×1, Caffe Panna M ×1 |
| `u_r2` | João P. | `ord_0903`: Caffe Mocha G ×1, Americano M ×2, Flat White M ×1 |
| `u_r3` | Marina R. | `ord_0904`: Mocha Fusi M ×1, Caffe Panna P ×1, Caffe Mocha M ×1, Caramel Machiato M ×1 |
| `u_r4` | Pedro A. | `ord_0905`: Flat White M ×2, Caramel Machiato G ×1, Mocha Fusi M ×1, Americano G ×1 |
| `u_r5` | Luana C. | `ord_0906`: Caffe Panna M ×1, Mocha Fusi G ×1, Caffe Mocha P ×1, Americano M ×1 |

Valores dos pedidos calculados com os preços do seed, sem taxa de entrega (retirada).

### Avaliações (de quem comprou)

| Café | Avaliações (nota, comentário) | Média · total |
|---|---|---|
| Caffe Mocha | Carla 5 "Equilibrado e cremoso, perfeito pro fim de tarde." · João 4 "Gostei, mas pediria menos doce." · Marina 5 (sem comentário) · Luana 5 "O chocolate não esconde o café." | 4,8 · 4 |
| Flat White | Carla 4 "Leite na medida certa." · João 4 (sem comentário) · Pedro 5 "Meu preferido para trabalhar." | 4,3 · 3 |
| Mocha Fusi | Marina 5 "Gelado é outra coisa." · Pedro 4 "Forte, do jeito que eu gosto." · Luana 4 (sem comentário) | 4,3 · 3 |
| Caffe Panna | Carla 3 "Doce demais para mim." · Marina 4 "Doce e intenso." · Luana 5 "O chantilly é fresco mesmo." | 4,0 · 3 |
| Caramel Machiato | Carla 5 "Calda de caramelo no ponto." · Pedro 4 "Calda boa, sem exagero." · Marina 5 (sem comentário) | 4,7 · 3 |
| Americano | João 4 "Encorpado e honesto." · Pedro 3 "Um pouco aguado no G." · Luana 5 "Clássico." | 4,0 · 3 |
| Iced Latte | nenhuma | "Ainda sem avaliações" |

Datas entre 2026-11-10 e 2026-11-28, depois do pedido de cada cliente.

### O que a indicação do dia mostra com o seed (research R6)

| Conta | Indicação | Motivo na tela |
|---|---|---|
| Ana (pediu Caffe Mocha em 20/11 e Americano em 25/11) | **Caffe Panna** | "Porque você pediu Americano recentemente (mesma categoria)" |
| Bia, Caio, Davi (sem pedidos) | **Caffe Mocha** (7 vendidos, o mais consumido) | "O mais pedido da loja" |

## No app (`packages/core`)

| Modelo | Mudança |
|---|---|
| `ProductSize` | + `ml` (`int?`; ausente nos dados antigos → o app não mostra o volume) |
| `Product` | + `bean` (`Bean?`), + `profile` (`SensoryProfile?`) |
| `Bean` (novo) | `id`, `name`, `origin`, `roast` (`light`/`medium`/`dark`, desconhecido → `medium`), `illustration` |
| `SensoryProfile` (novo) | `bitterness`, `sweetness`, `acidity`, `body` (`double?` cada; `null` = oculto) |
| `Review` (novo) | `id`, `authorName`, `rating`, `comment?`, `createdAt` |
| `ReviewPage` (novo) | `average`, `total`, `items`, `nextOffset?` |
| `Recommendation` (novo) | `product`, `reason` (`yourOrders`/`mostOrdered`), `basedOnName?`, `relation?` (`category`/`bean`), `chance` |

Repositórios: `CatalogRepository.reviews(productId, offset)`, `FavoritesRepository`
(`list`, `add`, `remove`), `RecommendationRepository.today()` (ou dentro do `CatalogRepository`,
a decidir nas tarefas). `FavoritesStore` passa a ser alimentado pelo servidor (research R5).
