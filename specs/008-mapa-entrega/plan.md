# Implementation Plan: Mapa de Entrega com Trajetos Reais em Palmas-TO (onda 5)

**Branch**: `dev` (diretório `specs/008-mapa-entrega`) | **Date**: 2026-12-03 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/008-mapa-entrega/spec.md`

**Escopo**: primeira spec da **onda 5** (008 → 014-B → 016 → 017 → 018 → 019 → 020). Troca o
placeholder da cena `order_tracking` pelo mapa real, com trajeto, distância, tempo e entregador
simulado sobre o trajeto. A confirmação do pino no endereço (US2) é a **014-B**, logo depois, sobre
o mesmo `MapProvider`. A posição real por GPS (028) fica para a onda 7 (research R1).

**Parada obrigatória**: depois de `/speckit-tasks` e `/speckit-analyze` da onda, pedir aprovação
antes de qualquer `/speckit-implement`.

## Summary

O **servidor** passa a consultar um serviço de mapa gratuito (OpenStreetMap: OSRM para o trajeto,
Nominatim para endereço → ponto; **a confirmar**, A-2) por trás da interface `MapProvider`, com o
plano B `SimulatedMapProvider` (FR-005). Guarda trajetos e pontos por 30 dias (FR-008) e entrega
ao app, pela rota nova `GET /orders/{id}/map`, a geometria, a distância, o tempo, a etapa e a
posição do entregador calculada sobre o trajeto (R5). O app mostra as ruas com o pacote
`flutter_map` (**a confirmar**, A-1), com a atribuição sempre visível; quando o servidor devolve
`source: fallback` ou as imagens não carregam em 5 s, desenha o **mapa simplificado** (`SimpleMap`
do DS) com o aviso, sem nunca acionar a tela de fora do ar. Contrato **1.4.0** (MINOR), primeira
fatia da onda.

## Technical Context

**Language/Version**: Dart ≥ 3.6 / Flutter ≥ 3.27 (máquina atual: Flutter 3.50.1, Dart 3.14.0).

**Primary Dependencies**: as das ondas 1 a 4. **Novas (a confirmar, A-1)**: `flutter_map` e
`latlong2` no app (exceção da emenda 1.2.0). Servidor: nenhuma nova (`http` já existe).

**Storage**: Postgres; migração `011_map.sql` ([data-model.md](data-model.md)).

**Testing** (regra das ondas 3–6): bateria "mapa 1.4.0" ([contrato](contracts/map-1.4.0.md),
regras 1–7) contra o simulador e o servidor com `MAP_PROVIDER=simulated`; unidade no servidor para
`PalmasArea` (dentro/fora), posição sobre o trajeto e taxa pela distância; ViewModel do mapa com
fake. Nenhum teste chama o serviço real. Integração real, maliciosos e acesso negado: onda 7.

**Target Platform**: web (Chrome e celular pelo link) e Android/iOS.

**Project Type**: app Flutter + servidor de demonstração.

**Performance Goals**: mapa com trajeto em < 2 s com cache; plano B em até 6 s com o serviço
bloqueado (SC-006); atualização da posição a cada 5 s.

**Constraints**: o app nunca chama o serviço de trajeto nem de endereço (FR-003); custo zero
(SC-004); 1 pedido/s no Nominatim; atribuição visível (SC-007); sem painel lateral no mapa (FR-014).

**Scale/Scope**: 1 cena reescrita (`order_tracking` → mapa), 1 rota nova, 2 tabelas novas e
`orders` alterada, 2 componentes novos no DS (`SimpleMap`, `MapSummary`).

## Constitution Check

*GATE: checado antes da pesquisa e de novo depois do desenho.* Constitution **2.2.0**.

| Princípio | Situação |
|---|---|
| I. Camadas | OK. Trajeto, ponto, posição e taxa no servidor; `core` com `DeliveryMap`/`MapRepository`; o DS recebe textos prontos ("3,2 km · 12 min"). |
| II. Cenas MVVM | OK. `order_tracking` reescrita com os cinco papéis; o pacote de mapa fica só na View da cena. |
| III. DS fiel à prévia 04 | OK. Grupo 4 (entrega): cartão de resumo, marcadores e cores da prévia; o mapa esquemático da prévia vira o plano B. |
| IV. Componentes | OK. `SimpleMap` e `MapSummary` com VM + Factory + Component, no Sample App. |
| V. Servidor como única fonte | OK. O app só carrega as imagens do mapa; tudo o mais vem de `GET /orders/{id}/map`. |
| VI. Contrato primeiro | OK. Fatia 1.4.0 ([contracts/map-1.4.0.md](contracts/map-1.4.0.md)) e bateria antes do simulador, servidor e app. |
| VII. Simulações documentadas | OK. `MapProvider` real/simulado trocável por `MAP_PROVIDER`; serviço, atribuição, limites, plano B e como trocar em `docs/SIMULACOES.md` (FR-015). |
| VIII. Segurança | OK. Portão de texto: research R8 (sem texto novo do cliente; parâmetros codificados; resposta do serviço validada como dado não confiável). Portão de acesso: só o dono vê o mapa do pedido. |
| IX. Testabilidade | OK. `MapProvider`, relógio e HTTP injetados; posição sobre o trajeto é função pura. |
| X. Dependências mínimas | **Exceção prevista (emenda 1.2.0)**: `flutter_map` + `latlong2`, gratuitos e de licença livre (BSD-3/Apache-2.0), justificados em research A-1. Instalação **a confirmar com o dono**. |
| Moeda, Palmas | OK. Loja na Praça dos Girassóis; pontos do seed reais em Palmas; taxa em R$. |
| README prevalece | **Mudanças a refletir no README**: mapa real com OpenStreetMap e plano B, variáveis `MAP_*`, taxa pela distância (A-3). Nenhuma divergência com o que o README já decide. |

**Resultado**: aprovado, com a exceção prevista no princípio X a confirmar.

## Project Structure

### Documentation (this feature)

```text
specs/008-mapa-entrega/
├── spec.md
├── plan.md              # este arquivo
├── research.md          # R1–R8, A-1 a A-3
├── data-model.md        # migração 011_map, configuração, modelos
├── quickstart.md
├── contracts/
│   └── map-1.4.0.md
└── tasks.md             # /speckit-tasks
```

### Source Code (repository root)

```text
packages/api_contract/  openapi.yaml (MapPoint, MapRoute, DeliveryMap, GET /orders/{id}/map), contract_suite.dart
packages/core/lib/src/  models (MapPoint, DeliveryMap), repositories (MapRepository), api/mock_map.dart
packages/design_system/lib/src/components/  simple_map/, map_summary/
server/
├── migrations/011_map.sql
├── lib/src/map/map_provider.dart          # interface + SimulatedMapProvider
├── lib/src/map/osm_map_provider.dart      # OSRM + Nominatim, 5 s, 1 pedido/s
├── lib/src/map/palmas_area.dart           # polígono do município
├── lib/src/map/route_math.dart            # posição sobre o trajeto, distância (puras)
├── lib/src/map/map_routes.dart            # GET /orders/{id}/map
├── lib/src/orders/pricing.dart            # taxa pela distância (A-3)
└── lib/src/seed/seed_base.dart            # coordenadas reais dos endereços
lib/scenes/order_tracking/                  # mapa real + plano B, resumo, sem painel lateral
docs/  API.md, API_CHANGELOG.md, SIMULACOES.md (mapa), DESIGN_SYSTEM.md, ARQUITETURA.md, CREDITOS (atribuição)
README.md
```

**Structure Decision**: a mesma das ondas anteriores; o código do mapa no servidor em `src/map/`.

## Ordem de implementação (para o `/speckit-tasks`)

1. Contrato 1.4.0 (fatia 008) + `docs/API.md` + `API_CHANGELOG.md` + bateria (falhando).
2. Simulador passando a bateria.
3. Servidor: migração, `route_math`/`PalmasArea` com testes, `MapProvider` (simulado e OSM),
   rota, seed com coordenadas, taxa pela distância (se A-3 aprovada); bateria verde.
4. `core`: modelos e repositório.
5. DS: `SimpleMap`, `MapSummary`, Sample App.
6. App: dependências (se A-1 aprovada), cena do mapa, troca para o plano B, testes da ViewModel.
7. Docs, README e linha do tempo.

## A confirmar com o dono — RESPONDIDO em 2026-12-03

Todos os itens abaixo foram aprovados pelo dono como propostos (ver linha do tempo, ponto 68).

- **A-1**: instalar `flutter_map` + `latlong2` no app.
- **A-2**: usar os servidores públicos do OpenStreetMap (tiles), OSRM (trajeto) e Nominatim
  (endereço → ponto), chamados pelo servidor (os tiles, pelo app).
- **A-3**: taxa de entrega pela distância: R$ 5,00 até 3 km, + R$ 1,00/km, máximo R$ 15,00.

## Complexity Tracking

| Violação | Por que é necessária | Alternativa mais simples recusada porque |
|---|---|---|
| Pacote de mapa no app (princípio X) | Exceção já aprovada na emenda 1.2.0 (mapa real, FR-001) | Desenhar as ruas no app não mostra ruas reais (é o plano B) |
