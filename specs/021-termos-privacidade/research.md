# Research — 021-A Termos, privacidade e créditos (onda 2)

Data: 2026-12-02. Só a **parte A** (`specs/ONDAS.md`, "Partes"): textos legais (Termos, Política,
Créditos), aceite no cadastro e no primeiro acesso por Google/Apple, novo aceite por versão e
rodapé do login/boas-vindas. A **021-B** (seção no perfil, baixar dados, excluir conta) fica para
a onda 6, com a 010. Estende o plano da 005 (mesma onda).

## R1. Onde ficam os textos (FR-003)

- **Decision**: tabela `legal_documents` no servidor (`type` = `terms` | `privacy` | `credits`,
  `version` semântica "1.0", `effective_at`, `title`, `body`, `changes_summary`). O corpo é **texto
  puro** com uma convenção mínima: linhas que começam com `## ` viram subtítulo e linhas com `- `
  viram item de lista; o app monta isso com `Text` do DS, **nunca** interpretando HTML ou marcação
  (FR-014).
- Rotas públicas (sem login): `GET /v1/legal` (as três versões vigentes, sem o corpo) e
  `GET /v1/legal/{type}` (o documento vigente).
- Textos iniciais (seed, versão **1.0**, vigentes desde 2026-12-02) escritos a partir das FR-004,
  FR-005, FR-006 e FR-008, em linguagem simples, com o aviso de que **não são aconselhamento
  jurídico**. Os trechos que dependem de specs futuras (políticas de cancelamento da 017 e de
  avaliações da 019, mapa da 008, sons da 012) entram na versão dos termos da onda delas (regra 3
  do `ONDAS.md`), cada uma subindo a versão e pedindo novo aceite.
- **Alternatives considered**: textos fixos no app (fere o princípio V e não deixa mudar a versão
  sem nova versão do app); Markdown completo (exigiria pacote de renderização e abre espaço para
  links e marcação vindos de fora).

## R2. Aceite (FR-001, FR-002, FR-009)

- **Decision**: tabela `legal_acceptances` (`user_id`, `terms_version`, `privacy_version`,
  `accepted_at`, `origin` = `register` | `google` | `apple` | `new_version`), só de acréscimo.
  - Cadastro: `POST /v1/auth/register` (005) passa a exigir `acceptedTerms: {termsVersion,
    privacyVersion}` iguais às vigentes; faltando → `422 validation_error` (`details.acceptedTerms:
    required`); versão velha → `409 terms_outdated` com as versões atuais em `details`
    (edge case "versão nova durante o cadastro").
  - Primeiro acesso por Google/Apple e versão nova: `POST /v1/me/legal-acceptance` com as mesmas
    versões (exige sessão).
  - `User` ganha `termsAccepted` (bool: aceitou as versões vigentes).
  - **Barreira no servidor**: com a sessão aberta e o aceite em falta, as rotas autenticadas
    respondem `403 terms_acceptance_required` (com as versões atuais), **menos** `GET /me`,
    `POST /me/legal-acceptance`, `POST /auth/logout` e as rotas públicas. Assim o aceite não pode
    ser pulado por chamada direta (US3 cenário 3, SC-001, SC-002).
- **Contas de demonstração** (FR-012): o seed já grava o aceite da versão vigente; o reset recria.
- Publicar uma versão nova na demonstração: `POST /v1/demo/legal/{type}/publish` (só `DEMO_MODE`
  e com `X-Demo-Key`, como o `/demo/reset`), que sobe a versão e põe um resumo de mudança. Serve
  para o quickstart da US3.

## R3. No app: a etapa de aceite no `PostLoginRouter` (005 research R8)

- **Decision**: a 021-A acrescenta a etapa `TermsStep` na fila do `PostLoginRouter` da 005, **antes**
  do endereço (014-A) e da Home (FR-003 da 005 e US1 cenário 5 da 021). Ela abre a cena nova
  `terms_acceptance` quando `user.termsAccepted == false`:
  - primeiro acesso Google/Apple: título "Antes de começar", caixa de aceite, links;
  - versão nova: "Atualizamos nossos termos", o resumo das mudanças, "Aceitar e continuar" e
    "Agora não" (chama o logout da 005, que também esquece o aparelho, e volta ao login).
- `403 terms_acceptance_required` no meio do uso: o catálogo da 004 abre a mesma cena por cima,
  como a sessão expirada da 005; aceitou → a tela de baixo recarrega.
- Cadastro (005): caixa "Li e concordo com os **Termos de Uso** e a **Política de Privacidade**",
  desmarcada, com os dois nomes tocáveis; sem ela, "Criar conta" desativado com a dica "Aceite os
  termos para continuar." Os textos abrem na cena `legal_document` (leitura) por cima; ao voltar,
  os dados digitados continuam (a ViewModel do cadastro não é recriada).
- Rodapé "Projeto de estudo, sem fim comercial · Créditos" no login e na boas-vindas: componente
  `StudyFooter` no DS (texto + link), que abre `legal_document` com os Créditos sem login.

## R4. Créditos (FR-008, decisão do dono)

- Agradecimentos **ao professor Malfate** (disciplina Mobile II), **aos autores do arquivo Figma
  original** *Coffee Shop Mobile App Design* (Figma Community, ponto de partida visual; o padrão do
  app é a prévia 04, constitution 2.0.0) e **ao dono
  do repositório no GitHub** (`VictorXavierSL`).
- Aviso: o sistema **não tem fim financeiro nem comercial** e serve **apenas como ferramenta de
  estudo**; pagamentos, Pix, cartões, e-mails e nota fiscal são simulados e nada é cobrado.
- Pacotes de terceiros com licença: os da onda 1 e 2 (`http`, `shelf`, `shelf_router`, `postgres`,
  `bcrypt`, `crypto`, `yaml`, `image_picker`, `flutter_secure_storage`, a fonte Sora — SIL OFL) e o
  serviço de CEP da 014-A. Mapa (008) e sons (012) entram na onda deles, com nova versão dos
  Créditos (créditos não pedem novo aceite: só Termos e Política).

## R5. Portão de segurança de texto (constitution 1.5.0, FR-014)

| Campo / texto | Onde | Proteção |
|---|---|---|
| `acceptedTerms.termsVersion` / `privacyVersion` | cadastro, aceite | formato `^\d{1,3}\.\d{1,3}$`, comparado com a vigente |
| `type` em `/legal/{type}` | rota pública | lista fechada (`terms`, `privacy`, `credits`), senão `404` |
| corpo dos documentos | exibição | texto puro; só `## ` e `- ` têm efeito; nada de HTML/links interpretados |
| resumo de mudanças (publicação de demonstração) | `/demo/legal/{type}/publish` | 1–500 caracteres, sem controle; exige `X-Demo-Key` |

- Testes maliciosos (esteira 009): documento com `<script>`, `<a href>` e `javascript:` aparece
  como texto; versão `1.0'; DROP TABLE` → `422`; `type=../../etc` → `404`.
- A senha e o "EXCLUIR" da confirmação (também da FR-014) são da **021-B** (onda 6).

## R6. Portão de acesso (constitution 1.6.0)

| Rota | Quem |
|---|---|
| `GET /legal`, `GET /legal/{type}` | público |
| `POST /me/legal-acceptance` | sessão válida (a própria conta) |
| demais rotas autenticadas | sessão válida **e** aceite vigente (senão `403 terms_acceptance_required`) |
| `POST /demo/legal/{type}/publish` | só `DEMO_MODE` + `X-Demo-Key` |

## R7. Contrato

- **Decision**: as rotas e códigos da 021-A entram na **mesma fatia 1.1.0** da onda 2 (a 1.1.0
  ainda não foi publicada; a onda 2 é uma fatia só, regra 2). Códigos novos: `terms_outdated`,
  `terms_acceptance_required`. Detalhe em [contracts/legal-1.1.0.md](contracts/legal-1.1.0.md).
