# Tasks: 027 — Painel de ADM, monitoramento (onda 7, contrato 1.6.0)

**Input**: [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/adm-monitoring-1.6.0.md](contracts/adm-monitoring-1.6.0.md). Depende da 024 e da 025.

- [X] T001 Fatia 027 no `openapi.yaml`; bateria "adm monitoramento 1.6.0" (regras 1–7)
- [X] T002 Migração `022_admin_monitoring.sql`; bairro gravado na criação do pedido; centros dos bairros do seed
- [X] T003 [P] `dashboard_routes.dart` (resumo, série, rankings, regiões) com as fórmulas da R1
- [X] T004 [P] `status_routes.dart` e `metrics.dart` (saúde a cada 30 s, erros por código, limpeza de 24 h)
- [X] T005 Core: modelos, `AdminMonitoringRepository`, simulador com as mesmas regras
- [X] T006 [P] DS: `MoneySummaryCard`, `BarChart` (com números em texto e semântica), `RankingList`, `HealthRow`; teste e Sample App
- [X] T007 [US1] Cena `admin_dashboard` (períodos, resumo, gráfico, rankings, aviso de custo; "Vendas do dia" da 024 abre no Hoje)
- [X] T008 [US2] Cena `admin_regions` (lista e mapa por centro de bairro)
- [X] T009 [US3] Cena `admin_status` (cores, números, erros de 24 h, 30 s)
- [X] T010 [P] Testes das ViewModels
- [X] T011 Docs (API, API_CHANGELOG, ARQUITETURA, README) e suítes verdes

## Notas da implementação (2026-12-04)

- **Acréscimos ao plano** (sem mudar regra): `orders.cancelled_stage` na migração 022 (a etapa em que o
  pedido foi cancelado; sem ela não dava para saber o "cancelado antes do preparo" do FR-002);
  `tileUrl`/`attribution` em `regions` (o mapa com imagens da 008; nulos = mapa simplificado);
  `history24h` em cada serviço do status (contagem por estado nas 24 h, Key Entities); o período
  repetido em cada resposta (`period`, `from`, `to`, `granularity`).
- **Desvio da R3**: o centro do bairro não é geocodificado pelo provedor do mapa. A migração preenche os
  bairros conhecidos (os do seed); bairro sem centro vem com `center: null` e fica só na lista.
- **"Mais bem avaliados"** usa todas as avaliações visíveis (de todo o tempo), não só as do período: a
  nota é a reputação do café, e no período curto quase nenhum teria 3 avaliações.
- **Status sem chamar os serviços públicos**: mapa e CEP mostram o último resultado das consultas reais
  (avisadas pelo `MapService` e pela rota de CEP), para não gastar o limite do OSM e do ViaCEP a cada 30 s.
  Sem consulta nas últimas 24 h, ficam verdes sem tempo de resposta.
- Os itens antigos sem custo ganharam o custo do tamanho de hoje (migração 022 e seed), para o lucro do
  seed não sair inflado.

## Respostas do dono (2026-12-04)

Todas as notas acima foram **aprovadas como estão**: centros só dos bairros conhecidos (os outros na
lista); "mais bem avaliados" com as avaliações de sempre; mapa e CEP no status pelo último resultado
real; os campos a mais ficam no contrato 1.6.0.
