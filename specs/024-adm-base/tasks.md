# Tasks: 024 — Painel de ADM, base (onda 7, contrato 1.6.0)

**Input**: [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/adm-base-1.6.0.md](contracts/adm-base-1.6.0.md)

## Fase 1 — Contrato e servidor

- [ ] T001 Fatia 024 no `openapi.yaml` (1.6.0, tag ADM): `AdminDashboard`, `AdminOrderSummary`, `AdminOrder`, `AuditEntry`, rotas `/admin/*`, `staff_password_only` (external, remembered, resume), `reauth_required`; contagem de operações no `response_validator_test`
- [ ] T002 Bateria "adm base 1.6.0" (regras 1–7) em `contract_suite.dart`
- [ ] T003 `server/migrations/019_admin_base.sql` (`audit_log` com trigger, `access_denials`, índice) e seed (`u_admin`, pedidos do dia)
- [ ] T004 [P] `server/lib/src/admin/admin_guard.dart` (`requireRole`, `reauth`, registro de negados) e `audit_log.dart` (`record`, `redact`)
- [ ] T005 [P] `server/lib/src/admin/admin_routes.dart` (dashboard, pedidos, detalhe, registro) e rotas no `server.dart`; versão 1.6.0
- [ ] T006 Login só com senha: recusa no `external`, no `remembered` e no `resume`, sem lembrete no login de ADM, código da 005 para ADM sem senha
- [ ] T007 Teste de integração: `UPDATE`/`DELETE` no `audit_log` falham (regra 8)

## Fase 2 — Core e simulador

- [ ] T008 Modelos (`AdminDashboard`, `AdminOrderSummary`, `AdminOrder`, `AuditEntry`, `UserRole` no `User`) e `AdminRepository`
- [ ] T009 Simulador `mock_admin.dart` com as mesmas regras; bateria verde no simulador

## Fase 3 — Design System

- [ ] T010 [P] `StatTile` (valor, rótulo, tocável), `AdminMenuTile`, `AuditEntryTile`; teste e Sample App

## Fase 4 — App

- [ ] T011 [US1] `PostLoginRouter`: ADM → `admin_home` (sem endereço); login mostra "Contas ADM entram só com senha."; ADM nunca lembrado; `403 admin_required` → login
- [ ] T012 [US2] Cena `admin_home`: quatro índices (30 s, "Atualizado às HH:MM", último valor sem rede), menu com os itens prontos, Sair
- [ ] T013 [US2] Cenas `admin_orders` (filtros do dia, em aberto, por etapa; 20 por vez) e `admin_order_detail` (só leitura)
- [ ] T014 [US3] Cena `admin_audit` (filtros por período, ADM e tipo; 20 por vez; texto puro)
- [ ] T018 [US4] Servidor: `/demo/*` exige papel ADM (exceto `inbox` e `reset` com a chave), auditoria `demo.*`, `GET /admin/demo`; regras 9–10 na bateria; simulador igual; ajustar as baterias e testes que chamam `/demo/*` com o cliente para usar a sessão `admin`
- [ ] T019 [US4] Cena `admin_demo`: escolher pedido, operações por pedido (avançar, Pix aprovado/negado, marcações do entregador, estorno do cancelamento, nota) e gerais (varrer entregas, Pix a vencer, nova versão dos termos, restaurar dados); botões "Forçar: <inter tela>" para cada inter tela de erro da 004
- [ ] T020 [US4] Tirar das telas do cliente: "Atualizar status" (`order_tracking`, 016) e o botão do banco simulado (`pix_payment`, 015); o selo "Pix de demonstração" continua; ajustar testes dessas cenas
- [ ] T015 [P] Testes das ViewModels (índices, filtros, registro, `403` → login)

## Fase 5 — Fechamento

- [ ] T016 Docs: API, API_CHANGELOG 1.6.0, ARQUITETURA, DESIGN_SYSTEM, SIMULACOES, README (conta `admin`, rotas, "só com senha")
- [ ] T017 Suítes verdes (servidor, core, app, DS, api_contract) e `flutter analyze`
