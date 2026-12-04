# Contrato 1.3.0 — fatia da 023 (personalização)

Terceira fatia da onda 4, na versão **1.3.0**.

## Schemas novos

```yaml
OptionItem: { id: string, label: string, price: Money }
OptionGroup:
  required: [options, defaultId]
  options: OptionItem[]
  defaultId: string
ExtraOption:
  required: [id, name, price, maxQuantity, isAvailable]
  maxQuantity: integer 1..5
CustomizationOptions:
  required: [sugar, milk, extras, noteMaxLength]
  sugar: OptionGroup
  milk: OptionGroup|null      # null = café sem leite (seção oculta)
  extras: ExtraOption[]       # só os que o café aceita
  noteMaxLength: integer      # 100
Customization:
  sugar: string               # id; ausente = padrão
  milk: string|null           # id; ausente = padrão; proibido em café sem leite
  extras: [{ id: string, quantity: integer 0..5 }]   # máx. 10 itens
  note: string|null           # até 100 caracteres depois da limpeza
```

## Schemas alterados

- `Product` (só em `GET /products/{id}`): + `customization: CustomizationOptions|null`.
- `CartLine`: + `customization: Customization` (forma canônica) e `customizationSummary:
  string|null`.
- `POST /me/cart/items`: corpo + `customization` (opcional; ausente = tudo padrão).
- `CartNotice.code`: + `customization_removed`.

## Rota nova

| Método e caminho | Corpo | Resposta | Erros |
|---|---|---|---|
| `PUT /me/cart/items/{lineId}` | `{size, quantity, customization}` | `200 Cart` (junta com uma linha igual, se houver) | 400; 404 `cart_line_not_found`; 422 `invalid_customization`, `invalid_size`, `quantity_limit` |

## Erro novo

`422 invalid_customization` — `details.fields: [{field, rule}]` com `rule` em `not_offered`,
`unavailable`, `max_quantity`, `too_long`, `not_allowed` (leite em café sem leite).

## Regras para a bateria (grupo "personalização 1.3.0")

1. `GET /products/p_americano` → `customization.milk == null`; `p_caffe_mocha` → leite com 5
   opções, padrão `milk_whole`, `milk_oat.price == 2.00`.
2. Incluir Caffe Mocha M com aveia + 2 doses → `unitPrice` = preço M + 2,00 + 6,00.
3. Mesmo café, tamanho e personalização → soma; observação diferente → linha nova.
4. Dose extra com quantidade 3 → `422 invalid_customization` (`max_quantity`).
5. Leite em `p_americano` → `422` (`not_allowed`); extra não oferecido → `not_offered`.
6. Observação de 101 caracteres → `422` (`too_long`); "   " → `note: null`; "bem\nquente" →
   "bem quente".
7. `PUT` de uma linha deixando-a igual a outra → uma linha com a soma.
8. Resumo: aveia + pouco açúcar + 2 doses + "bem quente" → "Aveia · Pouco açúcar · +2 doses · Obs.:
   bem quente".
9. Extra marcado indisponível depois de ir ao carrinho → some da linha, preço recalculado, aviso
   `customization_removed` (só pelo simulador ou pelo teste do servidor, que altera o banco).
