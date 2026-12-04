# Implementation Plan: Painel de ADM — Base (acesso, início e auditoria) — onda 7

**Branch**: `dev` (diretório `specs/024-adm-base`) | **Date**: 2026-12-03 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/024-adm-base/spec.md`

**Escopo**: primeira spec da **onda 7**. Cria o acesso por papel, o Painel de ADM (início com os
quatro índices e o menu), a lista e o detalhe de pedidos só de leitura e o registro de ações. As
telas do menu vêm da 025, 026 e 027 (cada item aparece quando a spec dele estiver pronta). Contrato
**1.6.0** (fatia da 024 primeiro; as outras specs da onda acrescentam as suas).

**Parada obrigatória**: depois de `/speckit-tasks` e `/speckit-analyze` da onda, pedir aprovação.

## Summary

O servidor ganha um **portão de ADM** (`requireRole('adm')`) em todas as rotas `/admin/*`: o papel
é lido do banco em toda chamada (não do token), então perder o papel derruba a sessão de ADM na
próxima chamada. Tentativa de cliente → `403 forbidden` genérico e uma linha em `access_denials`.

Login de ADM só com senha (FR-002a): `/auth/external`, a entrada pelo aparelho lembrado
(`/auth/remembered`) e a entrada direta das boas-vindas (`/auth/resume`) recusam conta ADM com `403 staff_password_only`; o login com senha de ADM
nunca cria lembrete; conta ADM sem senha recebe o código da 005 (FR-002b).

No app, o `PostLoginRouter` manda a conta ADM para a cena nova **`admin_home`** (índices do dia,
atualizados a cada 30 s, e o menu). Tocar nos índices abre `admin_orders` (lista com filtro) →
`admin_order_detail` (só leitura), a fila de revisões da 025 e o dashboard da 027 (enquanto essas
não existem, o item fica oculto). O **Registro de ações** (`admin_audit`) lista o `audit_log`, só de
acréscimo (trigger que barra `UPDATE`/`DELETE`), 20 por vez, com filtros.

A aba **Demonstração** (`admin_demo`, US4) junta as operações `/demo/*` (por pedido e gerais), agora
só para ADM e registradas na auditoria, e os botões que forçam cada inter tela de erro da 004 (o
app do ADM usa o próprio `InterScreenController` com um erro fabricado, sem chamar o servidor). As
telas do cliente perdem "Atualizar status" (016) e o botão do banco simulado (015).

Senha de novo para ações sensíveis (FR-008): cabeçalho `X-Admin-Password` validado pelo
`AdminGuard.reauth`, usado pela 025 e 026; aqui só a infraestrutura e o teste.

## Technical Context

**Language/Version**: Dart ≥ 3.6 / Flutter ≥ 3.27 (app, core, DS); Dart + shelf + Postgres (servidor).

**Primary Dependencies**: nenhuma nova.

**Storage**: migração `019_admin_base.sql`: `audit_log` (só acréscimo, trigger), `access_denials`,
índices de pedidos por dia (`orders (created_at)`); seed com a conta `admin` e pedidos do dia
([data-model.md](data-model.md)).

**Testing**: bateria "adm base 1.6.0" ([contrato](contracts/adm-base-1.6.0.md)) contra o servidor e
o simulador; ViewModels de `admin_home`, `admin_orders` e `admin_audit`; testes robustos de acesso
negado e textos maliciosos (regra 6 do ONDAS: a onda 7 recebe os robustos).

**Target Platform**: web e Android/iOS (o mesmo app). **Project Type**: app Flutter + servidor.

**Performance Goals**: índices em 1 chamada (< 300 ms com o seed); atualização a cada 30 s.

**Constraints**: o papel é sempre conferido no servidor; o ADM nunca vê senha, hash, token,
número de cartão ou CVV (FR-010).

## Constitution Check

| Princípio | Situação |
|---|---|
| I–II | OK. Cenas `admin_home`, `admin_orders`, `admin_order_detail`, `admin_audit` com cinco papéis. |
| III–IV | OK. A prévia 04 não mostra o ADM: componentes novos do DS no mesmo estilo (`StatTile`, `AdminMenuTile`, `AuditEntryTile`) e os existentes (`OrderHistoryTile`, `StateView`). Temas claro e escuro. |
| V | OK. Índices, listas e registro vêm do servidor. |
| VI | OK. Fatia 024 do **1.6.0** antes do código. |
| VII | N/A (nada simulado novo; o código de criação de senha usa a caixa de demonstração da 005). |
| VIII | OK. **Portão de acesso**: toda rota `/admin/*` exige papel ADM lido do banco; recusa genérica `403`; registro da tentativa; testes de cliente, entregador, sem token e ADM rebaixado. **Portão de texto**: ver abaixo. |
| IX | OK. Servers por interface; fakes nos testes. |
| X | OK. Nenhuma dependência nova. |
| README | Conta `admin`, rotas de ADM, "Contas ADM entram só com senha", versão 1.6.0. |

### Portão de segurança de texto (FR-012)

| Entrada | Servidor | Exibição |
|---|---|---|
| Filtros de pedidos (`filter`, `status`) | enum fechado; desconhecido → `400` | — |
| Filtros do registro (`from`, `to`, `adminId`, `type`) | datas ISO, id pelo formato, tipo de enum | — |
| `cursor` | base64url com tamanho máximo, igual ao da 010 | — |
| Antes/depois do registro | JSON gravado pelo servidor, nunca pelo cliente | sempre `Text`, nunca HTML |

Casos maliciosos na esteira (009): `' OR '1'='1` nos filtros, `<script>` no nome de produto que
aparece no antes/depois, `cursor` adulterado, `type` desconhecido.

## Project Structure

```text
packages/api_contract/openapi.yaml           # fatia 024 do 1.6.0
server/migrations/019_admin_base.sql
server/lib/src/admin/admin_guard.dart        # requireRole, reauth, registro de negados
server/lib/src/admin/audit_log.dart          # AuditLog.record (usado pela 025 e 026)
server/lib/src/admin/admin_routes.dart       # índices, pedidos, detalhe, registro
server/lib/src/auth/…                         # recusa de ADM no external e no remembered
server/lib/src/seed/seed_base.dart           # conta admin + pedidos do dia
packages/core/lib/src/api/mock_admin.dart    # simulador com as mesmas regras
packages/core/lib/src/models/…               # AdminDashboard, AdminOrder, AuditEntry
packages/core/lib/src/repositories/…         # AdminRepository
packages/design_system/lib/src/components/stat_tile/, admin_menu_tile/, audit_entry_tile/
lib/app/post_login_router.dart               # ADM → admin_home
lib/scenes/admin_home/, admin_orders/, admin_order_detail/, admin_audit/, admin_demo/
```

## Fases

- **Fase 0** — [research.md](research.md): decisões R1–R8.
- **Fase 1** — [data-model.md](data-model.md), [contracts/adm-base-1.6.0.md](contracts/adm-base-1.6.0.md).

## Notas cruzadas (regra 3)

- **(028) designar entregador** no detalhe do pedido: entra com a 028 (mesma onda, depois).
- **(029) Chats** e **(026) Entregadores** no menu: aparecem quando as specs deles estiverem prontas.
- **(030) colocar em análise** como ação sensível: a infraestrutura de senha de novo nasce aqui.

## Decidido com o dono (2026-12-03)

- **A-1 — Senha de novo**: **a cada** ação sensível (sem janela de tempo).
- **A-2 — Conta de demonstração**: `admin` / `admin@coffee.dev`, senha demo `123456`, no README.
- **A-3 — Aba Demonstração** (US4, FR-013): as operações `/demo/*` saem das telas do cliente
  ("Atualizar status" do acompanhamento e a resposta do banco simulado no Pix) e vão para a cena
  `admin_demo`, que também força cada inter tela de erro da 004 no app do ADM. Rotas `/demo/*`
  passam a exigir papel ADM (exceto `/demo/inbox` e `/demo/reset` com a chave de reset).
