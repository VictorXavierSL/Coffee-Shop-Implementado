# Implementation Plan: Termos, Privacidade e Créditos — parte A (onda 2)

**Branch**: `dev` (diretório `specs/021-termos-privacidade`) | **Date**: 2026-12-02 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/021-termos-privacidade/spec.md`

**Escopo**: só a **021-A** (`specs/ONDAS.md`, "Partes"): textos legais (Termos, Política,
Créditos), aceite no cadastro e no primeiro acesso por Google/Apple, novo aceite por versão e
rodapé do login e da boas-vindas. A **021-B** (seção no perfil, "Baixar meus dados", "Excluir
minha conta", confirmação por senha ou "EXCLUIR") é da onda 6 e terá um plano que **estende**
este (regra 4). Este plano **estende o da 005** (mesma onda): usa o cadastro, o login externo e o
`PostLoginRouter` dela.

**Parada obrigatória**: depois de `/speckit-tasks` e `/speckit-analyze`, pedir aprovação antes de
qualquer `/speckit-implement`.

## Summary

Os três textos vêm do servidor, com versão e data, e são lidos sem login. O cadastro só cria conta
com a caixa de aceite marcada, e o servidor guarda cada aceite. O primeiro acesso por Google/Apple
e toda versão nova dos Termos ou da Política passam pela tela de aceite, que é a primeira etapa
do `PostLoginRouter` (antes do endereço da 014-A e da Home); uma barreira no servidor impede pular
o aceite. Login e boas-vindas ganham o rodapé "Projeto de estudo, sem fim comercial · Créditos".
Créditos com os agradecimentos decididos pelo dono (professor Malfate, autores do Figma original,
dono do repositório).

## Technical Context

**Language/Version**: Dart ≥ 3.6 / Flutter ≥ 3.27 (como a 005).

**Primary Dependencies**: nenhuma nova (texto puro, sem renderizador de Markdown).

**Storage**: Postgres; migração `003_legal.sql` ([data-model.md](data-model.md)).

**Testing**: bateria de contrato (fatia 1.1.0 da onda 2) contra simulador e servidor;
integração da barreira; ViewModels das cenas `terms_acceptance` e `legal_document`; teste de
fluxo com versão nova.

**Target Platform**: web e Android/iOS.

**Project Type**: app Flutter + servidor de demonstração.

**Performance Goals**: Créditos em até 2 toques a partir do login e do perfil (SC-003; no login, 1).

**Constraints**: o aceite não pode ser pulado por chamada direta; textos sempre como texto.

**Scale/Scope**: 3 documentos, 2 tabelas, 4 rotas novas + 1 alterada, 2 cenas novas, 1 componente
novo no DS (`StudyFooter`).

## Constitution Check

| Princípio | Situação |
|---|---|
| I. Camadas | ✅ Textos e regra do aceite no servidor; o app só mostra e envia. |
| II. Cenas MVVM | ✅ `terms_acceptance` e `legal_document` com os 5 papéis; a etapa entra no `PostLoginRouter` da 005. |
| III. DS fiel à prévia 04 | ✅ Telas que a prévia não mostra: tokens e componentes do DS; `StudyFooter` sem cor fixa. |
| IV. Componentes | ✅ `StudyFooter` com VM + Factory + Component, exportado e no Sample App. |
| V. Servidor como fonte | ✅ Textos, versões e aceites vêm do servidor (FR-003). |
| VI. Contrato primeiro | ✅ Mesma fatia 1.1.0 da onda 2 ([contracts/legal-1.1.0.md](contracts/legal-1.1.0.md)). |
| VII. Simulações documentadas | ✅ Publicar versão nova só por rota de demonstração; textos marcados como não sendo aconselhamento jurídico. |
| VIII. Segurança | ✅ Barreira `403 terms_acceptance_required`; aceites só de acréscimo. Portão de texto: research R5. Portão de acesso: research R6. |
| IX. Testabilidade | ✅ Relógio injetável para a vigência; fakes no app. |
| X. Dependências mínimas | ✅ Nenhuma nova. |
| README prevalece | ✅ Sem divergência; o README ganha a seção de termos e créditos na entrega. |

**Resultado**: aprovado, sem exceções.

## Project Structure

### Documentation (this feature)

```text
specs/021-termos-privacidade/
├── spec.md
├── plan.md              # este arquivo (parte A)
├── research.md          # R1–R7
├── data-model.md        # 003_legal.sql, seed
├── quickstart.md        # 7 cenários
├── contracts/
│   └── legal-1.1.0.md
└── tasks.md             # /speckit-tasks
```

### Source Code (repository root)

```text
packages/api_contract/  openapi.yaml (fatia 1.1.0) · contract_suite.dart (regras 1–4)
packages/core/lib/src/  models (LegalDocument, LegalVersions, User.termsAccepted)
                        repositories (LegalRepository; register com acceptedTerms)
                        api/mock_api_client.dart (rotas e barreira)
packages/design_system/lib/src/components/study_footer/
server/
├── migrations/003_legal.sql
├── lib/src/legal/legal_routes.dart      # GET /legal, /legal/{type}, POST /me/legal-acceptance
├── lib/src/legal/terms_gate.dart        # barreira 403 terms_acceptance_required
├── lib/src/legal/legal_texts.dart       # textos 1.0 (seed)
├── lib/src/auth/auth_routes.dart        # register exige acceptedTerms
└── lib/src/demo/demo_routes.dart        # POST /demo/legal/{type}/publish
lib/
├── app/post_login_router.dart           # + TermsStep (antes do endereço da 014-A)
├── app/inter_screens/error_catalog.dart # 403 terms_acceptance_required → tela de aceite por cima
└── scenes/
    ├── terms_acceptance/   # nova
    ├── legal_document/     # nova (leitura)
    ├── register/           # caixa de aceite + links
    ├── login/ welcome/     # rodapé StudyFooter
docs/  API.md, API_CHANGELOG.md, SIMULACOES.md (publicar versão de demonstração), INTER_TELAS.md
README.md  termos, privacidade e créditos
```

**Structure Decision**: a mesma da 005.

## Ordem de implementação (para o `/speckit-tasks`)

Depois das fases 1–2 da 005 (contrato 1.1.0, migração 002, `PostLoginRouter`) e da US2 da 005
(cadastro): contrato e bateria da 021-A → migração 003 + seed → rotas e barreira (servidor e
simulador) → repositório → `StudyFooter` → cenas → etapa no `PostLoginRouter` → catálogo da 004 →
docs.

## Complexity Tracking

Nenhuma violação a justificar.
