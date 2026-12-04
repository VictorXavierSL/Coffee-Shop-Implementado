# Data Model: Personalizar a Bebida (023, onda 4)

Migração `server/migrations/009_customization.sql`. Depende da `007_cart_payment.sql`.

## Tabelas novas

### `customization_options`

| Coluna | Tipo | Regra |
|---|---|---|
| `id` | TEXT PK | `^[a-z0-9_]{1,40}$` (ex.: `sugar_less`, `milk_oat`) |
| `group_code` | TEXT | `sugar` ou `milk` |
| `label` | TEXT | "Pouco", "Aveia" |
| `summary_label` | TEXT | no resumo: "Pouco açúcar", "Aveia" |
| `price` | NUMERIC(10,2) | ≥ 0 (açúcar sempre 0) |
| `is_default` | BOOLEAN | um padrão por grupo (índice único parcial) |
| `is_available` | BOOLEAN | |
| `position` | INT | |

### `extras`

| Coluna | Tipo | Regra |
|---|---|---|
| `id` | TEXT PK | `extra_shot`, `extra_whipped`, `extra_caramel`, `extra_chocolate`, `extra_cinnamon` |
| `name` | TEXT | "Dose extra de espresso" |
| `short_singular`, `short_plural` | TEXT | no resumo: "+1 dose", "+2 doses"; "+1 chantilly" |
| `price` | NUMERIC(10,2) | > 0 |
| `max_quantity` | INT | 1–5 |
| `is_available` | BOOLEAN | |
| `position` | INT | |

### `product_extras`

| Coluna | Tipo | Regra |
|---|---|---|
| `product_id` | TEXT → `products(id)` ON DELETE CASCADE | |
| `extra_id` | TEXT → `extras(id)` | |
| `price_override` | NUMERIC(10,2) NULL | preço próprio no café |
| `max_override` | INT NULL | limite próprio no café |

PK `(product_id, extra_id)`.

## Tabelas alteradas

- `products`: + `has_milk BOOLEAN NOT NULL DEFAULT false`.
- `cart_lines`: + `customization JSONB NOT NULL DEFAULT '{}'` (forma canônica, research R3).
- `order_items`: + `customization JSONB NULL`, `customization_summary TEXT NULL`,
  `extras_total NUMERIC(10,2) NOT NULL DEFAULT 0` (preços do momento do pagamento; exibidos na
  onda 5).

## Seed (preços da spec, ajustáveis)

- Açúcar: Sem açúcar, Pouco, **Normal** (padrão), Muito, Adoçante — R$ 0,00.
- Leite: **Integral** (padrão), Desnatado, Sem lactose — R$ 0,00; Aveia, Amêndoa — R$ 2,00.
- Extras: dose extra R$ 3,00 (máx. 2), chantilly R$ 2,50 (máx. 1), calda de caramelo R$ 2,00
  (máx. 2), calda de chocolate R$ 2,00 (máx. 2), canela R$ 0,50 (máx. 1).
- Com leite: Caffe Mocha, Flat White, Caramel Machiato, Iced Latte, Mocha Fusi. Sem leite:
  Americano, Caffe Panna.
- Conjuntos de extras diferentes: Americano só dose extra e canela; Caffe Panna sem chantilly
  (já vem com); os demais aceitam todos.

## Regras

- Preço da linha e soma de linhas: research R3 e R4.
- Resumo (servidor, ordem fixa, com `summary_label` e `short_*`): leite (se diferente do padrão) ·
  açúcar (se diferente do padrão) · extras ("+2 doses", "+1 chantilly") · "Obs.: <texto>". Sem
  nada diferente do padrão → `null`.

## No app (`packages/core`)

| Modelo | Campos |
|---|---|
| `CustomizationOptions` (em `Product`) | `sugar` (`OptionGroup`), `milk` (`OptionGroup?`), `extras` (`ExtraOption[]`), `noteMaxLength` |
| `OptionGroup` | `options` (`id`, `label`, `price`), `defaultId` |
| `ExtraOption` | `id`, `name`, `price`, `maxQuantity`, `isAvailable` |
| `Customization` | `sugar`, `milk`, `extras` (`Map<String, int>`), `note`; `toJson()` |
| `CartLine` | + `customization`, `customizationSummary` |
