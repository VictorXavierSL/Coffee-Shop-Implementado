# Implementation Plan: Promoções e Cupons de Desconto — parte A (onda 4)

**Branch**: `dev` (diretório `specs/022-promocoes-cupons`) | **Date**: 2026-12-03 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/022-promocoes-cupons/spec.md`

**Escopo**: **022-A**, quinta e última spec da **onda 4**, depois da 007 (carrinho no servidor,
`total_changed`), da 015 (aprovação do Pix) e da 023 (preço com extras). Cobre a tela de Promoções,
o cupom no pedido e o cupom de boas-vindas. Fica para depois (research R1): "Meus cupons" no perfil
→ 022-B (onda 6, estende este plano); código no detalhamento, comprovante, NFC-e e cancelamento →
onda 5; ADM → onda 7.

**Parada obrigatória**: depois de `/speckit-tasks` e `/speckit-analyze` da onda, pedir aprovação.

## Summary

O banner da Home abre a tela **Promoções** (cena nova), com a promoção do banner em destaque,
"Salvar cupom" e "Ver cafés" (cena nova com os participantes). Toda promoção é um **cupom**. Na
tela do pedido, "Adicionar cupom" aceita um código digitado ou um dos cupons disponíveis da conta
(lista simples, research R2); o **servidor** valida, calcula o desconto só sobre os produtos
participantes (nunca sobre a taxa, total mínimo de R$ 1,00), revalida a cada mudança do carrinho e
na hora de pagar, **reserva** o cupom na criação do pedido e o consome só na aprovação. Conta nova
ganha `BEMVINDO10`. Dez códigos inválidos em 1 h bloqueiam os digitados por 15 min. Contrato
continua na **1.3.0** (quinta fatia).

## Technical Context

**Language/Version**: Dart ≥ 3.6 / Flutter ≥ 3.27.

**Primary Dependencies**: nenhuma nova.

**Storage**: Postgres; migração `010_coupons.sql` ([data-model.md](data-model.md)).

**Testing**: bateria "cupons 1.3.0" (regras 1–12 do [contrato](contracts/coupons-1.3.0.md));
unidade de `CouponPricing.apply` (percentual, fixo, participantes, piso de R$ 1,00, arredondamento)
e da normalização do código; ViewModels de `promotions` (destaque, salvar, vazio),
`promotion_products` e do pedido (aplicar, remover, trocar com confirmação, aviso de cupom
removido, `total_changed`, bloqueio).

**Target Platform**: web e Android/iOS.

**Project Type**: app Flutter + servidor de demonstração.

**Performance Goals**: SC-002 (3 toques do pedido ao cupom aplicado pela lista); SC-005 (banner →
cafés em 2 toques).

**Constraints**: SC-001 (desconto igual do carrinho ao pedido pago, ao centavo); SC-003 (nunca
sobre a taxa, nunca total < R$ 1,00, nunca dois cupons); SC-004 (limite por conta mesmo com
pedidos simultâneos: reserva com trava, research R7).

**Scale/Scope**: 2 cenas novas (`promotions`, `promotion_products`), 2 alteradas (`home`: banner
abre Promoções e some sem promoção; `order`: "Adicionar cupom"); 5 rotas novas e 2 alteradas;
4 tabelas novas e 3 alteradas; 2 componentes novos no DS (`PromotionCard`, `CouponSheet`).

## Constitution Check

*GATE: checado antes da pesquisa e de novo depois do desenho.* Constitution **2.2.0**.

| Princípio | Situação |
|---|---|
| I. Camadas | OK. Validação, desconto, reserva e consumo no servidor; o DS recebe "Desconto (CAFE10) − R$ 3,00" pronto. |
| II. Cenas MVVM | OK. `promotions` e `promotion_products` com os cinco papéis; o banner abre Promoções pelo `HomeCoordinator`. |
| III. DS fiel à prévia 04 | OK. A prévia mostra só o banner "Leve 2, pague 1" e a linha de desconto do pedido; as telas novas usam tokens e componentes do DS (regra 8). |
| IV. Componentes | OK. `PromotionCard` e `CouponSheet` com os três arquivos, exportados e no Sample App. |
| V. Servidor como única fonte | OK. Promoções, cupons, regras e valores do servidor; seed com um cupom por caso (FR-013). |
| VI. Contrato primeiro | OK. Fatia [coupons-1.3.0](contracts/coupons-1.3.0.md) e bateria antes do código; `PUT`/`DELETE` idempotentes. |
| VII. Simulações | Sem integração externa; descontos simulados para estudo (documentado no README). |
| VIII. Segurança | OK. Portão de texto: research R10 (código normalizado, busca exata parametrizada, sem curingas, limite de tentativas). Portão de acesso: research R11 (carteira e carrinho só do próprio token; cupom de outra conta = não encontrado). |
| IX. Testabilidade | OK. `CouponPricing` e normalização puros; relógio injetado (validade, bloqueio). |
| X. Dependências mínimas | OK. |
| Moeda | OK. Descontos em R$. |
| README prevalece | Refletir no README: banner abre Promoções, cupons de demonstração (tabela da FR-013), boas-vindas. Sem divergência. |

**Resultado**: aprovado, sem exceções.

## Project Structure

### Documentation (this feature)

```text
specs/022-promocoes-cupons/
├── spec.md
├── plan.md              # parte A (onda 4); a 022-B estende na onda 6
├── research.md          # R1–R11
├── data-model.md        # migração 010_coupons, seed
├── quickstart.md
├── contracts/
│   └── coupons-1.3.0.md
└── tasks.md
```

### Source Code (repository root)

```text
packages/api_contract/   openapi.yaml (AppliedCoupon, AccountCoupon, Promotion 1.3.0, rotas); bateria "cupons 1.3.0"
packages/core/lib/src/   models; CouponRepository, PromotionRepository; simulador
packages/design_system/lib/src/components/
├── promotion_card/                       # imagem, título, regra, validade, cupom, Salvar/Salvo, Ver cafés
└── coupon_sheet/                         # campo do código + "Seus cupons" com "Usar"

server/
├── migrations/010_coupons.sql
├── lib/src/coupons/coupon_pricing.dart   # puro
├── lib/src/coupons/coupon_service.dart   # validar, reservar, consumir, liberar, tentativas
├── lib/src/coupons/coupon_routes.dart    # /me/coupons, /me/cart/coupon
├── lib/src/coupons/coupon_issuer.dart    # BEMVINDO10 na criação da conta
├── lib/src/catalog/promotion_routes.dart # /promotions 1.3.0, /promotions/{id}/products
├── lib/src/auth/*                        # chama CouponIssuer.welcome na criação da conta
├── lib/src/orders/order_routes.dart      # reserva na criação; consumo/liberação no resultado
├── lib/src/payments/pix_settler.dart     # consumo/liberação no Pix
└── lib/src/seed/seed_base.dart           # cupons, promoções, carteiras

lib/scenes/
├── promotions/          # nova
├── promotion_products/  # nova
├── home/                # banner → Promoções; sem promoção, sem banner
└── order/               # "Adicionar cupom" (CouponSheet), linha do desconto, avisos

docs/  API.md, API_CHANGELOG.md, INTER_TELAS.md (recusas de cupom, bloqueio), DESIGN_SYSTEM.md, ARQUITETURA.md
README.md  cupons de demonstração, Promoções
```

**Structure Decision**: a mesma das ondas anteriores.

## Ordem de implementação (para o `/speckit-tasks`)

1. Fatia 1.3.0 dos cupons + docs + bateria (falhando).
2. Simulador.
3. Servidor: migração, seed, `CouponPricing`, serviço, rotas, boas-vindas, reserva e consumo;
   bateria verde.
4. `core`: modelos e repositórios.
5. DS: `PromotionCard`, `CouponSheet` + Sample App.
6. App: Promoções, cafés da promoção, banner, "Adicionar cupom"; testes das ViewModels.
7. Docs, README, linha do tempo e fechamento da onda.

## Complexity Tracking

Sem violações da constitution.

---

# Parte B — "Meus cupons" no perfil (022-B, onda 6)

**Date**: 2026-12-03 | Estende a parte A acima; a entrada é o atalho do perfil da **010**.

## Summary (022-B)

Nova cena `my_coupons` com duas seções: **Disponíveis** (vencem antes primeiro, etiqueta "Vence
hoje" quando faltam menos de 24 h) e **Usados e expirados** (últimos 90 dias). Cada cupom mostra
código, regra e validade. "Usar" aplica o cupom no carrinho (`PUT /me/cart/coupon`, parte A) e
abre o pedido (007); se o carrinho não cumprir a regra ou estiver vazio, mostra o motivo que o
servidor devolveu. O `GET /me/coupons` ganha, sem quebrar a parte A, o campo `history` e o
indicador `expiresToday` (calculado no servidor, princípio V). Contrato **1.5.0** (fatia 022-B).

## Technical Context (022-B)

- Dependências e storage: nenhum (`account_coupons` já tem `status`, `used_at`, `expires_at`).
- Testing: regras da [fatia 1.5.0](contracts/coupons-1.5.0.md); ViewModel da `my_coupons`
  (seções, "Vence hoje", "Usar" com sucesso e com motivo).

## Constitution Check (022-B)

| Princípio | Situação |
|---|---|
| I–IV | OK. Cena `my_coupons`; DS ganha o `CouponTile` (código, regra, validade, etiqueta "Vence hoje", "Usar"), no estilo do cupom da `coupon_sheet` da parte A. |
| V–VI | OK. Situação e "vence hoje" vêm do servidor; campos novos no 1.5.0 antes do código. |
| VIII | OK. Só cupons do dono; nenhum texto novo digitado. |
| README | Mudança a refletir: "Meus cupons" no perfil. |

## A confirmar com o dono (022-B)

- Nenhum item aberto.
