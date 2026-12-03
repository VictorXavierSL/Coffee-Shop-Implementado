# Research: Personalizar a Bebida (023, onda 4)

Estende a 006 (detalhes, tamanhos com ml) e a 007 (carrinho no servidor, `merge_key`).

## R1. Escopo na onda 4 (ONDAS.md, regra 3)

| Item | Onda |
|---|---|
| Seções Açúcar, Leite, Adicionais e Observação nos detalhes; preço com extras; linhas separadas e "Editar" no carrinho | 4 |
| FR-009 resumo no detalhamento (016), comprovante e NFC-e (018) | **5** |
| Edge case "opções mantidas pelo ADM" (025) | **7** (aqui só o seed) |
| Testes de textos maliciosos na observação | 7 |

O resumo da personalização **já é gravado** no pedido pago nesta onda (`order_items.customization`
e `customization_summary`), para a onda 5 só exibir.

## R2. Onde ficam as opções (FR-005)

- **Decision**: tabelas `customization_options` (açúcar e leite, com preço, padrão e ordem),
  `extras` (preço por unidade, limite e disponibilidade), `products.has_milk` e `product_extras`
  (quais extras cada café aceita, com preço e limite próprios opcionais). O detalhe do produto
  (`GET /products/{id}`) ganha `customization`; as listas não carregam esse peso.
- **Rationale**: dá ao ADM (onda 7) o mesmo lugar para editar, e o seed cobre cafés com e sem leite
  e com conjuntos diferentes de extras.
- **Alternatives considered**: rota separada `GET /products/{id}/options` (uma chamada a mais em
  toda abertura dos detalhes); opções fixas no código (viola o princípio V).

## R3. Personalização canônica e soma de linhas (FR-008)

- `Customization` = `{sugar, milk|null, extras: [{id, quantity}], note|null}`.
- Forma canônica no servidor: extras com quantidade 0 removidos e ordenados por id; observação
  limpa (R5) e vazia → `null`; leite `null` em café sem leite; açúcar e leite padrão preenchidos.
- `merge_key` = `produto|tamanho|sha256(json canônico)`: igual soma a quantidade; diferente vira
  linha nova. "Editar" (`PUT /me/cart/items/{lineId}`) que deixa a linha igual a outra **junta** as
  duas (soma até 20; acima, `422 quantity_limit`).

## R4. Preço (FR-006, SC-001)

`unitPrice` da linha = preço do tamanho + leite + Σ(extra × quantidade); `lineTotal = unitPrice ×
quantity`. Só o servidor calcula; o app mostra uma **prévia** nos detalhes com os mesmos preços que
o servidor mandou em `customization` (soma local só para mostrar, sem regra nova) e o valor do
carrinho é sempre o da resposta. Teste de unidade garante prévia = servidor nos casos do seed.

## R5. Validação e observação (FR-007, FR-010, FR-012)

- Recusas `422 invalid_customization` com `details.fields` (`sugar`, `milk`, `extras[i].id`,
  `extras[i].quantity`, `note`): opção que o café não aceita, leite em café sem leite, quantidade
  acima do limite, extra indisponível, observação com mais de 100 caracteres.
- Observação: remove caracteres de controle, troca quebras de linha e tabulações por espaço,
  junta espaços repetidos, apara; só espaços → `null` (edge case). Conta os 100 depois de limpar.
- Ids de opção e extra são conferidos contra a lista do banco **antes** de qualquer uso e entram
  só como parâmetro de consulta.

## R6. Indisponível depois de ir ao carrinho (edge case)

Ao ler o carrinho (`GET /me/cart` e toda resposta `Cart`), extras e leites que ficaram
indisponíveis saem da linha, o preço é recalculado e vem um `CartNotice`
`customization_removed`: "O adicional Chantilly acabou e saiu do seu Latte.". Linhas que passam a
ser iguais são juntadas.

## R7. Interface (prévia 04 não mostra; regra 8: tokens e componentes do DS)

- Açúcar e Leite: `SelectableChip` em grupo de escolha única; leite vegetal com a legenda
  "+ R$ 2,00" (o `caption` da onda 3).
- Adicionais: componente novo `ExtraStepperRow` (nome, "+ R$ 3,00", `QuantityStepper` existente,
  dica "Máximo 2" com o "+" desativado no limite).
- Observação: `AppTextField` com contador "N/100" e `maxLength`.
- Carrinho (painel e tela): `CartItemTile` ganha a linha de resumo ("Aveia · Pouco açúcar · +2
  doses · Obs.: bem quente") e o botão "Editar".
- "Editar" abre os detalhes no modo edição (escolhas da linha, botão "Salvar alterações").

## R8. Portão de segurança de texto (constitution 1.5.0)

| Campo | Validação no servidor | Banco | Saída |
|---|---|---|---|
| `customization.note` | limpeza (R5), ≤ 100 caracteres depois de limpar | parametrizada | sempre `Text` no app; na onda 5, codificada no PDF/XML (018) |
| `customization.sugar`, `milk`, `extras[].id` | formato `^[a-z0-9_]{1,40}$` + presença na lista do café | parametrizada | rótulo do banco, nunca o id digitado |
| `extras[].quantity` | inteiro 0..limite | parametrizada | número |

Testes maliciosos (onda 7): `' OR '1'='1`, `<script>alert(1)</script>`, `\r\n`, `\u0000`, emoji
combinado e 10 000 caracteres na observação (esperado: limpo ou `422`, nunca eco como marcação);
ids com SQL → `422 invalid_customization`.

## R9. Portão de acesso

Sem rota nova restrita além das do carrinho (007, research R10); `PUT /me/cart/items/{lineId}` só
no próprio carrinho (`404 cart_line_not_found`).
