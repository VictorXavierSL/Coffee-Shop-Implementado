# Implementation Plan: Cadastro de Cartões de Demonstração — parte A (onda 4)

**Branch**: `dev` (diretório `specs/011-cadastro-cartoes`) | **Date**: 2026-12-03 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/011-cadastro-cartoes/spec.md`

**Escopo**: **011-A**, quarta spec da **onda 4**, depois da 007 (que já lista os cartões salvos no
pagamento e cobra com cartão salvo + CVV). Cobre o cadastro pelo pagamento (US1, US2, US4 e os
edge cases). A **011-B** ("Meus cartões" no perfil, listar e remover, US3/FR-006) fica para a onda 6
e vai estender este plano (ONDAS.md, regra 4).

**Parada obrigatória**: depois de `/speckit-tasks` e `/speckit-analyze` da onda, pedir aprovação.

## Summary

Na tela do pedido, com crédito ou débito, "Adicionar cartão" abre a cena nova `card_form`: uma
**imagem do cartão** que toma forma enquanto o cliente digita (bandeira reconhecida pelos
primeiros dígitos) e os campos número, nome impresso, validade e código de segurança. O app ajuda
com as mensagens no campo; o **servidor** confere só o formato (Luhn, validade, CVV), **sem
confirmar com banco**, e grava apenas bandeira, 4 últimos, nome e validade. Ao salvar, o cliente
volta ao pagamento com o cartão novo escolhido; o CVV continua sendo pedido a cada compra (007).
Contrato continua na **1.3.0** (quarta fatia).

## Technical Context

**Language/Version**: Dart ≥ 3.6 / Flutter ≥ 3.27.

**Primary Dependencies**: nenhuma nova.

**Storage**: tabela `saved_cards` da migração da 007 ([data-model.md](data-model.md)); no app, os
campos só na memória da ViewModel.

**Testing**: bateria "cartões 1.3.0" (regras 1–8 do [contrato](contracts/cards-1.3.0.md));
unidade de `CardFormat`/`CardBrand` (os mesmos casos no `core` e no servidor: Luhn, bandeiras,
agrupamento, validade no mês atual com relógio fixo); ViewModel da `card_form` (mensagem no campo
certo, imagem atualizando, descartar ao sair, limite, repetido, volta com o cartão).

**Target Platform**: web e Android/iOS.

**Project Type**: app Flutter + servidor de demonstração.

**Performance Goals**: SC-001 (cadastro em menos de 1 minuto).

**Constraints**: SC-002 (0 números completos ou CVV no banco, nas respostas e nos registros);
SC-005 (temas claro e escuro).

**Scale/Scope**: 1 cena nova (`card_form`), 1 alterada (`order`: "Adicionar cartão" e volta com o
escolhido); 1 rota nova; 1 componente novo no DS (`CardPreview`).

## Constitution Check

*GATE: checado antes da pesquisa e de novo depois do desenho.* Constitution **2.2.0**.

| Princípio | Situação |
|---|---|
| I. Camadas | OK. O servidor decide formato, bandeira, repetido e limite; o `core` tem `CardFormat` só como ajuda ao cliente; o DS desenha a imagem a partir de textos prontos. |
| II. Cenas MVVM | OK. `card_form` com os cinco papéis; o retorno do cartão ao pedido é do coordinator (`Future<SavedCard?>`). |
| III. DS fiel à prévia 04 | OK. Grupo 6 (cadastro de cartão): imagem do cartão no topo e os campos com `AppTextField` e `ActionButton` (FR-008). |
| IV. Componentes | OK. `CardPreview` com os três arquivos, exportado e no Sample App. |
| V. Servidor como única fonte | OK. Cartões salvos só no servidor. |
| VI. Contrato primeiro | OK. Fatia [cards-1.3.0](contracts/cards-1.3.0.md) e bateria antes do código. |
| VII. Simulações documentadas | OK. Cadastro sem confirmação, cartões de teste e **como trocar por tokenização real** (`CardVault` + `SimulatedCardVault`) em `docs/SIMULACOES.md` (FR-009). |
| VIII. Segurança | OK. Portão de texto: research R5 (cada campo, parametrizado, número e CVV nunca gravados nem registrados). Portão de acesso: research R6 (só a própria conta; o ADM nunca vê cartões). |
| IX. Testabilidade | OK. `CardFormat` puro com relógio injetado; fake do `CardFormServer`. |
| X. Dependências mínimas | OK. |
| Moeda e demonstração | OK. Números de teste públicos listados na documentação. |
| README prevalece | Refletir no README: cadastro de cartão de demonstração pelo pagamento e os números de teste. Sem divergência. |

**Resultado**: aprovado, sem exceções.

## Project Structure

### Documentation (this feature)

```text
specs/011-cadastro-cartoes/
├── spec.md
├── plan.md              # parte A (onda 4); a 011-B estende na onda 6
├── research.md          # R1–R7
├── data-model.md
├── quickstart.md
├── contracts/
│   └── cards-1.3.0.md
└── tasks.md
```

### Source Code (repository root)

```text
packages/api_contract/   openapi.yaml (CardCreateRequest, POST /me/cards); bateria "cartões 1.3.0"
packages/core/lib/src/   utils/card_format.dart (CardFormat, CardBrand); CardRepository.create; simulador
packages/design_system/lib/src/components/card_preview/   imagem do cartão (bandeira, número em grupos, nome, validade)

server/
├── lib/src/payments/card_brand.dart      # Luhn, bandeira, limpeza (puros)
├── lib/src/payments/card_vault.dart      # interface + SimulatedCardVault (grava só o mascarado)
└── lib/src/payments/card_routes.dart     # + POST /me/cards

lib/scenes/
├── card_form/          # nova
└── order/              # "Adicionar cartão" → card_form → volta escolhido; limite desativa o botão

docs/  API.md, API_CHANGELOG.md, SIMULACOES.md (cartões), DESIGN_SYSTEM.md, INTER_TELAS.md (card_duplicate, card_limit)
```

**Structure Decision**: a mesma das ondas anteriores.

## Ordem de implementação (para o `/speckit-tasks`)

1. Fatia 1.3.0 dos cartões + docs + bateria (falhando).
2. Simulador.
3. Servidor: `CardBrand`, `CardVault`, rota; bateria verde.
4. `core`: `CardFormat`, repositório.
5. DS: `CardPreview` + Sample App.
6. App: `card_form`, ligação com `order`; testes das ViewModels.
7. Docs e README.

## Complexity Tracking

Sem violações da constitution.

---

# Parte B — "Meus cartões" no perfil (011-B, onda 6)

**Date**: 2026-12-03 | Estende a parte A acima (ONDAS.md, regra 4); a entrada é o atalho do
perfil da **010** ([plan da 010](../010-tela-usuario/plan.md)).

## Summary (011-B)

Nova cena `my_cards` (cinco papéis), aberta pelo atalho "Meus cartões" do perfil: lista os cartões
(`GET /me/cards`, já existente) com o mini cartão da bandeira, `•••• 4242`, nome e validade;
"＋ Adicionar cartão" abre a `card_form` da parte A e volta com a lista atualizada; o ícone de
lixeira pede confirmação ("Remover o cartão •••• 4242?") e chama a rota nova
`DELETE /me/cards/{id}`. Sem cartões: estado vazio com "Adicionar cartão". O texto da prévia 04
fica no rodapé: "Até 5 cartões. No pagamento, o CVV é pedido de novo a cada compra." Contrato
**1.5.0** (fatia 011-B).

## Technical Context (011-B)

- Dependências: nenhuma. Storage: `saved_cards` (007) sem mudança; remover é `DELETE` de verdade
  (o pedido guarda os 4 últimos dígitos dele, então pedidos antigos não mudam).
- Testing: regras da [fatia 1.5.0](contracts/cards-1.5.0.md) no simulador e no servidor;
  ViewModel da `my_cards` (lista, vazio, remover com confirmação, falha ao remover mantém o cartão).

## Constitution Check (011-B)

| Princípio | Situação |
|---|---|
| I–IV | OK. Cena `my_cards`; DS ganha `SavedCardTile` (mini cartão + lixeira) fiel à prévia 04. |
| V–VI | OK. Lista e remoção pelo servidor; `DELETE /me/cards/{id}` entra no 1.5.0 antes do código. |
| VIII | OK. Portão de acesso: só cartões do dono do token (outro dono → `404 card_not_found`, sem revelar que existe). Nenhum texto novo. |
| README | Mudança a refletir: "Meus cartões" no perfil e a rota nova. |

## Project Structure (011-B)

```text
packages/api_contract/openapi.yaml      # DELETE /me/cards/{id}, 404 card_not_found
server/lib/src/payments/card_routes.dart
packages/core/…/mock_cart.dart, repositories.dart (CardRepository.remove)
packages/design_system/…/saved_card_tile/
lib/scenes/my_cards/
```

## A confirmar com o dono (011-B)

- Nenhum item aberto.
