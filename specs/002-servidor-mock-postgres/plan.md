# Implementation Plan: Servidor Mock Separado com Banco — parte BASE (onda 1)

**Branch**: `dev` (diretório `specs/002-servidor-mock-postgres`) | **Date**: 2026-12-02 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/002-servidor-mock-postgres/spec.md`

**Escopo deste plano**: só a **002 base** (`specs/ONDAS.md`, "Partes"): banco, seed base,
instruções para rodar, restauração, detecção de fora do ar e o app falando com o servidor por
HTTP. Os trechos (016)…(030) da FR-012 entram nos planos das suas ondas, que **estendem** este.
Depende da **001 base** (contrato 1.0.0 e `packages/api_contract`).

**Parada obrigatória**: depois de `/speckit-tasks` e `/speckit-analyze`, pedir aprovação antes
de qualquer `/speckit-implement`.

## Summary

Criar o servidor de demonstração **separado do app** em `server/` (Dart + shelf + Postgres),
que atende as 13 rotas do contrato 1.0.0 com dados persistentes, seed de Palmas-TO em R$,
senhas com bcrypt, sessões com validade, comandos de migrar/restaurar e mensagens claras quando o
banco falta. No app, um `HttpApiClient` (pacote `http`) substitui o simulador em
`app_dependencies.dart`, com endereço configurável por plataforma, e o `core` passa a
distinguir "servidor fora do ar" de erro de negócio, com "Tentar novamente". O simulador em
memória continua só para testes. Postgres roda **portátil, sem administrador**; Docker é só
sugestão.

## Technical Context

**Language/Version**: Dart ≥ 3.6 (servidor, Dart puro); Flutter ≥ 3.27 (app e `core`)

**Primary Dependencies**: servidor — `shelf`, `shelf_router`, `postgres` 3.x, `bcrypt`,
`crypto`; dev: `test`, `lints`, `api_contract` (path). App/`core` — `http` (exceção 1.7.1).

**Storage**: PostgreSQL 16+ local (portátil ou instalado); migrações SQL versionadas em
`server/migrations/`.

**Testing**: `dart test` em `server/` (unidade sem banco; integração/contrato com banco
`coffee_test`, pulados sem Postgres); `flutter test` no app e no `core` (sem servidor).

**Target Platform**: servidor em Windows/macOS/Linux; app em Android (emulador `10.0.2.2`), iOS
(simulador) e web (Chrome).

**Project Type**: app móvel + API (monorepo).

**Performance Goals**: respostas da base em < 200 ms locais; restauração < 1 min (SC-004);
aviso de fora do ar ≤ 10 s após a ação (SC-005).

**Constraints**: sem administrador nesta máquina (ferramentas portáteis na pasta do usuário);
sem Docker obrigatório; dependências só as do princípio X; segredos fora do git.

**Scale/Scope**: 1 usuário de demonstração, 3 categorias, 7 produtos, 1 promoção, 2 pedidos de
histórico; 13 rotas; 1 migração.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.* — constitution 1.7.1

| Princípio | Situação | Como |
|---|---|---|
| I Camadas | ✅ | `server/` é Dart puro, fora do app, sem Flutter nem Design System; o app só ganha `HttpApiClient` no `core` e a troca no composition root. |
| II Cenas MVVM | ✅ | Cenas mantêm os 5 papéis; ViewModels só passam a guardar "última ação" para o "Tentar novamente" e usam a classificação do `core`. |
| III/IV Design System | ✅ | Nenhum componente novo (a inter tela de fora do ar é da 003/004). |
| V Servidor única fonte | ✅ | Todos os dados vêm do servidor; preços, totais e status calculados lá; simulador só em testes; instruções no README. |
| VI Contrato primeiro | ✅ | Segue a 1.0.0 da 001, que vem antes nas tarefas; `GET` não altera; troca do `ApiClient` só em `app_dependencies.dart`. |
| VII Simulações | ✅ | `demo/*` documentadas em `docs/SIMULACOES.md` (criado pela 001). |
| VIII Segurança | ✅ | bcrypt; token aleatório com hash e validade; segredos em `.env` fora do git com `.env.example`; mensagem genérica no login. Portões abaixo. |
| IX Testabilidade | ✅ | Testes do servidor + mesma bateria de contrato; ViewModels testadas com fakes; app testa sem servidor. |
| X Dependências | ✅ com exceção registrada | Servidor: só HTTP, Postgres, hash (permitidos). App: `http` (emenda 1.7.1). |
| Restrições (Postgres local, R$, Palmas-TO, P/M/G) | ✅ | Postgres portátil/instalado e Docker opcional (1.7.1); seed em R$ de Palmas-TO, loja na Praça dos Girassóis. |
| Login e-mail **ou** usuário | ⏳ onda 2 | `username` já existe na tabela e no seed (`ana`); a rota passa a aceitá-lo na 005. |
| 002 FR-003 (avaliações no seed) | ⏳ ondas 3 e 5 | A base guarda `rating` e `review_count` no produto (como o contrato atual); as avaliações de demonstração entram com a 006 (onda 3) e ligadas a pedidos com a 019 (onda 5) — regra 3 das ondas. |
| VIII limite de tentativas | ✅ | Na base (decisão do dono): 5 erros → 15 min, `429 account_locked` (research S6), contado pelo e-mail digitado em `login_attempts`, exista a conta ou não (research S11). |
| Lições de sistemas semelhantes | ✅ | Research S11 (fontes na 001 R11): pedido idempotente em `idempotency_keys`, travas de linha no `advance`, `statement_timeout` 5 s, banco caindo → `503`, Postgres portátil com UTF-8 e log. |

**Portão de segurança de texto (1.5.0)**: ✅ — os campos e regras são os da 001
([research R8](../001-contrato-api/research.md#r8-segurança-de-texto-portão-150--campos-da-base)),
aplicados por uma validação central no servidor **antes** do banco. Proteções: consultas só com
`Sql.named` e parâmetros (busca `ILIKE … ESCAPE` com `%`/`_`/`\` escapados), corpo ≤ 64 KB,
saída só JSON, `errorBoundary` sem detalhes internos, logs sem corpo/senha/token e com `\r`/`\n`
neutralizados. Textos vindos de fora além do cliente: nenhum na base (CEP e mapa chegam nas
ondas 2 e 5). Testes maliciosos: a bateria de contrato da 001 contra o servidor + testes de
unidade da validação e um teste que confirma que `' OR '1'='1` no login e na busca não muda o
resultado.

**Portão de acesso (1.6.0)**: ✅ — rotas restritas da base, exigência, registro e testes
negados conforme a [001 research R9](../001-contrato-api/research.md#r9-portão-de-acesso-160--rotas-restritas-da-base).
No servidor: middleware `auth` em toda rota não pública; dono conferido no SQL
(`WHERE id = @id AND user_id = @user`); tentativas negadas registradas no log (rota, data/hora,
motivo, sem token). Papéis de ADM/entregador: onda 7.

**Re-check depois do design (Phase 1)**: ✅ sem violações novas.

## Project Structure

### Documentation (this feature)

```text
specs/002-servidor-mock-postgres/
├── plan.md
├── research.md                 # S1–S10
├── data-model.md               # tabelas, regras de negócio e seed base
├── quickstart.md               # 8 cenários
├── contracts/
│   └── cli-e-configuracao.md   # comandos, variáveis de ambiente, --dart-define do app
└── tasks.md                    # /speckit-tasks
```

### Source Code (repository root)

```text
server/                               # NOVO — Dart puro
├── pubspec.yaml
├── analysis_options.yaml
├── .env.example                      # versionado; .env fica fora do git
├── docker-compose.yml                # OPCIONAL (sugestão)
├── bin/
│   ├── server.dart                   # migra, seed se vazio, sobe HTTP
│   ├── migrate.dart
│   └── reset.dart
├── migrations/
│   └── 001_base.sql
├── tool/
│   ├── pg_local.ps1                  # Postgres portátil (Windows, sem admin)
│   └── pg_local.sh
├── lib/
│   ├── server.dart                   # buildHandler(Config, Database)
│   └── src/
│       ├── config.dart               # env + carregador simples de .env
│       ├── db/database.dart          # pool, migrações, transações
│       ├── http/                     # middlewares: request_log, error_boundary, cors,
│       │                             #   contract_version, body_limit, json_only, auth
│       ├── http/responses.dart       # envelope de erro e JSON
│       ├── validation/validator.dart # regras da 001 R8
│       ├── auth/                     # password_hasher.dart, session_service.dart
│       ├── catalog/catalog_routes.dart
│       ├── orders/                   # pricing.dart (centavos), order_routes.dart, order_status.dart
│       ├── demo/demo_routes.dart     # advance, reset
│       ├── health/health_routes.dart
│       └── seed/seed_base.dart
└── test/
    ├── unit/                         # validação, preço, status, config (sem banco)
    ├── integration/                  # persistência, reset, banco fora (pulados sem Postgres)
    └── contract/server_contract_test.dart   # bateria da 001 contra o handler

packages/core/lib/src/api/
├── http_api_client.dart              # NOVO
└── api_client.dart                   # isServerDown / isBusiness; ApiException.timeout

lib/app/
├── api_config.dart                   # NOVO — API_BASE_URL e USE_MOCK_API por plataforma
└── app_dependencies.dart             # troca MockApiClient → HttpApiClient

lib/scenes/*/..._view_model.dart      # "Servidor fora do ar" + "Tentar novamente" (última ação)
README.md                             # seção "Servidor de demonstração" (Postgres portátil, Docker opcional)
```

**Structure Decision**: servidor em `server/` na raiz como pacote Dart puro independente; o app
continua no monorepo atual e só ganha o cliente HTTP no `core` e a configuração em `lib/app/`.

## Complexity Tracking

| Violation | Why Needed | Simpler Alternative Rejected Because |
|---|---|---|
| Scripts `tool/pg_local.ps1`/`.sh` | Rodar o Postgres portátil sem administrador com um comando | Passos manuais de `initdb`/`pg_ctl` no README são fáceis de errar e não cumprem o SC-001 (15 min). |
| Carregador próprio de `.env` | Facilitar variáveis no Windows sem pacote | Pacote `dotenv` seria dependência fora do princípio X. |
| `docker-compose.yml` opcional | Sugestão pedida pelo dono | Não é usado pelo README principal nem pelos testes; pode ser removido sem efeito. |
| Pacote `crypto` no servidor | SHA-256 do token de sessão (o banco nunca guarda o token puro) | O princípio X cita "hash de senha"; o hash do token é a mesma categoria de proteção. Guardar o token puro deixaria sessões expostas num vazamento do banco. |
