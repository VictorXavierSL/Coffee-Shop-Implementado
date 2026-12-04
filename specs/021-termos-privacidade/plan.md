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

---

# Parte B — Termos no perfil, "Baixar meus dados" e "Excluir minha conta" (021-B, onda 6)

**Date**: 2026-12-03 | Estende a parte A acima; a entrada é a seção do perfil da **010**.

## Summary (021-B)

O perfil (010) ganha a seção **"Termos, privacidade e créditos"**: os três textos abrem a cena
`legal_document` da parte A (com versão e "Vigente desde"), e mais duas ações:

- **Baixar meus dados** (US4, FR-010): folha que pede a senha (ou, em conta Google/Apple, repete a
  autorização simulada do provedor, como no login da 005). O servidor monta **um único JSON
  formatado** (decisão do dono, 2026-12-03) com perfil, endereço, cartões mascarados, pedidos,
  pagamentos sem dados de cartão, avaliações, favoritos, notificações, cupons e aceites, e o app
  salva ou compartilha pelo mesmo `FileSaver` da 018 (`meus-dados-AAAA-MM-DD.json`). No máximo 1
  por hora: "Você já baixou seus dados há pouco. Tente de novo em alguns minutos."
- **Excluir minha conta** (US5, FR-011): tela de confirmação que mostra o que será apagado, o que
  fica sem o nome (pedidos e notas) e "Não pode ser desfeito"; pede a senha, ou digitar
  `EXCLUIR` em conta Google/Apple. Com pedido em andamento, o servidor recusa; com reembolso
  disponível não solicitado (017), avisa e pede uma segunda confirmação. Ao concluir: sessão
  encerrada em todos os aparelhos, conta lembrada esquecida (005), aviso "Sua conta foi excluída."
  e volta ao login completo.

Contrato **1.5.0** (fatia 021-B).

## Technical Context (021-B)

- Dependências: nenhuma (JSON pelo `dart:convert`; download pelo `FileSaver` da 018).
- Storage: migração `018_account_deletion.sql` ([data-model](data-model.md), seção 021-B):
  - `orders.user_id`, `product_reviews.user_id` e `order_ratings.user_id` passam a aceitar `NULL`
    com `ON DELETE SET NULL` (anonimizar em vez de apagar); o nome exibido vira "Cliente removido"
    no pedido/nota e "Cliente" nas avaliações;
  - tabela `account_deletions (id, deleted_at)` — só o registro mínimo, sem dados pessoais;
  - tabela `data_exports (user_id, created_at)` para o limite de 1 por hora (apagada com a conta).
- A exclusão roda **numa transação** (tudo ou nada): anonimiza, apaga a foto (`user_avatars`),
  apaga o usuário (o resto sai em cascata: endereço, cartões, favoritos, notificações, sessões,
  lembretes, cupons, carrinho), grava `account_deletions`.
- Restaurar o banco (`POST /demo/reset`, 002) já recria as contas de demonstração (FR-012).
- ADM (024–026): uma conta ADM só exclui a si mesma se não for o último ADM ativo
  (`409 last_admin`); a regra entra agora no servidor, a tela de ADM é da onda 7.
- Testing: regras da [fatia 1.5.0](contracts/lgpd-1.5.0.md) no simulador e no servidor;
  ViewModels da seção do perfil, da folha de exportação e da confirmação de exclusão.

## Constitution Check (021-B)

| Princípio | Situação |
|---|---|
| I–IV | OK. Cena nova `account_deletion`; folha de exportação dentro da `profile`; DS reaproveita `text_field`, `action_tile` e `app_message`. |
| V–VI | OK. O arquivo é montado no servidor; as rotas entram no 1.5.0 antes do código. |
| VII | OK. A "autorização do provedor" é a simulada da 005; documentado em `docs/SIMULACOES.md`. |
| VIII | OK, portão de texto abaixo. Portão de acesso: só a própria conta (`/me`). |
| X | OK. Nenhum pacote novo. |
| README | Mudanças a refletir: seção no perfil, rotas novas, o que a exclusão apaga e o que guarda. |

### Portão de segurança de texto (FR-014)

- Senha e a palavra `EXCLUIR`: validadas no servidor (senha pelo hash; `EXCLUIR` comparada
  exatamente, sem diferenciar espaços nas pontas); erro genérico, sem dizer o que está errado além
  do campo.
- Textos legais: exibidos sempre como texto (parte A, sem interpretar marcação).
- Arquivo exportado: JSON (`jsonEncode` escapa aspas e controles); textos do cliente que começam
  com `=`, `+`, `-`, `@`, tab ou CR recebem um apóstrofo na frente (contra fórmula ao abrir em
  planilha). Campos tratados: nome, nome de usuário, endereço, comentários de avaliações, nome
  impresso dos cartões.
- Casos maliciosos para a esteira (009, onda 7): comentário `=HYPERLINK(...)`, nome
  `<script>`, `' OR '1'='1` na senha, `EXCLUIR` com espaços e minúsculas.

## Project Structure (021-B)

```text
packages/api_contract/openapi.yaml       # fatia 021-B do 1.5.0
server/migrations/018_account_deletion.sql
server/lib/src/legal/data_export.dart    # monta o JSON
server/lib/src/legal/account_deletion.dart
packages/core/…/mock_lgpd.dart, repositories.dart (PrivacyRepository)
lib/scenes/profile/                      # seção "Termos, privacidade e créditos" + folha de exportação
lib/scenes/account_deletion/
```

## Decidido com o dono (021-B) — 2026-12-03

- Arquivo de "Baixar meus dados": um único JSON formatado.

## A confirmar com o dono (021-B) — RESPONDIDO em 2026-12-03

- **B-1 — Nova versão da Política.** A Política atual diz "Baixar os dados e excluir a conta entram
  numa próxima versão do app". Com a 021-B ela precisa explicar as duas ações. Proposta: publicar
  a **versão 2** da Política (o seed já nasce com ela e com o aceite das contas de demonstração);
  contas criadas fora do seed veem "Atualizamos nossos termos" no próximo login (021-A US3).
  **Resposta do dono: aprovado.** As contas de demonstração já vêm com o aceite; só as criadas
  depois precisam aceitar de novo.
