# Tasks: Tela de Usuário (Perfil) — onda 6

**Input**: [plan.md](plan.md), [spec.md](spec.md), [research.md](research.md),
[data-model.md](data-model.md), [contracts/profile-1.5.0.md](contracts/profile-1.5.0.md),
[quickstart.md](quickstart.md)

**Tests**: só os que mostram que nada quebrou (decisão do dono, 2026-12-03). Robustos na onda 7.

**Ordem da onda 6**: 010 → 011-B → 014-C → 021-B → 022-B. A 010 vem primeiro porque as outras
partes são atalhos ou itens da tela dela.

**Parada obrigatória**: só depois do `/speckit-analyze` da onda e da aprovação do dono.

## Format: `[ID] [P?] [Story] Description`

## Phase 1: Setup (contrato 1.5.0)

- [X] T001 Fatia 010 em `packages/api_contract/openapi.yaml` ([contrato](contracts/profile-1.5.0.md)): versão 1.5.0, `User.hasPassword`, `ProfileUpdate`, `EmailChange`, `PasswordChange`, `OrderSummary`, `OrderHistoryPage`, `PATCH /me`, `PUT /me/email`, `PUT /me/password`, `GET /me/orders`; `docs/API.md` e `API_CHANGELOG.md`
- [X] T002 Bateria "perfil 1.5.0" em `packages/api_contract/lib/src/contract_suite.dart` (regras 1–10) e contagem de operações em `response_validator_test.dart`

## Phase 2: Foundational

- [X] T003 `server/migrations/017_profile.sql` (índice do histórico) e `server/lib/src/seed/seed_base.dart` sem mudanças de dados
- [X] T004 [P] Servidor: `server/lib/src/auth/profile_routes.dart` (`PATCH /me`, `PUT /me/email`, `PUT /me/password` com `SessionService.revokeAllExcept` e limitador `password_change`), `userJson` com `hasPassword`; rotas e caminhos em `server/lib/server.dart`
- [X] T005 [P] Servidor: `server/lib/src/orders/order_history.dart` (`GET /me/orders`, cursor `created_at|id`, `itemsSummary`)
- [X] T006 [P] Core: modelos (`User.hasPassword`, `OrderSummary`, `OrderHistoryPage`), `ProfileRepository` (update, changeEmail, changePassword), `OrderRepository.history`
- [X] T007 Core: simulador `packages/core/lib/src/api/mock_profile.dart` com as mesmas regras; rotas em `mock_api_client.dart`; a bateria passa no simulador e no servidor
- [X] T008 [P] DS: `ProfileMug` (caneca vista de cima, `profile_mug_painter.dart`, iniciais, foto com recorte central, falha → iniciais), `OrderHistoryTile`, `ShortcutRow`, `AvatarButton`; exports, teste do DS e seção no Sample App; `docs/ASSETS.md` com `profile_mug`

## Phase 3: US1 — Ver o perfil (P1)

- [X] T009 [US1] Cena `lib/scenes/profile/` (cinco papéis): caneca, nome, `@usuário`, e-mail com provedor, endereço padrão, "Cliente desde mês/ano"
- [X] T010 [US1] Home: `AvatarButton` no topo abre o perfil; botões de tema e sair saem do topo (R1, R8); ajustar os testes da Home

## Phase 4: US3 — Histórico de compras (P1)

- [X] T011 [US3] Histórico na `profile`: 10 por vez, rolagem infinita com loading compacto, erro compacto só no histórico, vazio "Você ainda não fez pedidos" + "Ver cardápio"; toque abre o detalhamento (016)

## Phase 5: US2 — Editar os dados (P1)

- [X] T012 [US2] Cena `lib/scenes/profile_edit/`: nome e usuário (`PATCH /me`), erros no campo, "Salvar" sem envio duplicado, `PopScope` com "Descartar alterações?"
- [X] T013 [US2] Foto na edição (galeria, câmera, remover; rotas da 005) e item "Endereço" (liga com a 014-C)
- [X] T014 [US2] Folhas "Alterar e-mail" (senha quando `hasPassword`) e "Alterar senha" / "Criar senha"; "Senha atual incorreta"; textos no `ErrorCatalog`

## Phase 6: US4 — Atalhos (P2)

- [X] T015 [US4] Atalhos: Favoritos (aba da Home), Tema (alterna na hora), Sair (confirma e volta ao login); Meus cartões, Meus cupons e a seção de termos entram com 011-B, 022-B e 021-B; Sons do app só na onda 8

## Phase 7: Polish

- [X] T016 [P] Testes das ViewModels `profile` e `profile_edit` (dados, histórico paginado, vazio, erro só no histórico, descarte, senha errada)
- [X] T017 [P] Docs: `docs/API.md`, `API_CHANGELOG.md`, `INTER_TELAS.md`, `ARQUITETURA.md`, `DESIGN_SYSTEM.md`, `SIMULACOES.md` (troca de e-mail simulada); README (Perfil, acesso pela foto, rotas, 1.5.0)
- [X] T018 `flutter analyze` e as suítes verdes (app, core, DS, api_contract, servidor)
- [X] ~~T019~~ (adiada para a onda 7) Textos maliciosos (FR-014) e acesso negado das rotas novas → **feita** na onda 9 (009): portões `malicious_text_test.dart` e `access_denied_test.dart`

## Dependencies & Execution Order

Setup → Foundational → US1 → US3 → US2 → US4 → Polish. Total: **18 tarefas** (+1 adiada).
