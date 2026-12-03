# Implementation Plan: Autenticação e Criação de Conta (onda 2)

**Branch**: `dev` (diretório `specs/005-autenticacao-contas`) | **Date**: 2026-12-02 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/005-autenticacao-contas/spec.md`

**Escopo**: a 005 inteira, primeira spec da **onda 2** (005 → 021-A → 014-A). Estende a onda 1
(contrato 1.0.0, servidor `server/`, `HttpApiClient`, inter telas da 004, bloqueio de login). As
notas cruzadas da 005 ficam com as specs donas (regra 3 do `ONDAS.md`): aceite dos termos e
rodapé → **021-A**; endereço obrigatório no primeiro login (FR-016) → **014-A**; cupom de
boas-vindas → 022 (onda 4); papéis ADM/entregador e inter telas de análise/bloqueio → 024, 026,
028 e 030 (onda 7). A 005 deixa o ponto de encaixe pronto (`PostLoginRouter`, research R8).

**Parada obrigatória**: depois de `/speckit-tasks` e `/speckit-analyze`, pedir aprovação antes
de qualquer `/speckit-implement` (decisão de 2026-12-02, ponto 44 da linha do tempo).

## Summary

Login por **e-mail ou nome de usuário**, criação de conta com confirmação de e-mail simulada e
foto opcional (galeria ou câmera), **Google/Apple simulados** atrás de um ponto de extensão,
**tela de boas-vindas** com a conta lembrada, **tela de senha** para sessão vencida e
**recuperação de senha** com código e caixa de entrada de demonstração. Decisões do dono nesta
sessão: a conta lembrada usa **cookie `HttpOnly`** na web e o **cofre do sistema** no celular
(research R1); entra o **limite por IP** de 20 falhas em 15 min (R2). O contrato sobe para
**1.1.0** (MINOR) antes do simulador, do servidor e do app.

## Technical Context

**Language/Version**: Dart ≥ 3.6 / Flutter ≥ 3.27 (máquina atual: Flutter 3.50.1, Dart 3.14.0).

**Primary Dependencies**: as da onda 1 (`http`, `shelf`, `shelf_router`, `postgres`, `bcrypt`,
  Versões instaladas (T001, 2026-12-02): `image_picker` 1.2.4 e `flutter_secure_storage` 9.2.4.
`crypto`, `yaml`). **Novas no app**: `image_picker` (foto, galeria/câmera, equipe do Flutter,
BSD-3) e `flutter_secure_storage` (lembrete no celular nativo, BSD-3) — exceções ao princípio X
registradas na constitution **2.1.0** (ver Constitution Check). Nenhuma nova no servidor.

**Storage**: Postgres local; migração `002_auth.sql` ([data-model.md](data-model.md)). No app: token
de acesso só em memória; lembrete em cookie `HttpOnly` (web) ou no cofre do sistema (nativo).

**Testing**: bateria de contrato 1.1.0 em `packages/api_contract` rodando contra o simulador
(`packages/core`) e o servidor (`server/`); testes de integração do servidor com Postgres
(bloqueio por conta e por IP, giro do lembrete, recuperação, foto); testes das ViewModels e dos
fluxos no app (`test/flows/`), como o teste de fluxo da onda 1; textos maliciosos (R10).

**Target Platform**: web (Chrome e celular pelo link, como hoje) e Android/iOS (sem mudança de
regra; o cofre só existe no nativo).

**Project Type**: app móvel/web Flutter + servidor de demonstração (Mobile + API).

**Performance Goals**: login e cadastro respondem em < 1 s no servidor local (o bcrypt domina);
boas-vindas → Home em 1 toque (SC-006); cadastro completo em < 2 min (SC-001).

**Constraints**: respostas iguais para conta que existe e que não existe (login e recuperação,
±100 ms); nada de segredo legível por script na web; sem administrador na máquina; o loading
segue a 004 (300/600 ms).

**Scale/Scope**: 4 cenas novas (`welcome`, `password`, `register`, `password_recovery`), o login
estendido, a Launch alterada; 12 rotas novas ou alteradas; 6 tabelas novas; 4 componentes novos no
DS (`Avatar`, `ProviderButton`, `PasswordRules`, `CodeInput`).

## Constitution Check

*GATE: checado antes da pesquisa e de novo depois do desenho.*

| Princípio | Situação |
|---|---|
| I. Camadas | ✅ Regras no servidor; `core` com modelos, repositórios e o `RememberVault`; o DS só desenha; as cenas não falam com HTTP. |
| II. Cenas MVVM | ✅ Cada cena nova com View, ViewModel, Coordinator, Server e Factory; navegação só pelo Coordinator; `PostLoginRouter` no `lib/app/`. |
| III. DS fiel à prévia 04 (2.0.0) | ✅ Login e criar conta seguem o grupo 1 da prévia 04; boas-vindas, senha e recuperação usam os mesmos tokens (`context.colors`/`sceneColors`) e componentes; componentes novos sem cor fixa. |
| IV. Componentes = VM + Factory + Component | ✅ `Avatar`, `ProviderButton`, `PasswordRules`, `CodeInput` com os três arquivos, exportados e no Sample App. |
| V. Servidor mock como única fonte | ✅ Contas, lembrete, códigos e caixa de demonstração vêm do servidor; o simulador em memória só nos testes. |
| VI. Contrato primeiro | ✅ 1.1.0 ([contracts/auth-1.1.0.md](contracts/auth-1.1.0.md)) e bateria antes do simulador, do servidor e do app. |
| VII. Simulações documentadas e substituíveis | ✅ `EmailConfirmer` (aprova sempre), `ExternalIdentityProvider` (Google/Apple), `Mailer` (caixa de demonstração), escolhidos por configuração e descritos em `docs/SIMULACOES.md` com como ligar o real. |
| VIII. Segurança de mercado | ✅ bcrypt, mensagens genéricas, bloqueio por conta **e por IP**, cookie `HttpOnly`/`SameSite=Strict`, giro do lembrete e detecção de reuso, revogação ao trocar a senha, código de uso único, upload pelos bytes. Portão de texto (1.5.0): research R10. Portão de acesso (1.6.0): research R11. |
| IX. Testabilidade por interfaces | ✅ `RememberVault`, `Mailer`, `ExternalIdentityProvider`, `EmailConfirmer` e o relógio injetável no servidor; fakes nos testes do app. |
| X. Dependências mínimas | ⚠️ **Duas exceções**: `image_picker` (foto, decisão do dono em 2026-11-27, FR-014) e `flutter_secure_storage` (decisão do dono nesta sessão, opção "Cookie protegido", que previa o pacote no celular). Ambas oficiais/populares, gratuitas, BSD-3. Registradas na **constitution 2.1.0** (MINOR), como as exceções 1.2.0–1.7.1. O redimensionamento usa o próprio `image_picker`; o servidor não ganha pacote. |
| Moeda / Palmas / dados de demonstração | ✅ Contas novas de demonstração (Bia Google, Caio Apple) listadas no README. |
| README prevalece | ✅ Divergência conhecida e aprovada (clarificação da 005): a Launch deixa de ir "direto para a Home" e passa pela boas-vindas; o README muda na entrega (tasks). |

**Resultado**: aprovado, com a emenda 2.1.0 do princípio X (justificada acima, sem alternativa
mais simples: sem `image_picker` não há câmera nem galeria na web e no celular; sem o cofre, o
celular teria de guardar o lembrete em arquivo legível).

## Project Structure

### Documentation (this feature)

```text
specs/005-autenticacao-contas/
├── spec.md
├── plan.md              # este arquivo
├── research.md          # R1–R13 (decisões D-A e D-B do dono)
├── data-model.md        # migração 002_auth, seed, modelos do app
├── quickstart.md        # 11 cenários na tela + comandos de teste
├── contracts/
│   └── auth-1.1.0.md    # fatia do contrato (vira YAML no openapi.yaml)
└── tasks.md             # /speckit-tasks
```

### Source Code (repository root)

```text
packages/api_contract/
├── openapi.yaml                       # 1.1.0: rotas e códigos novos
└── lib/src/contract_suite.dart        # casos novos (regras 1–8 do contrato)

packages/core/lib/src/
├── api/mock_api_client.dart           # simulador alinhado à 1.1.0
├── api/http_api_client.dart           # web: BrowserClient com withCredentials
├── models/                            # RememberedAccount, AuthResult, User (+provider)
├── repositories/repositories.dart     # AuthRepository: login por identificador, register,
│                                      # external, remembered, resume, forgot, reset, avatar
└── session/remember_vault.dart        # RememberVault + CookieVault (web)

packages/design_system/lib/src/components/
├── avatar/  provider_button/  password_rules/  code_input/

server/
├── migrations/002_auth.sql
├── lib/src/auth/
│   ├── auth_routes.dart               # login por identificador, register, logout que esquece
│   ├── remember_service.dart          # lembrete: criar, girar, detectar reuso, cookie
│   ├── rate_limiter.dart              # por conta (onda 1) + por IP
│   ├── external_identity.dart         # ExternalIdentityProvider + SimulatedProvider
│   ├── password_recovery.dart         # forgot/reset, códigos
│   ├── email_confirmer.dart           # AutoApproveConfirmer
│   └── mailer.dart                    # Mailer, DemoInboxMailer, SmtpMailer (esqueleto)
├── lib/src/avatars/avatar_routes.dart
├── lib/src/demo/demo_routes.dart      # + GET /demo/inbox
├── lib/src/http/cors.dart             # + Allow-Credentials
└── lib/src/seed/seed_base.dart        # + Bia Google, Caio Apple

lib/
├── app/post_login_router.dart         # fila de etapas (021-A e 014-A encaixam aqui)
├── app/secure_storage_vault.dart      # RememberVault nativo (flutter_secure_storage)
├── app/session_expired.dart           # tela de senha por cima, em vez do login completo
└── scenes/
    ├── launch/        # remembered → boas-vindas | Onboarding
    ├── login/         # "E-mail ou usuário", Google/Apple, criar conta, esqueci a senha
    ├── welcome/       # nova
    ├── password/      # nova
    ├── register/      # nova
    └── password_recovery/  # nova

docs/  API.md, API_CHANGELOG.md (1.1.0), SIMULACOES.md, ARQUITETURA.md (PostLoginRouter)
README.md  contas de demonstração, Launch → boas-vindas, rotas novas, variáveis do .env
```

**Structure Decision**: a mesma da onda 1 (app + `packages/*` + `server/`), sem pacote novo.

## Configuração nova do servidor (`.env.example`)

| Variável | Padrão | Para quê |
|---|---|---|
| `MAILER` | `demo` | `demo` (caixa + terminal) ou `smtp` (real, esqueleto) |
| `EXTERNAL_AUTH` | `simulated` | `simulated` ou `real` (Google/Apple) |
| `SESSION_TTL_SECONDS` | `86400` | validade da sessão (encurtável para testar a tela de senha) |
| `REMEMBER_TTL_DAYS` | `30` | validade do lembrete do aparelho |
| `COOKIE_SECURE` | `false` | `true` quando servido por `https` |

## Ordem de implementação (para o `/speckit-tasks`)

1. Constitution 2.1.0 (exceções do princípio X) e contrato 1.1.0 + bateria (falhando).
2. Simulador (`MockApiClient`) passando a bateria.
3. Servidor: migração, limitador por IP, identificador, cadastro, lembrete/cookie/CORS, externo,
   recuperação + caixa, foto; bateria + integração com Postgres.
4. `core`: repositórios, `RememberVault`, `HttpApiClient` com credenciais.
5. DS: 4 componentes + Sample App.
6. App: `PostLoginRouter`, Launch, boas-vindas, senha, login estendido, cadastro, recuperação,
   Google/Apple, sessão expirada por cima; testes das ViewModels e de fluxo.
7. Docs e README; linha do tempo.

## Complexity Tracking

| Violação | Por que é necessária | Alternativa mais simples rejeitada porque |
|---|---|---|
| `image_picker` (princípio X) | FR-014 exige galeria **e** câmera, em web e celular | escrever o acesso à câmera à mão em cada plataforma seria mais código e menos seguro |
| `flutter_secure_storage` (princípio X) | D-A: lembrete fora do alcance de outros apps no celular | arquivo/`shared_preferences` deixa o lembrete legível; só memória perde o "Entrar com 1 toque" |
| Dois jeitos de levar o lembrete (cookie na web, corpo no nativo) | o navegador não tem cofre; o nativo não usa cookies | um jeito só obrigaria `localStorage` na web ou cookies no nativo |
