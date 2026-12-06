# Tasks: Mapa de Entrega com Trajetos Reais (008, onda 5)

**Input**: [plan.md](plan.md), [spec.md](spec.md), [research.md](research.md),
[data-model.md](data-model.md), [contracts/map-1.4.0.md](contracts/map-1.4.0.md),
[quickstart.md](quickstart.md)

**Tests**: só os que mostram que nada quebrou (decisão do dono, 2026-12-03). Integração com o
serviço real, textos maliciosos, acesso negado e ponta a ponta: onda 7 (adiados).

**Pré-requisito**: onda 4 concluída (contrato 1.3.0). Primeira spec da onda 5: abre o contrato
**1.4.0**. **Antes do implement**: respostas do dono para A-1, A-2 e A-3 do plano.

**Parada obrigatória**: só depois do `/speckit-analyze` da onda e da aprovação do dono.

## Format: `[ID] [P?] [Story] Description`

---

## Phase 1: Setup

- [X] T001 Fatia da 008 em `packages/api_contract/openapi.yaml` ([contrato](contracts/map-1.4.0.md)): `MapPoint`, `MapRoute`, `MapSource`, `DeliveryMap`, rota `GET /orders/{id}/map`; versão `1.4.0`; `docs/API.md` e `docs/API_CHANGELOG.md` (abre a seção 1.4.0)
- [X] T002 [P] Variáveis `MAP_PROVIDER`, `MAP_ROUTE_URL`, `MAP_GEOCODE_URL`, `MAP_TILE_URL`, `MAP_CONTACT`, `MAP_TIMEOUT_MS`, `MAP_CACHE_DAYS` em `server/.env.example` e `server/lib/src/config.dart`, com caso em `server/test/unit/config_test.dart`
- [X] T003 [P] (só com A-1 aprovada) `flutter_map` e `latlong2` no `pubspec.yaml` do app, com o comentário da exceção (emenda 1.2.0)

## Phase 2: Foundational

- [X] T004 Regras 1–7 no grupo "mapa 1.4.0" de `packages/api_contract/lib/src/contract_suite.dart` (falhando)
- [X] T005 `server/migrations/011_map.sql` (data-model: `map_routes`, `map_geocodes`, colunas novas de `orders`; `settings` da taxa se A-3 aprovada)
- [X] T006 [P] `server/lib/src/map/route_math.dart` (puras: distância entre pontos, ponto a uma fração do trajeto, distância de ponto à linha) e `palmas_area.dart` (polígono do município, `contains`), com `server/test/unit/route_math_test.dart` e `palmas_area_test.dart` (Taquaralto dentro; Paraíso e o meio do lago fora)
- [X] T007 `MapProvider` + `SimulatedMapProvider` em `server/lib/src/map/map_provider.dart` (trajeto aproximado em "L", distância × 1,3, ponto pelo centro do setor ou pela loja; research R2)
- [X] T008 Conferir as coordenadas da loja (Praça dos Girassóis) e dos endereços da Ana, Bia e Caio no OpenStreetMap e gravá-las no seed (`server/lib/src/seed/seed_base.dart`) e em `docs/SIMULACOES.md`; `upgradeIfOutdated` pela marca das coordenadas
- [X] T009 [P] Modelos `MapPoint`, `MapRoute`, `DeliveryMap` em `packages/core/lib/src/models/models.dart` (leitura tolerante; `source` desconhecido → `fallback`), com casos em `models_forward_compat_test.dart`

**Checkpoint**: banco, geometria pura e plano B prontos.

---

## Phase 3: User Story 1 - Acompanhar a entrega pelo trajeto real (Priority: P1) 🎯 MVP

**Goal**: o mapa do pedido com trajeto, distância, tempo e entregador sobre o trajeto.

**Independent Test**: quickstart, cenários 1 a 4, 7 e 8.

- [X] T010 [US1] Rota `GET /orders/{id}/map` em `server/lib/src/map/map_routes.dart` (dono do pedido; trajeto do cache ou do provedor; posição do entregador pela etapa, research R5; `stageLabel` e `etaMinutes`); registro em `server/lib/server.dart`
- [X] T011 [US1] Gravar destino, `distance_m` e `route_id` no `POST /orders` com entrega e `out_for_delivery_at` no avanço para "Saiu para entrega" (`server/lib/src/orders/order_routes.dart`)
- [X] T012 [P] [US1] Simulador: `packages/core/lib/src/api/mock_map.dart` + rota no `MockApiClient` (sempre `fallback`, geometria determinística); bateria verde contra o simulador
- [X] T013 [US1] Bateria verde contra o servidor (`MAP_PROVIDER=simulated`)
- [X] T014 [P] [US1] `MapRepository.orderMap` em `packages/core/lib/src/repositories/repositories.dart`
- [X] T015 [P] [US1] DS: `MapSummary` (VM + Factory + Component: etapa, "3,2 km · 12 min", entregador) e `SimpleMap` (mapa simplificado em `CustomPainter`, loja, destino, entregador, trajeto, aviso), exportados e no Sample App
- [X] T016 [US1] Cena `lib/scenes/order_tracking/` reescrita: `OrderMapServer`, ViewModel (consulta a cada 5 s com a tela aberta, interpola o entregador sobre a geometria, retirada = só a loja com "Retire aqui"), View com `flutter_map` (tiles de `tileUrl`, `PolylineLayer`, marcadores, atribuição) e sem painel lateral (FR-014)
- [X] T017 [US1] `test/scenes/order_map_view_model_test.dart`: entrega, retirada, avanço de etapa, posição sobre o trajeto, pedido de outra conta (`order_not_found`)

**Checkpoint**: US1 funciona com o servidor em `simulated` e em `osm`.

---

## Phase 4: User Story 3 - O app continua funcionando sem o serviço de mapa (Priority: P2)

**Goal**: plano B sem tela de fora do ar.

**Independent Test**: quickstart, cenários 5 e 6.

- [X] T018 [US3] `OsmMapProvider` em `server/lib/src/map/osm_map_provider.dart` (OSRM + Nominatim, `User-Agent` do app, 5 s, 1 pedido/s no Nominatim, 429/erro → plano B; validação da resposta como dado não confiável, research R8), com teste de unidade usando um `http.Client` falso
- [X] T019 [US3] Cache em `map_routes`/`map_geocodes` (30 dias; não achado 1 dia; plano B fora do cache) e teste de que a segunda leitura não chama o provedor (SC-005)
- [X] T020 [US3] App: `source = fallback` ou 5 s sem nenhuma imagem → `SimpleMap` com o aviso e "Tentar de novo" (FR-011); nunca `server_down`; caso no teste da ViewModel

---

## Phase 5: Taxa pela distância (FR-010; só com A-3 aprovada)

- [X] T021 Taxa pela distância do trajeto em `server/lib/src/orders/pricing.dart` (faixas do `settings`), espelhada no simulador, com teste de unidade (3 km, 14 km, teto) e a bateria do carrinho ajustada

---

## Phase 6: Polish & Cross-Cutting Concerns

- [X] T022 [P] `docs/SIMULACOES.md` (seção do mapa: serviços, atribuição, limites, área, pontos de demonstração, plano B, como trocar, FR-015), `docs/DESIGN_SYSTEM.md`, `docs/ARQUITETURA.md`, `docs/INTER_TELAS.md` (`no_route`, plano B), créditos com a atribuição do OpenStreetMap
- [X] T023 README: mapa real e plano B, variáveis `MAP_*`, taxa pela distância, tabela do contrato 1.4.0 (rota do mapa)
- [X] T024 `flutter analyze` e as suítes verdes
- [X] ~~T025~~ (adiada para a onda 7) Integração real com o OSRM/Nominatim, textos maliciosos (research R8) e acesso negado → **feita** na onda 9 (009): `real_services_test.dart` (tag `servico-real`, só à mão, A-2) e os portões
- [X] ~~T026~~ (adiada para a onda 7, 028) Posição real do entregador por GPS (FR-009) → **feita** na onda 7, 028 (conferida na 009 T003, 2026-12-06)
- [ ] ~~T027~~ (014-B, nesta onda) US2: confirmar o pino no cadastro de endereço — planejada em `specs/014-cadastro-endereco/tasks.md` (fase 014-B)

## Dependencies & Execution Order

- Setup → Foundational → US1 → US3 → taxa → Polish.
- A 016 (mesma onda) troca os estados do pedido; T010 já usa a tabela de posição por etapa com os
  estados antigos e os novos (research R5).
- [P] dentro de cada fase: arquivos diferentes.
