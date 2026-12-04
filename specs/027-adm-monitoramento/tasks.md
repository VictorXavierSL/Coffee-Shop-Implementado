# Tasks: 027 — Painel de ADM, monitoramento (onda 7, contrato 1.6.0)

**Input**: [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/adm-monitoring-1.6.0.md](contracts/adm-monitoring-1.6.0.md). Depende da 024 e da 025.

- [ ] T001 Fatia 027 no `openapi.yaml`; bateria "adm monitoramento 1.6.0" (regras 1–7)
- [ ] T002 Migração `022_admin_monitoring.sql`; bairro gravado na criação do pedido; centros dos bairros do seed
- [ ] T003 [P] `dashboard_routes.dart` (resumo, série, rankings, regiões) com as fórmulas da R1
- [ ] T004 [P] `status_routes.dart` e `metrics.dart` (saúde a cada 30 s, erros por código, limpeza de 24 h)
- [ ] T005 Core: modelos, `AdminMonitoringRepository`, simulador com as mesmas regras
- [ ] T006 [P] DS: `MoneySummaryCard`, `BarChart` (com números em texto e semântica), `RankingList`, `HealthRow`; teste e Sample App
- [ ] T007 [US1] Cena `admin_dashboard` (períodos, resumo, gráfico, rankings, aviso de custo; "Vendas do dia" da 024 abre no Hoje)
- [ ] T008 [US2] Cena `admin_regions` (lista e mapa por centro de bairro)
- [ ] T009 [US3] Cena `admin_status` (cores, números, erros de 24 h, 30 s)
- [ ] T010 [P] Testes das ViewModels
- [ ] T011 Docs (API, API_CHANGELOG, ARQUITETURA, README) e suítes verdes
