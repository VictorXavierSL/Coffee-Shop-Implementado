# Implementation Plan: Tela de Usuário (Perfil) — onda 6

**Branch**: `dev` (diretório `specs/010-tela-usuario`) | **Date**: 2026-12-03 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/010-tela-usuario/spec.md`

**Escopo**: primeira spec da **onda 6** (Perfil). Ela cria a tela e a edição; as partes
**011-B** (Meus cartões), **014-C** (endereço pelo perfil), **021-B** (termos, baixar meus dados,
excluir conta) e **022-B** (Meus cupons) estendem os planos delas e entram como atalhos desta
tela. Contrato **1.5.0** (fatia da 010 primeiro; as outras partes acrescentam as suas).

**Parada obrigatória**: depois de `/speckit-tasks` e `/speckit-analyze` da onda, pedir aprovação.

## Summary

Nova cena `profile` (cinco papéis), aberta pela **foto do cliente no topo da Home** (decisão do
dono, 2026-12-03: a foto ou as iniciais ficam no lugar do botão Sair; tema e Sair passam para os
atalhos do perfil; a barra inferior continua com 5 abas). No centro, o componente novo do DS
`ProfileMug` (caneca vista de cima, a foto recortada em círculo na superfície do café, iniciais
sem foto, ilustração `profile_mug` em `docs/ASSETS.md`). Abaixo: nome, `@usuário`, e-mail (com o
provedor Google/Apple), endereço padrão e "Cliente desde mês/ano". Depois, o **histórico de
compras** (10 por vez, rolagem infinita com loading compacto, erro compacto só no histórico) e
os **atalhos** (Favoritos, Meus cartões, Meus cupons, Tema, Termos/privacidade/créditos, Sair;
"Sons do app" só na onda 8).

A edição é a cena `profile_edit`: nome e nome de usuário (um `PATCH /me`), foto (rotas da 005),
endereço (abre a `address_form` da 014, parte 014-C), e-mail (folha "Alterar e-mail" com a
confirmação simulada da 005) e senha (folha "Alterar senha" / "Criar senha" em conta
Google/Apple), que encerra as outras sessões. Sair com alterações não salvas pergunta se descarta.

## Technical Context

**Language/Version**: Dart ≥ 3.6 / Flutter ≥ 3.27 (app, core, DS); Dart + shelf + Postgres (servidor).

**Primary Dependencies**: nenhuma nova (`image_picker` já está no app desde a 005).

**Storage**: nenhuma tabela nova para o perfil; migração `017_profile.sql` só com o índice do
histórico (`orders (user_id, created_at DESC, id)`)
([data-model.md](data-model.md)).

**Testing**: bateria "perfil 1.5.0" (regras do [contrato](contracts/profile-1.5.0.md)) contra o
simulador (`MockApiClient`) e o servidor; ViewModels de `profile` e `profile_edit`; teste do
`ProfileMug` no DS. Maliciosos, acesso negado e ponta a ponta: onda 7 (ONDAS.md, regra 6), com a
lista de casos já escrita no plano (FR-014).

**Target Platform**: web e Android/iOS. **Project Type**: app Flutter + servidor de demonstração.

**Performance Goals**: perfil e primeira página do histórico em 1 chamada cada (SC-001 < 10 s).

**Constraints**: dados só do servidor (princípio V); nada de cartão além dos 4 últimos dígitos.

## Constitution Check

| Princípio | Situação |
|---|---|
| I–II | OK. Cenas `profile` e `profile_edit` com cinco papéis; o histórico usa o detalhamento da 016 (coordinator). |
| III–IV | OK. `ProfileMug`, `ProfileInfoRow`, `OrderHistoryTile` e `ShortcutRow` no DS (ViewModel + Factory + Component), fiéis à prévia 04 (grupo 6 · Conta), temas claro e escuro. |
| V | OK. Perfil, histórico e regras vêm do servidor; o app só ajuda a preencher. |
| VI | OK. Fatia 010 do **1.5.0** antes do código: `PATCH /me`, `PUT /me/email`, `PUT /me/password`, `GET /me/orders`. |
| VII | OK. Confirmação de e-mail simulada (mesma da 005), documentada em `docs/SIMULACOES.md`. |
| VIII | OK, **portão de texto (FR-014)** abaixo. Portão de acesso: só rotas `/me`, o histórico filtra pelo dono do token. |
| IX | OK. `ProfileServer`/`ProfileEditServer` por interface; fakes nos testes. |
| X | OK. Nenhuma dependência nova. |
| README | Mudanças a refletir: tela de Perfil, acesso pela foto da Home, rotas novas, versão 1.5.0. |

### Portão de segurança de texto (FR-014)

| Campo | Servidor | Exibição |
|---|---|---|
| Nome (1–80) | `Validator.name` da 005: sem caracteres de controle, sem só espaços, NFC | sempre `Text` (nunca HTML), também nas avaliações (019) |
| Nome de usuário (3–20) | regex `^[a-z][a-z0-9._]{2,19}$`, único sem diferenciar maiúsculas | idem |
| E-mail (≤ 254) | formato da 005, minúsculas, único | idem |
| Senha atual e nova (8–128) | regras da 005; nunca registrada em log; comparação pelo hash | nunca exibida |
| Foto | já da 005: tipo real pelos bytes (JPG/PNG), 5 MB, nome do arquivo ignorado (id gerado) | `Image` |

Todas as consultas são parametrizadas (`@nome`, pacote `postgres`), como no resto do servidor.
Casos maliciosos que entram na esteira (009, onda 7): `' OR '1'='1`, `<script>alert(1)</script>`,
`\n`/`\r`/`\u0000`, 10 000 caracteres, nome de usuário com maiúsculas e acentos.

## Project Structure

```text
packages/api_contract/openapi.yaml          # fatia 010 do 1.5.0 (contracts/profile-1.5.0.md)
server/migrations/017_profile.sql
server/lib/src/auth/profile_routes.dart     # PATCH /me, PUT /me/email, PUT /me/password
server/lib/src/orders/order_history.dart    # GET /me/orders (cursor)
packages/core/lib/src/api/mock_profile.dart # simulador com as mesmas regras
packages/core/lib/src/models/…              # OrderSummary, OrderHistoryPage, ProfileUpdate
packages/core/lib/src/repositories/…        # ProfileRepository, OrderRepository.history
packages/design_system/lib/src/components/profile_mug/, order_history_tile/, shortcut_row/
lib/scenes/profile/                          # perfil + histórico + atalhos
lib/scenes/profile_edit/                     # edição, folhas de e-mail e senha
lib/scenes/home/                             # foto no topo abre o perfil; tema e sair saem do topo
```

## Fases

- **Fase 0** — [research.md](research.md): decisões R1–R8.
- **Fase 1** — [data-model.md](data-model.md), [contracts/profile-1.5.0.md](contracts/profile-1.5.0.md),
  [quickstart.md](quickstart.md).

## Decidido com o dono (2026-12-03)

- **Acesso ao perfil**: pela foto (ou iniciais) no topo da Home, no lugar do botão Sair. Tema e
  Sair passam para os atalhos do perfil.
- **Baixar meus dados (021-B)**: um único JSON formatado.

## A confirmar com o dono (010)

- Nenhum item aberto.
