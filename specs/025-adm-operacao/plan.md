# Implementation Plan: Painel de ADM — Operação (cardápio, promoções e cupons, taxas, revisões) — onda 7

**Branch**: `dev` (diretório `specs/025-adm-operacao`) | **Date**: 2026-12-03 | **Spec**: [spec.md](spec.md)

**Escopo**: segunda spec da onda 7, sobre a base da [024](../024-adm-base/plan.md) (portão de ADM,
auditoria, senha a cada ação sensível). Contrato **1.6.0**, fatia da 025.

## Summary

Quatro áreas no menu do Painel de ADM, cada uma uma cena de cinco papéis:

1. **Cardápio** (`admin_menu_items`, `admin_product_form`, `admin_extras`, `admin_categories`):
   criar, editar, marcar indisponível e **arquivar** (produto vendido nunca é excluído). Custo por
   tamanho e por adicional; aviso "Este tamanho dá prejuízo." quando o custo passa do preço. Foto
   pela mesma validação da foto de perfil (tipo real pelos bytes, 5 MB).
2. **Promoções e cupons** (`admin_promotions`, `admin_coupons`, `admin_coupon_form`):
   compatibilidade por **tipo, tamanho e produto**, combinadas por "e"; cupom já usado trava
   desconto e compatibilidade; o cupom mostra usos e desconto total.
3. **Taxas** (`admin_fees`): entrega **pela distância** (base até 3 km, valor por km e teto —
   decisão do dono, 2026-12-03) e cancelamento depois do preparo (0–50%). Pede a senha **a cada**
   salvamento (`X-Admin-Password`, 024). Mostra quem mudou por último (auditoria).
4. **Revisões** (`admin_reviews`, `admin_review_detail`): a fila `delivery_reviews` da 016 na
   ordem de prioridade; decisões da US4 com nota (até 250); a primeira decisão vale (`UPDATE …
   WHERE decided_at IS NULL`); estornos pelo fluxo idempotente da 007; notificação da 020.

Os valores das taxas já moram em `settings` (008 e 017); o pedido já guarda o percentual de
cancelamento. Esta spec acrescenta o **custo do momento da compra** em `order_items` (para o lucro
da 027) e a situação do produto.

## Technical Context

**Storage**: migração `020_admin_operation.sql` ([data-model.md](data-model.md)).
**Testing**: bateria "adm operação 1.6.0" ([contrato](contracts/adm-operation-1.6.0.md)) no
servidor e no simulador; ViewModels das cenas; textos maliciosos e acesso negado (onda 7).
**Dependências novas**: nenhuma (foto pelo `image_picker` já liberado).

## Constitution Check

| Princípio | Situação |
|---|---|
| I–II | OK. Cenas de ADM com cinco papéis. |
| III–IV | OK. Componentes novos no DS: `AdminProductTile`, `PriceCostRow` (preço, custo, aviso de prejuízo), `ReviewQueueTile`, `CompatibilityPicker`; resto dos existentes. |
| V–VI | OK. Fatia 025 do 1.6.0 antes do código; tudo vem do servidor. |
| VII | OK. Estornos pelo banco simulado da 007, já documentado. |
| VIII | OK. Portão de ADM da 024 em toda rota; senha a cada mudança de taxa; portão de texto abaixo. |
| IX–X | OK. Interfaces e fakes; nada novo de dependência. |
| README | Telas do ADM, taxa pela distância configurável, rotas novas. |

### Portão de segurança de texto (FR-011)

| Campo | Servidor | Exibição |
|---|---|---|
| Nome do produto (1–60), subtítulo (≤ 80), descrição (≤ 600) | regras de texto da 005 (sem controle, NFC, sem só espaços) | `Text`; no PDF e XML da 018, codificado |
| Categoria (1–30), adicional (1–40) | idem | idem |
| Título (≤ 60) e regra (≤ 200) da promoção | idem | idem |
| Código do cupom | `CouponCode.normalize` da 022 (A–Z0–9, 4–20) | idem |
| Nota da revisão (1–250) | idem | `Text` só no ADM |
| Foto | bytes JPG/PNG, 5 MB, nome ignorado | `Image` |
| Valores | centavos inteiros ≥ 0, faixas da spec | — |

Casos maliciosos (009): `<script>` e `' OR '1'='1` no nome do produto (aparece no catálogo, no
pedido e na nota fiscal), 10 000 caracteres na descrição, código de cupom com acento, arquivo `.exe`
renomeado para `.png`.

## Project Structure

```text
packages/api_contract/openapi.yaml                    # fatia 025
server/migrations/020_admin_operation.sql
server/lib/src/admin/menu_admin_routes.dart           # produtos, tamanhos, categorias, adicionais, foto
server/lib/src/admin/coupon_admin_routes.dart         # promoções e cupons, compatibilidade
server/lib/src/admin/fee_admin_routes.dart            # taxas (senha a cada ação)
server/lib/src/admin/review_admin_routes.dart         # fila e decisões
server/lib/src/coupons/coupon_service.dart            # compatibilidade por tipo, tamanho e produto
server/lib/src/orders/…                                # custo do momento da compra
packages/core/lib/src/api/mock_admin_operation.dart
lib/scenes/admin_menu_items/, admin_product_form/, admin_extras/, admin_categories/,
          admin_promotions/, admin_coupons/, admin_coupon_form/, admin_fees/,
          admin_reviews/, admin_review_detail/
```

## Notas cruzadas (regra 3)

- **(029) "Ver chat do pedido"** no detalhe da revisão: entra com a 029 (mesma onda, depois).
- **(028) cliente ausente** com "Aguardar nova tentativa": entra com a 028; antes dela, a fila só
  tem os motivos da 016.
- **(027) lucro**: o custo do momento da compra nasce aqui; o dashboard é da 027.

## Decidido com o dono (2026-12-03)

- Taxa de entrega **pela distância**, com os 3 valores configuráveis (base, por km, teto).
- Senha **a cada** mudança de taxa.

## A confirmar com o dono (025)

- Nenhum item aberto.
