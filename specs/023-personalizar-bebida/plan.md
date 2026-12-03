# Implementation Plan: Personalizar a Bebida (onda 4)

**Branch**: `dev` (diretório `specs/023-personalizar-bebida`) | **Date**: 2026-12-03 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/023-personalizar-bebida/spec.md`

**Escopo**: terceira spec da **onda 4**, depois da 007 (carrinho no servidor) e da 015. Estende os
detalhes da 006. Notas cruzadas (research R1): resumo no detalhamento, comprovante e NFC-e (016,
018) → onda 5 (o resumo já é gravado no pedido aqui); opções editadas pelo ADM (025) → onda 7.

**Parada obrigatória**: depois de `/speckit-tasks` e `/speckit-analyze` da onda, pedir aprovação.

## Summary

Os detalhes do café ganham, abaixo dos tamanhos, **Açúcar** (escolha única, sem custo), **Leite**
(só nos cafés com leite; vegetais + R$ 2,00), **Adicionais** com quantidade e limite, e
**Observação** de até 100 caracteres. Opções, preços e limites vêm do servidor no detalhe do
produto. O **servidor** calcula o preço da linha, valida a personalização, monta o resumo e junta
linhas iguais; personalizações diferentes viram linhas separadas no carrinho, cada uma com o resumo
e **"Editar"** (abre os detalhes com as escolhas e "Salvar alterações"). Contrato continua na
**1.3.0** (terceira fatia).

## Technical Context

**Language/Version**: Dart ≥ 3.6 / Flutter ≥ 3.27.

**Primary Dependencies**: nenhuma nova.

**Storage**: Postgres; migração `009_customization.sql` ([data-model.md](data-model.md)).

**Testing**: bateria "personalização 1.3.0" (regras 1–9 do [contrato](contracts/customization-1.3.0.md));
unidade no servidor: forma canônica + `merge_key`, limpeza da observação, resumo e preço; ViewModel
dos detalhes (padrões, leite oculto, limite do "+", prévia de preço igual à do servidor, troca de
tamanho mantendo escolhas, modo edição) e do carrinho (resumo e "Editar").

**Target Platform**: web e Android/iOS.

**Project Type**: app Flutter + servidor de demonstração.

**Performance Goals**: SC-002 (5 toques dos detalhes ao carrinho); escolhas sem chamada ao
servidor até "Adicionar".

**Constraints**: preço do carrinho sempre o do servidor (SC-001, ao centavo); 0 personalizações
inválidas aceitas mesmo por chamada direta (SC-003).

**Scale/Scope**: 1 cena alterada a fundo (`product_detail`, com modo edição), 2 ajustadas
(`order`, `cart_panel`); 1 rota nova e 2 alteradas; 3 tabelas novas e 3 alteradas; 1 componente
novo no DS (`ExtraStepperRow`) e 1 alterado (`CartItemTile` com resumo e "Editar").

## Constitution Check

*GATE: checado antes da pesquisa e de novo depois do desenho.* Constitution **2.2.0**.

| Princípio | Situação |
|---|---|
| I. Camadas | OK. Validação, preço, resumo e soma de linhas no servidor; o app só mostra a prévia com os preços recebidos. |
| II. Cenas MVVM | OK. `product_detail` ganha o estado das escolhas e o modo edição; abrir a edição é do coordinator do carrinho. |
| III. DS fiel à prévia 04 | OK. A prévia não mostra a personalização; seções com `SelectableChip`, `QuantityStepper`, `AppTextField` e tokens (regra 8). |
| IV. Componentes | OK. `ExtraStepperRow` com os três arquivos, exportado e no Sample App; `CartItemTile` estendido. |
| V. Servidor como única fonte | OK. Opções, preços, limites e disponibilidade do servidor; o seed tem cafés com e sem leite e conjuntos diferentes de extras (FR-005). |
| VI. Contrato primeiro | OK. Fatia [customization-1.3.0](contracts/customization-1.3.0.md) e bateria antes do código. |
| VII. Simulações | Sem integração nova. |
| VIII. Segurança | OK. Portão de texto: research R8 (observação limpa e limitada no servidor, ids conferidos contra a lista, parametrizado, exibição como texto). Portão de acesso: research R9. |
| IX. Testabilidade | OK. Canonicalização, resumo e preço puros no servidor; fakes do `ProductDetailServer`. |
| X. Dependências mínimas | OK. |
| Moeda | OK. "+ R$ 2,00" etc. |
| README prevalece | Refletir no README: personalização nos detalhes e no carrinho. Sem divergência. |

**Resultado**: aprovado, sem exceções.

## Project Structure

### Documentation (this feature)

```text
specs/023-personalizar-bebida/
├── spec.md
├── plan.md
├── research.md          # R1–R9
├── data-model.md        # migração 009_customization, seed, regras
├── quickstart.md
├── contracts/
│   └── customization-1.3.0.md
└── tasks.md
```

### Source Code (repository root)

```text
packages/api_contract/   openapi.yaml (CustomizationOptions, Customization, PUT /me/cart/items/{lineId}); bateria
packages/core/lib/src/   models (CustomizationOptions, OptionGroup, ExtraOption, Customization); CartRepository.update;
                         simulador com as mesmas regras
packages/design_system/lib/src/components/
├── extra_stepper_row/                    # nome, "+ R$ 3,00", stepper, "Máximo 2"
└── cart_item_tile/                       # + resumo da personalização e "Editar"

server/
├── migrations/009_customization.sql
├── lib/src/cart/customization.dart       # canonicalize, validate, price, summary (puros)
├── lib/src/cart/cart_routes.dart         # POST com customization; PUT /me/cart/items/{lineId}
├── lib/src/catalog/catalog_routes.dart   # Product.customization no detalhe
├── lib/src/orders/order_routes.dart      # grava customization e resumo no pedido
└── lib/src/seed/seed_base.dart           # opções, extras, has_milk, product_extras

lib/scenes/
├── product_detail/     # seções, prévia, "Adicionar" com personalização, modo edição "Salvar alterações"
├── order/  cart_panel/ # resumo e "Editar"

docs/  API.md, API_CHANGELOG.md, DESIGN_SYSTEM.md, INTER_TELAS.md (invalid_customization, aviso de extra removido)
```

**Structure Decision**: a mesma das ondas anteriores.

## Ordem de implementação (para o `/speckit-tasks`)

1. Fatia 1.3.0 da personalização + docs + bateria (falhando).
2. Simulador.
3. Servidor: migração, seed, funções puras, rotas; bateria verde.
4. `core`: modelos e repositório.
5. DS: `ExtraStepperRow`, `CartItemTile` + Sample App.
6. App: detalhes, carrinho ("Editar"); testes das ViewModels.
7. Docs e README.

## Complexity Tracking

Sem violações da constitution.
