# Tasks: Termos, Privacidade e Créditos — parte A (021-A, onda 2)

**Input**: [plan.md](plan.md), [spec.md](spec.md), [research.md](research.md),
[data-model.md](data-model.md), [contracts/legal-1.1.0.md](contracts/legal-1.1.0.md),
[quickstart.md](quickstart.md)

**Tests**: incluídos (princípio IX, portão de texto 1.5.0, regra 6 do `ONDAS.md`).

**Pré-requisito**: fases 1–2 e US2 (cadastro) da [005](../005-autenticacao-contas/tasks.md).
Só a **parte A**; US4 e US5 (baixar dados, excluir conta) e o perfil (US2 cenário 2) ficam para a
021-B (onda 6).

**Parada obrigatória**: só depois do `/speckit-analyze` e da aprovação do dono.

## Format: `[ID] [P?] [Story] Description`

---

## Phase 1: Setup

- [X] T001 Conferir que a fatia 1.1.0 da 005 (T004 da 005) está no `packages/api_contract/openapi.yaml` e acrescentar a ela os modelos, rotas, códigos (`terms_outdated`, `terms_acceptance_required`) e a barreira de [contracts/legal-1.1.0.md](contracts/legal-1.1.0.md); atualizar `docs/API_CHANGELOG.md`

## Phase 2: Foundational

- [X] T002 Casos das regras 1–4 de [contracts/legal-1.1.0.md](contracts/legal-1.1.0.md) na bateria `packages/api_contract/lib/src/contract_suite.dart` (falhando)
- [X] T003 `server/migrations/003_legal.sql` com `legal_documents` e `legal_acceptances` (`data-model.md` → `legal_acceptances.id`, `legal_acceptances.user_id`, `legal_acceptances.accepted_at`, `legal_documents.type`, `legal_documents.version`, `legal_documents.title`, `legal_documents.body`, `legal_documents.changes_summary`, `legal_documents.effective_at`; `legal_acceptances.terms_version`, `legal_acceptances.privacy_version`, `legal_acceptances.origin`)
- [X] T004 [P] `server/lib/src/legal/legal_texts.dart` com os textos 1.0 de Termos, Política e Créditos (FR-004, FR-005 com os itens da 005 e da 031, FR-006, FR-008 e research R4: professor Malfate, autores do Figma original, dono do repositório `VictorXavierSL`, pacotes e licenças), com o aviso de que não é aconselhamento jurídico; seed em `server/lib/src/seed/seed_base.dart` com os documentos e o aceite das três contas de demonstração (`data-model.md`, "Seed")
- [X] T005 [P] Modelos `LegalDocument`, `LegalVersions` e `User.termsAccepted` (ausente = `true`) em `packages/core/lib/src/models/`, com teste em `packages/core/test/models_forward_compat_test.dart`
- [X] T006 [P] Validação de `termsVersion`/`privacyVersion` (`data-model.md` → `legal_documents.version`), `type` em lista fechada e `changesSummary` (`data-model.md` → `legal_documents.changes_summary`) em `server/lib/src/validation/validator.dart`, com os textos maliciosos da research R5 em `server/test/unit/validator_test.dart`

**Checkpoint**: documentos no banco, bateria rodando (falhando nas histórias).

---

## Phase 3: User Story 2 - Ler os termos, a privacidade e os créditos (Priority: P1) 🎯 MVP

**Goal**: textos legíveis sem login e rodapé no login e na boas-vindas (o perfil fica para a 021-B).

**Independent Test**: quickstart, cenário 1.

- [X] T007 [P] [US2] Teste da `LegalDocumentViewModel` (carrega, mostra versão e "Vigente desde", corpo com `<script>` aparece como texto) em `test/scenes/legal_document_view_model_test.dart`
- [X] T008 [US2] `server/lib/src/legal/legal_routes.dart`: `GET /legal` e `GET /legal/{type}` públicas, registradas em `server/lib/server.dart`
- [X] T009 [P] [US2] Mesmas rotas no simulador `packages/core/lib/src/api/mock_api_client.dart`
- [X] T010 [US2] `LegalRepository` (`versions()`, `document(type)`) em `packages/core/lib/src/repositories/repositories.dart`
- [X] T011 [P] [US2] Componente `StudyFooter` em `packages/design_system/lib/src/components/study_footer/` (três arquivos), exportado e no Sample App
- [X] T012 [US2] Cena nova `lib/scenes/legal_document/` (5 papéis): título, versão, "Vigente desde DD/MM/AAAA", corpo em texto puro (`## ` subtítulo, `- ` item); loading e erros da 004
- [X] T013 [US2] Rodapé "Projeto de estudo, sem fim comercial · Créditos" no login (`lib/scenes/login/`) e na boas-vindas (`lib/scenes/welcome/`), abrindo os Créditos sem login

**Checkpoint**: Créditos abertos com 1 toque a partir do login.

---

## Phase 4: User Story 1 - Aceitar os termos ao criar a conta (Priority: P1)

**Goal**: nenhuma conta nasce sem aceite; Google/Apple passam pela tela de aceite no primeiro acesso.

**Independent Test**: quickstart, cenários 2, 3 e 4.

- [X] T014 [P] [US1] Testes da `RegisterViewModel` (botão desativado sem a caixa, dica, dados mantidos ao voltar dos termos, `409 terms_outdated` mostra a versão nova para marcar de novo) em `test/scenes/register_view_model_test.dart`
- [X] T015 [P] [US1] Testes da `TermsAcceptanceViewModel` (primeiro acesso: "Antes de começar"; aceitar chama a rota e segue o `PostLoginRouter`) em `test/scenes/terms_acceptance_view_model_test.dart`
- [X] T016 [US1] `POST /auth/register` exige `acceptedTerms` (`422` / `409 terms_outdated`) e grava o aceite com a origem `register` em `server/lib/src/auth/auth_routes.dart`; `POST /auth/external` grava nada e devolve `termsAccepted: false` no primeiro acesso
- [X] T017 [US1] `POST /me/legal-acceptance` em `server/lib/src/legal/legal_routes.dart` (origem `google`, `apple` ou `new_version`; `data-model.md` → `legal_acceptances.origin`)
- [X] T018 [P] [US1] Cadastro com aceite e rota de aceite no simulador `packages/core/lib/src/api/mock_api_client.dart`, com uma conta externa nova sem aceite só para o teste do simulador
- [X] T019 [US1] `AuthRepository.register(..., acceptedTerms:)` e `LegalRepository.accept(versions)` em `packages/core/lib/src/repositories/repositories.dart`
- [X] T020 [US1] Caixa "Li e concordo com os **Termos de Uso** e a **Política de Privacidade**" (desmarcada, nomes tocáveis que abrem `legal_document` por cima) e a dica "Aceite os termos para continuar." em `lib/scenes/register/`
- [X] T021 [US1] Cena nova `lib/scenes/terms_acceptance/` (5 papéis), modo "Antes de começar" (primeiro acesso)
- [X] T022 [US1] `TermsStep` no `lib/app/post_login_router.dart`, **antes** do lugar reservado ao endereço (014-A), com teste em `test/app/post_login_router_test.dart` (teste do `PostLoginRouter` feito em `test/scenes/onda2_scenes_test.dart`)

**Checkpoint**: SC-001 (0 contas sem aceite, inclusive por chamada direta).

---

## Phase 5: User Story 3 - Aceitar uma nova versão dos termos (Priority: P2)

**Goal**: versão nova → tela de aceite no próximo login e com o app aberto; "Agora não" desconecta.

**Independent Test**: quickstart, cenários 5, 6 e 7.

- [X] T023 [P] [US3] Integração em `server/test/integration/terms_gate_test.dart`: depois de publicar, rota autenticada → `403 terms_acceptance_required`, `GET /me`/aceite/logout liberados; depois do aceite → `200`; reset volta à 1.0 com as contas aceitas
- [X] T024 [P] [US3] Teste de fluxo `test/flows/termos_versao_nova_test.dart`: Home aberta → versão nova → tela de aceite por cima → aceitar → Home recarrega; "Agora não" → login
- [X] T025 [US3] Barreira `server/lib/src/legal/terms_gate.dart` (middleware depois da autenticação, com as exceções de [contracts/legal-1.1.0.md](contracts/legal-1.1.0.md)) e `POST /demo/legal/{type}/publish` em `server/lib/src/demo/demo_routes.dart` (`DEMO_MODE` + `X-Demo-Key`)
- [X] T026 [P] [US3] Barreira e publicação no simulador `packages/core/lib/src/api/mock_api_client.dart`
- [X] T027 [US3] Modo "Atualizamos nossos termos" na cena `lib/scenes/terms_acceptance/` (resumo das mudanças, "Aceitar e continuar", "Agora não" → logout da 005)
- [X] T028 [US3] `403 terms_acceptance_required` no `lib/app/inter_screens/error_catalog.dart` abre a tela de aceite por cima (como a sessão expirada da 005); `docs/INTER_TELAS.md` e o catálogo da 004 (FR-005) com a linha nova

**Checkpoint**: SC-002 (100% dos logins com versão nova passam pelo aceite).

---

## Phase 6: Polish & Cross-Cutting Concerns

- [X] T029 [P] `docs/SIMULACOES.md`: textos de demonstração (não são aconselhamento jurídico) e como publicar uma versão nova; `docs/API.md` com as rotas
- [X] T030 [P] README: seção "Termos, privacidade e créditos" (onde ler, aceite, versão nova, créditos)
- [ ] T031 Rodar todos os testes (mesmos comandos da 005, T073) e o quickstart na tela com o dono
- [X] T032 Registrar na linha do tempo e marcar as tarefas `[X]`

---

## Dependencies & Execution Order

- Depende da 005: fases 1–2 (contrato, `PostLoginRouter`), US2 (cadastro) e US3 (externo) e o
  logout que esquece o aparelho (US5).
- Fase 2 → US2 (MVP: ler os textos) → US1 → US3 → Polish.
- A US1 precisa da cena `legal_document` da US2 (os links do cadastro abrem ela).

### Parallel Opportunities

- T004, T005 e T006; em cada história, os testes [P], o simulador e o componente do DS.

## Implementation Strategy

MVP = US2 (textos e rodapé, sem mexer no cadastro). Depois US1 e US3. A 021-B (onda 6) estende
com o perfil, a exportação e a exclusão.

## Notes

- Total: **32 tarefas** (Setup 1 · Foundational 5 · US2 7 · US1 9 · US3 6 · Polish 4).
- Trechos dos termos que dependem de specs futuras (017, 019, 008, 012) entram na onda delas, com
  versão nova (regra 3).

---

# Tasks: Parte B — Termos no perfil, meus dados e excluir conta (021-B, onda 6)

**Input**: [plan.md](plan.md) (parte B), [data-model.md](data-model.md) (parte B),
[contracts/lgpd-1.5.0.md](contracts/lgpd-1.5.0.md). **Pré-requisito**: 010 implementada.

- [X] T074 Fatia 021-B no `openapi.yaml` (`ReauthRequest`, `AccountDeletionPreview`, `AccountDeletionRequest`, `POST /me/data-export`, `GET /me/deletion`, `POST /me/delete`, erros `export_too_soon`, `order_in_progress`, `refund_not_accepted`, `last_admin`); docs da API; regras 1–10 na bateria
- [X] T075 `server/migrations/018_account_deletion.sql` (FKs `SET NULL`, `account_deletions`, `data_exports`); pedido/nota sem dono mostram "Cliente removido", avaliação sem dono "Cliente"
- [X] T076 [P] Servidor: `data_export.dart` (JSON formatado, sem segredos, proteção contra fórmula, limite 1/h)
- [X] T077 [P] Servidor: `account_deletion.dart` (prévia, recusas, transação tudo ou nada, revogar sessões e lembretes, último ADM)
- [X] T078 [P] Core: `PrivacyRepository` (export como `DownloadedFile`, preview, delete) e o simulador com as mesmas regras
- [X] T079 [US2] Perfil: seção "Termos, privacidade e créditos" abrindo a `legal_document` da parte A
- [X] T080 [US4] Folha "Baixar meus dados" (senha ou autorização simulada), salvar/compartilhar pelo `FileSaver` da 018, mensagem do limite
- [X] T081 [US5] Cena `lib/scenes/account_deletion/`: o que apaga e o que guarda, senha ou `EXCLUIR`, recusa com pedido em andamento, segunda confirmação com reembolso, "Sua conta foi excluída." e volta ao login esquecendo a conta lembrada
- [X] T082 [P] Testes das ViewModels (exportar, limite, exclusão com cada recusa); textos no `ErrorCatalog`
- [X] T083 Docs: Política versão 2 (B-1: baixar meus dados e o que a exclusão apaga e guarda; seed com o aceite), `SIMULACOES.md`, API, README; suítes verdes
- [X] ~~T084~~ (adiada para a onda 7) Textos maliciosos (FR-014) e acesso negado → **feita** na onda 9 (009): `malicious_text_test.dart` (JSON exportado) e `access_denied_test.dart`

Total da parte B: **10 tarefas** (+1 adiada).
