# Implementation Plan: Carrinho Lateral, Carrinho Completo e Pagamento Simulado (onda 4)

**Branch**: `dev` (diretório `specs/007-carrinho-pagamento`) | **Date**: 2026-12-03 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/007-carrinho-pagamento/spec.md`

**Escopo**: primeira spec da **onda 4** (007 → 015 → 023 → 011-A → 022-A). Estende a cena `order`
da onda 1 e o catálogo da onda 3. Fica com o carrinho no servidor, o painel lateral, a tela
completa, as formas de pagamento, o banco simulado com estorno e a tela de resultado. Notas
cruzadas (research R1): cupom → 022-A e personalização → 023 (mesma onda); endereço obrigatório
(014) entra aqui; aviso de cancelamento (017) e "Acompanhar pedido" → detalhamento (016) ficam
para a onda 5; cadastro de cartão → 011-A.

**Parada obrigatória**: depois de `/speckit-tasks` e `/speckit-analyze` da onda, pedir aprovação
antes de qualquer `/speckit-implement`.

## Summary

O carrinho passa a ser **guardado no servidor, por conta** (decisão D-A do dono), e o `CartStore`
do app vira o espelho da última resposta. Um **painel lateral** (prévia 04, grupo 2) abre pelo
ícone de sacola no topo das telas de compra (Home inclusa), com quantidades, subtotal e "Ver
carrinho completo"; a aba Sacola continua abrindo o carrinho completo (D-C do dono). A tela completa do pedido ganha a **escolha da forma** (Pix, crédito, débito; sem
dinheiro), o **cartão salvo** com o código de segurança da compra (D-B) e a **exigência de
endereço**. "Fazer pedido" cria o pedido `awaiting_payment`, espera o **banco simulado** (1–3 s,
limite de 15 s) e mostra a **tela de resultado** da 003 (aprovado, recusado ou estornado). Os
produtos de demonstração "sempre aprova", "sempre recusa" e "sempre estorna" tornam cada resultado
reproduzível. Contrato **1.3.0** (MINOR), primeira fatia da onda.

## Technical Context

**Language/Version**: Dart ≥ 3.6 / Flutter ≥ 3.27 (máquina atual: Flutter 3.50.1, Dart 3.14.0).

**Primary Dependencies**: as das ondas 1 a 3. **Nenhuma nova** na 007.

**Storage**: Postgres local; migração `007_cart_payment.sql` ([data-model.md](data-model.md)). No
app, o `CartStore` só em memória, sempre relido do servidor.

**Testing** (regra do dono para as ondas 3–6: só o que mostra que nada quebrou): bateria "carrinho
1.3.0" ([contrato](contracts/cart-payment-1.3.0.md), regras 1–12) contra o simulador e o servidor,
com `PAYMENT_DELAY_MS=0`; `PaymentScenario.decide` com testes de unidade (função pura, `Random`
injetado; inclui as 100 tentativas do SC-004); testes das ViewModels (`order`, `cart_panel`,
`payment_result`, Home/Catálogo/Detalhes/Busca adicionando pelo servidor). Integração com Postgres,
textos maliciosos e acesso negado ficam para a onda 7.

**Target Platform**: web (Chrome e celular pelo link) e Android/iOS.

**Project Type**: app móvel/web Flutter + servidor de demonstração (Mobile + API).

**Performance Goals**: SC-001 (carrinho à confirmação em menos de 1 minuto); mudanças de
quantidade recalculadas pelo servidor em < 300 ms local; resposta do banco simulado em 1–3 s.

**Constraints**: preços, totais e resultado do pagamento só do servidor (princípio V); 0 cobranças
duplicadas (SC-002); a transação do banco nunca fica aberta durante a espera do pagamento
(research R2); CVV nunca gravado nem registrado.

**Scale/Scope**: 2 cenas novas (`cart_panel`, `payment_result`) e 6 alteradas (`order`, `home`,
`catalog`, `favorites`, `search`, `product_detail`); 5 rotas novas e 2 alteradas; 5 tabelas novas
e 2 alteradas; 2 componentes novos no DS (`CartPanel`, `PaymentMethodTile`) e o `PaymentResult`
existente ligado a uma cena.

## Constitution Check

*GATE: checado antes da pesquisa e de novo depois do desenho.* Constitution **2.2.0**.

| Princípio | Situação |
|---|---|
| I. Camadas | OK. Carrinho, preços, cenários e estorno no servidor; `core` com `Cart`, `CartRepository`, `CardRepository`, `PaymentInfo`; o DS recebe textos prontos ("Visa •••• 4242", "R$ 29,80"). |
| II. Cenas MVVM | OK. `cart_panel` e `payment_result` novas com os cinco papéis; a `order` continua com eles; o painel é aberto pelos coordinators via `AppNavigator.showCartPanel`. |
| III. DS fiel à prévia 04 | OK. Grupo 2 (painel lateral sobre véu, aberto pela sacola) e grupo 3 (pedido completo, resultado em tela inteira). Onde a prévia diverge, vale a spec: **sem "Dinheiro"** (FR-003) e sem os botões "Aprova/Recusa/Estorno" na tela (os cenários vêm dos produtos de demonstração). |
| IV. Componentes = VM + Factory + Component | OK. `CartPanel` e `PaymentMethodTile` com os três arquivos, exportados e no Sample App. |
| V. Servidor como única fonte | OK. Carrinho por conta no servidor (D-A); o `MockApiClient` espelha só para os testes. |
| VI. Contrato primeiro | OK. 1.3.0 ([contracts/cart-payment-1.3.0.md](contracts/cart-payment-1.3.0.md)) e bateria antes do simulador, do servidor e do app. `GET` sem efeito; `DELETE` idempotente; `items` antigo continua aceito (R8). |
| VII. Simulações documentadas | OK. `PaymentGateway` + `SimulatedPaymentGateway` (R5); cenários, chance, tempo, limite e **como remover** (`PAYMENT_SIMULATION=random`, trocar o gateway) em `docs/SIMULACOES.md`. Estados `pending → approved | declined`, `approved → refunded`, com idempotência. |
| VIII. Segurança de mercado | OK. Portão de texto: research R9 (cada campo, consultas parametrizadas, CVV descartado, testes maliciosos listados para a onda 7). Portão de acesso: research R10 (só dados do próprio token, sem id de usuário no caminho, sem rota de ADM). |
| IX. Testabilidade | OK. `PaymentScenario.decide` puro; gateway, `Random`, relógio e espera injetados; fakes dos `*Server` novos. |
| X. Dependências mínimas | OK. Nenhuma dependência nova. |
| Moeda, Palmas, dados de demonstração | OK. Valores em R$; cartão, cenários e produtos listados no README e em `docs/SIMULACOES.md`. |
| README prevalece | **Mudanças a refletir no README** na entrega: ícone de sacola no topo abre o painel lateral (a aba Sacola segue no pedido, D-C); carrinho guardado na conta; formas de pagamento; tabela do contrato 1.3.0; variáveis novas do `.env`. Nenhuma divergência com o que o README já decide. |

**Resultado**: aprovado, sem exceções.

## Project Structure

### Documentation (this feature)

```text
specs/007-carrinho-pagamento/
├── spec.md
├── plan.md              # este arquivo
├── research.md          # D-A, D-B, R1–R11
├── data-model.md        # migração 007_cart_payment, seed, configuração, modelos do app
├── quickstart.md        # cenários na tela + comandos de teste
├── contracts/
│   └── cart-payment-1.3.0.md
└── tasks.md             # /speckit-tasks
```

### Source Code (repository root)

```text
packages/api_contract/
├── openapi.yaml                          # 1.3.0: Cart, CartLine, SavedCard, PaymentInfo, rotas /me/cart e /me/cards
└── lib/src/contract_suite.dart           # grupo "carrinho 1.3.0" (regras 1–12)

packages/core/lib/src/
├── models/models.dart                    # Cart, CartLine, CartNotice, SavedCard, PaymentInfo; Order.payment
├── api/mock_api_client.dart (+ mock_*)   # simulador 1.3.0 (mesmo seed e cenários)
├── repositories/repositories.dart        # CartRepository, CardRepository; OrderRepository.place 1.3.0
└── cart/cart_store.dart                  # espelho do Cart do servidor (replace, clear)

packages/design_system/lib/src/components/
├── cart_panel/                           # painel lateral (itens, stepper, subtotal, vazio, aviso de endereço)
└── payment_method_tile/                  # Pix / crédito / débito, com o cartão escolhido

server/
├── migrations/007_cart_payment.sql
├── lib/src/cart/cart_routes.dart         # /me/cart, /me/cart/items
├── lib/src/cart/cart_service.dart        # leitura, soma de linhas, preço, avisos
├── lib/src/payments/payment_gateway.dart # interface + SimulatedPaymentGateway
├── lib/src/payments/payment_scenario.dart# PaymentScenario.decide (pura)
├── lib/src/payments/card_routes.dart     # GET /me/cards
├── lib/src/orders/order_routes.dart      # POST /orders 1.3.0 (checkout em 3 passos, R2)
├── lib/src/config.dart                   # PAYMENT_*
└── lib/src/seed/seed_base.dart           # cenários, cartão da Ana, upgrade

lib/
├── app/app_navigator.dart                # showCartPanel
├── app/app_dependencies.dart             # CartRepository, CardRepository
└── scenes/
    ├── cart_panel/      # nova: painel lateral
    ├── order/           # forma de pagamento, cartão + CVV, endereço obrigatório, Fazer pedido
    ├── payment_result/  # nova: resultado em tela inteira (003) com os botões da 007
    └── home/ catalog/ favorites/ search/ product_detail/   # "+" pelo servidor; ícone da sacola

docs/  API.md, API_CHANGELOG.md (1.3.0), SIMULACOES.md (pagamento), DESIGN_SYSTEM.md,
       ARQUITETURA.md (cenas novas, checkout em 3 passos), INTER_TELAS.md
README.md  Sacola → painel, carrinho na conta, formas de pagamento, contrato 1.3.0, .env
```

**Structure Decision**: a mesma das ondas anteriores (app + `packages/*` + `server/`), sem pacote
novo.

## Ordem de implementação (para o `/speckit-tasks`)

1. Contrato 1.3.0 (fatia 007) + `docs/API.md` + `API_CHANGELOG.md` + bateria (falhando).
2. Simulador (`MockApiClient`) passando a bateria.
3. Servidor: migração, seed e upgrade, carrinho, cartões (leitura), gateway simulado + cenários,
   checkout de `POST /orders`; bateria verde contra o servidor.
4. `core`: modelos, repositórios, `CartStore` espelho.
5. DS: `CartPanel`, `PaymentMethodTile`, Sample App.
6. App: "+" pelo servidor em todas as cenas, painel lateral, tela completa, resultado; testes das
   ViewModels.
7. Docs, README e linha do tempo.

## Complexity Tracking

Sem violações da constitution.
