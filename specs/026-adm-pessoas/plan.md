# Implementation Plan: Painel de ADM — Pessoas (usuários, entregadores e avaliações) — onda 7

**Branch**: `dev` (diretório `specs/026-adm-pessoas`) | **Date**: 2026-12-03 | **Spec**: [spec.md](spec.md)

**Escopo**: terceira spec da onda 7, sobre a base da [024](../024-adm-base/plan.md). Contrato
**1.6.0**, fatia da 026. A situação "em análise" e as inter telas de conta são da
[030](../030-telas-conta-analise-bloqueio/spec.md); esta spec cria a coluna e as ações do ADM.

## Summary

- **Usuários** (`admin_users`, `admin_user_detail`): busca por nome, usuário ou e-mail (curingas
  como texto: `ILIKE … ESCAPE`), filtros por situação e papel, 20 por vez. Ficha só com os dados
  de suporte (FR-002). Ações: enviar recuperação de senha (fluxo da 005, o ADM nunca vê o código),
  desbloquear tentativas, **suspender** com motivo e **reativar**, **Tornar ADM** / **Remover
  ADM**, colocar e encerrar **análise** (regras da 030). Sensíveis pedem a senha a cada ação (024).
- **Entregadores** (`admin_couriers`, `admin_courier_detail`): lista separada pelo papel
  `entregador`, com entregas em andamento (0–3), concluídas no dia e "Cliente ausente" em 30 dias
  (contadores que a 028 alimenta). Tornar e remover entregador; mesmas ações de suporte.
- **Avaliações** (`admin_ratings`): café e experiência do pedido (019), filtros, bloquear com
  motivo interno (sai da média), desbloquear, excluir (o cliente pode avaliar de novo) e destacar
  (1 por café, aparece no topo da lista pública com "Em destaque").
- Login (005): conta suspensa com credenciais certas → `403 account_suspended` com o motivo
  (só para o dono); a 030 desenha a inter tela. Suspender e mudar papel encerram as sessões.

## Technical Context

**Storage**: migração `021_admin_people.sql` ([data-model.md](data-model.md)).
**Testing**: bateria "adm pessoas 1.6.0" ([contrato](contracts/adm-people-1.6.0.md)); ViewModels;
textos maliciosos (busca com `%`, `_`, `' OR`, motivo com `<script>`).

## Constitution Check

| Princípio | Situação |
|---|---|
| I–IV | OK. Cenas com cinco papéis; DS: `UserRowTile`, `StatusBadge` (ativa, suspensa, bloqueada, em análise, ADM, entregador), `RatingModerationTile`. |
| V–VI | OK. Fatia 026 do 1.6.0 antes do código. |
| VII | OK. Recuperação de senha pela caixa de demonstração da 005. |
| VIII | OK. LGPD: ficha mínima (sem senha, hash, token, cartão, endereço completo). Último ADM ativo protegido. Senha a cada ação sensível. Portão de texto abaixo. |
| IX–X | OK. |
| README | Telas, regras de suspensão e papéis, conta `entregador` de demonstração. |

### Portão de segurança de texto (FR-010)

| Campo | Servidor | Exibição |
|---|---|---|
| Busca (≤ 80) | trim, NFC; `%`, `_` e `\` escapados; parametrizada | — |
| Motivo da suspensão (1–250) | regras de texto da 005 | `Text`, também para o cliente no login (030) |
| Motivo de bloqueio da avaliação (1–250) | idem | só no ADM |
| Nota da análise (030) | 0–500, coluna própria (`review_note`, 030) | só no ADM |

## Project Structure

```text
server/migrations/021_admin_people.sql
server/lib/src/admin/user_admin_routes.dart       # lista, ficha, suporte, suspensão, papéis, análise
server/lib/src/admin/courier_admin_routes.dart    # lista de entregadores
server/lib/src/admin/rating_admin_routes.dart     # moderação
server/lib/src/auth/…                              # account_suspended no login; sessões encerradas
server/lib/src/catalog/catalog_routes.dart        # destaque no topo; bloqueadas fora da média
packages/core/lib/src/api/mock_admin_people.dart
lib/scenes/admin_users/, admin_user_detail/, admin_couriers/, admin_courier_detail/, admin_ratings/
```

## Notas cruzadas (regra 3)

- **(030)** inter telas "perfil em análise" e "perfil bloqueado": desenhadas na 030; aqui só o
  servidor devolve o motivo e a situação.
- **(028)** contadores do entregador e "passe as entregas para outro": dependem da 028; antes dela,
  os contadores ficam em 0.

## Decidido (026)

- Entregador de demonstração: a 028 (FR-014) já define a conta **`entregador`** (`entregador@coffee.dev`,
  senha demo `123456`, "Carlos Lima"); o seed dela entra com a 028.
