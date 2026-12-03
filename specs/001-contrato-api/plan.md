# Implementation Plan: Contrato da API Evidente e Único — parte BASE (onda 1)

**Branch**: `dev` (diretório `specs/001-contrato-api`) | **Date**: 2026-12-02 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/001-contrato-api/spec.md`

**Escopo deste plano**: só a **001 base** (`specs/ONDAS.md`, "Partes"): convenções, formato de
erro, autenticação das rotas e versão do contrato, mais o que a **002 base** precisa do contrato
(saúde do servidor, avanço explícito de demonstração, restauração). As rotas das ondas 2–8 da
FR-005 entram em fatias, cada uma no plano da sua onda, que **estende** este (regra 4).

**Parada obrigatória**: depois de `/speckit-tasks` e `/speckit-analyze`, pedir aprovação antes
de qualquer `/speckit-implement` (skill `/ondas-specs`, decisão de 2026-12-02).

## Summary

Transformar o contrato atual (10 rotas em `docs/API.md`, sem versão) em um contrato **único,
versionado e verificável**: OpenAPI 3.0.3 num pacote Dart puro (`packages/api_contract`), com
um validador que roda a mesma bateria contra o simulador em memória e contra o servidor real; a
seção "Contrato da API" no README; o histórico em `docs/API_CHANGELOG.md`. A versão **1.0.0**
traz o prefixo `/v1`, valores em **R$**, envelope de erro com `details`, token com validade,
`GET /health`, `POST /demo/orders/{id}/advance` (no lugar do avanço escondido no `GET`) e
`POST /demo/reset`. O `MockApiClient` é alinhado ao contrato (e perde os bugs achados na revisão
do back end).

## Technical Context

**Language/Version**: Dart ≥ 3.6 (Flutter ≥ 3.27 no app e no `core`; Dart puro no
`api_contract` e no servidor)

**Primary Dependencies**: contrato em OpenAPI 3.0.3 (YAML). `api_contract`: `yaml` (leitura do
contrato) e `test`. `core`: `http` (oficial do Dart, exceção 1.7.1) para o `HttpApiClient` da
002 base; `api_contract` só como `dev_dependency`. Servidor (002 base): `shelf`, `shelf_router`,
`postgres`, `bcrypt`, `crypto`.

**Storage**: N/A nesta spec (o banco é da 002 base; o contrato só define os formatos).

**Testing**: `flutter test` em `packages/core` (contrato contra o simulador; contra o servidor
quando `CONTRACT_BASE_URL` existe); `dart test` em `packages/api_contract` (validador) e em
`server/` (002 base).

**Target Platform**: app em Android, iOS e web; servidor local Windows/macOS/Linux.

**Project Type**: app móvel + API (monorepo).

**Performance Goals**: verificação de contrato completa em menos de 30 s contra o simulador.

**Constraints**: máquina sem administrador — ferramentas em versão portátil na pasta do usuário;
Docker opcional (constitution 1.7.1); nada de pacote fora do princípio X.

**Scale/Scope**: 13 rotas na 1.0.0 (10 atuais + `health`, `demo/orders/{id}/advance`,
`demo/reset`); 20 códigos de erro do servidor (inclui `idempotency_key_reused`, research R11) e 2 do app (`network_error`, `timeout`).

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.* — constitution 1.7.1

| Princípio | Situação | Como |
|---|---|---|
| I Camadas | ✅ | `api_contract` é Dart puro e não conhece app nem Flutter; o servidor não depende do `core` (Flutter) — por isso o validador fica num pacote próprio. Dependência só como `dev_dependency`. |
| II Cenas MVVM | ✅ N/A | Nenhuma cena muda nesta spec. |
| III/IV Design System | ✅ N/A | — |
| V Servidor única fonte | ✅ | Contrato define tudo que o servidor da 002 entrega; o simulador fica só para testes e segue o mesmo contrato (FR-009). Totais calculados no servidor. |
| VI Contrato primeiro | ✅ | Esta spec é o "primeiro"; `GET` não altera estado (avanço vira `POST /demo/...`); envelope único mantido; token só pelo `AuthorizedApiClient`. |
| VII Simulações | ✅ | Rotas `demo/*` marcadas `x-simulated` e "Simulado", com link para `docs/SIMULACOES.md` (FR-006). |
| VIII Segurança | ✅ | Ver portões abaixo; senha com hash e token com validade ficam no contrato (`expiresAt`) e na 002. |
| IX Testabilidade | ✅ | Mesma bateria contra simulador e servidor; testes de contrato atualizados. |
| X Dependências | ✅ com exceção registrada | `http` no app: exceção da **emenda 1.7.1** (aprovada). `yaml` só em teste. |
| Restrições (R$, Palmas, P/M/G) | ✅ | Dinheiro em R$ (número, 2 casas — decisão do dono); exemplos em Palmas-TO; `S/M/L` exibidos P/M/G. |
| Login por e-mail **ou** usuário | ⏳ onda 2 | A base mantém o login por e-mail (rota atual); o campo `username` já vem no `User`. O login por usuário é da 005 (onda 2) e estende esta rota. |
| Docker | ✅ | Opcional (emenda 1.7.1). |
| VIII limite de tentativas | ✅ | Trazido para a base por decisão do dono (2026-12-02): 5 erros seguidos → `429 account_locked` por 15 min (research R6), igual à 005 FR-011; contado pelo e-mail digitado, exista a conta ou não, com bcrypt falso (research R11 L2). |
| Lições de sistemas semelhantes (FR-016) | ✅ | Pesquisa em research R11 (L1–L7, com fontes): pedido idempotente por `Idempotency-Key`, bloqueio sem revelar contas, token só em memória, retry espaçado com variação, travas de linha, respostas tardias descartadas. |

**Portão de segurança de texto (1.5.0)**: ✅ — lista completa de campos, regras e testes
maliciosos em [research.md, R8](research.md#r8-segurança-de-texto-portão-150--campos-da-base):
`email`, `password`, `q`, `categoryId`, ids de caminho, `deliveryType`, `paymentMethod`,
`items[]`, `address.title`, `address.line`, `Authorization`, `X-Demo-Key`. Corpo até 64 KB,
consultas parametrizadas (busca com `%`/`_` escapados), saída só JSON, logs sem segredos.

**Portão de acesso (1.6.0)**: ✅ — rotas restritas, exigência, registro e testes de acesso
negado em [research.md, R9](research.md#r9-portão-de-acesso-160--rotas-restritas-da-base). Rotas
de ADM e registro de ações só de acréscimo: onda 7.

**Re-check depois do design (Phase 1)**: ✅ sem violações novas. O `data-model.md` e o
`openapi.yaml` seguem as decisões acima.

## Project Structure

### Documentation (this feature)

```text
specs/001-contrato-api/
├── plan.md              # este arquivo
├── research.md          # Phase 0 (R1–R10)
├── data-model.md        # Phase 1 — entidades do contrato e dados de demonstração propostos
├── quickstart.md        # Phase 1 — cenários de validação
├── contracts/
│   └── openapi.yaml     # Phase 1 — rascunho do contrato 1.0.0 (vai para packages/api_contract)
└── tasks.md             # /speckit-tasks (ainda não criado)
```

### Source Code (repository root)

```text
README.md                         # nova seção "Contrato da API" (antes de "Como rodar")
docs/
├── API.md                        # referência legível, reescrita para 1.0.0 (/v1, R$, novas rotas)
├── API_CHANGELOG.md              # novo: histórico de versões do contrato
└── SIMULACOES.md                 # novo: rotas demo/* (o que, onde, como remover)

packages/
├── api_contract/                 # NOVO — Dart puro, sem Flutter
│   ├── pubspec.yaml              # deps: yaml; dev: test
│   ├── openapi.yaml              # contrato 1.0.0 (fonte única legível por máquina)
│   ├── lib/
│   │   ├── api_contract.dart
│   │   └── src/
│   │       ├── contract.dart         # carrega o openapi.yaml, acha rota + resposta
│   │       └── response_validator.dart # confere status, tipos, required, enum, nullable, date-time
│   └── test/
│       └── response_validator_test.dart
└── core/
    ├── pubspec.yaml              # + http; dev: api_contract (path)
    ├── lib/src/api/
    │   ├── api_client.dart       # ApiException: details; só falha de rede vira network_error
    │   ├── mock_api_client.dart  # alinhado à 1.0.0 (sem avanço no GET, R$, validação, demo/*)
    │   └── mock_database.dart    # dados de demonstração de Palmas-TO em R$
    └── test/
        ├── mock_api_client_test.dart   # atualizado
        └── contract/
            ├── api_client_caller.dart  # adaptador; a bateria única fica em packages/api_contract/lib/src/contract_suite.dart (movida na 002)
            ├── mock_contract_test.dart # roda contra o MockApiClient
            └── server_contract_test.dart # roda contra CONTRACT_BASE_URL (pulado sem ela)
```

O `HttpApiClient`, o servidor (`server/`), o banco, o seed e a troca no
`lib/app/app_dependencies.dart` são da **002 base** (próximo plano), que usa este contrato.

**Structure Decision**: monorepo atual com um pacote novo `packages/api_contract` (Dart puro),
porque o validador é usado por um pacote Flutter (`core`) e por um pacote Dart puro (`server`),
e o princípio I proíbe o servidor de depender de Flutter.

## Complexity Tracking

| Violation | Why Needed | Simpler Alternative Rejected Because |
|---|---|---|
| Pacote novo `packages/api_contract` | Um único validador e um único `openapi.yaml` para o `core` (Flutter) e o servidor (Dart puro) | Pôr no `core` faria o servidor depender de Flutter (princípio I); duplicar o validador deixaria os dois lados divergirem (o que a FR-009 quer evitar). |
| Dependência `yaml` (só teste) | Ler o OpenAPI na verificação automática (FR-003, FR-009) | Contrato só em Markdown não é verificável; converter para JSON à mão cria duas fontes. |
| Dependência `http` no `core` | `HttpApiClient` em Android, iOS e web (princípio V, 002 FR-007) | `dart:io` não roda na web. Exceção aprovada na emenda 1.7.1. |

## Requisito da onda 1 → rota (T025, conferido no implement)

| Requisito | Rota do contrato 1.0.0 |
|---|---|
| 001 FR-004 — as 10 rotas atuais e o envelope de erro | `POST /auth/login`, `POST /auth/logout`, `GET /me`, `GET /categories`, `GET /products`, `GET /products/{id}`, `GET /promotions`, `POST /orders/quote`, `POST /orders`, `GET /orders/{id}` |
| 002 FR-004 — restaurar o banco ao estado de demonstração | `POST /demo/reset` (Simulado; também pela linha de comando) |
| 002 FR-005 — responder todas as rotas documentadas | as 13 rotas |
| 002 FR-012 — leitura não altera dados; avanço explícito do pedido | `GET /orders/{id}` sem efeito + `POST /demo/orders/{id}/advance` (Simulado) |
| 002 aviso de fora do ar (US3) e volta da rede (004) | `GET /health` |
| 001 FR-016 — pedido sem duplicar (research R11 L1) | `POST /orders` com `Idempotency-Key` |

Resultado: **100%** dos requisitos de dados da onda 1 têm rota. As rotas `demo/*` têm
`x-simulated: true`, "Simulado" no `summary` e link para `docs/SIMULACOES.md` (conferido pelo
teste `rotas simuladas têm x-simulated` em `packages/api_contract/test`).

## Decisões pendentes para o dono (antes do implement)

- **Preços em R$ e taxa de entrega de demonstração** propostos em
  [data-model.md](data-model.md#dados-de-demonstração-exemplos-do-contrato-e-seed-base-da-002):
  confirmar ou ajustar.
- **README**: as divergências da constitution (backend separado, R$, Palmas-TO, Docker opcional)
  serão escritas no README no implement da onda 1 (governança).
