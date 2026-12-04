# Implementation Plan: Inter telas de perfil em análise e bloqueado — onda 7

**Branch**: `dev` (diretório `specs/030-telas-conta-analise-bloqueio`) | **Date**: 2026-12-04 | **Spec**: [spec.md](spec.md)

**Escopo**: sétima spec da onda 7, depois da [026](../026-adm-pessoas/plan.md) (que cria
`users.status` com `under_review` e a suspensão). Contrato **1.6.0**, fatia da 030.

## Summary

- **Servidor**: a situação da conta é conferida **no login e em toda chamada** (no middleware de
  sessão, junto com o papel da 024). Com credenciais certas: `403 account_under_review` (sem
  motivo) ou `403 account_suspended` (`details.reason`); com credenciais erradas, continua o `401`
  genérico da 005. Bloqueado vence análise. Vale para login, external, remembered e resume, e para
  cliente, entregador e ADM.
- **App**: duas inter telas novas no catálogo da 004 (`ErrorCatalog`) e no DS (003), tocadas
  **uma vez** e paradas no quadro final, com linha do tempo de marcos (para o som da onda 8):
  - `account_review`: café de expressão neutra com uma chave girando nele; "Seu perfil está em
    análise" / "Estamos revisando sua conta. Tente entrar de novo mais tarde."; "Tentar de novo"
    (consulta o servidor; se continuar, a chave dá mais uma volta) e "Voltar ao login".
  - `account_blocked`: grades descendo na frente do café de rosto triste; "Seu perfil foi
    bloqueado", "Motivo: <motivo>.", "Se você acha que foi um engano, fale com a loja." e "Voltar
    ao login"; rolagem para motivo longo.
  - As duas encerram a sessão local e esquecem a conta lembrada.
- **ADM (026)**: "Colocar em análise" (nota interna opcional, 0–500, senha a cada ação, sessões
  encerradas, recusada com pedido ou entrega em andamento e para o último ADM) e "Encerrar
  análise" (ou "Bloquear", que é a suspensão da 026). Auditoria.
- **Seed**: contas `cliente_analise` (em análise) e `cliente_bloqueado` (motivo "Uso indevido de
  cupons"), senha demo `123456`, no README.

## Technical Context

**Storage**: nenhuma tabela nova; a 026 cria `users.status`. Esta spec acrescenta `users.review_note`
(≤ 500, só para o ADM) — a nota não divide coluna com o motivo da suspensão (≤ 250), que o cliente vê.
**Animações**: `CustomPainter` no DS (como as da 003), em `packages/design_system/lib/src/animations/`,
com os marcos documentados em `docs/ASSETS.md`.
**Testing**: bateria "conta em análise e bloqueada 1.6.0" ([contrato](contracts/account-state-1.6.0.md));
ViewModels; teste de widget das duas telas (quadro final, rolagem, texto puro).

## Constitution Check

| Princípio | Situação |
|---|---|
| I–IV | OK. Inter telas pelo `InterScreenController` da 004; animações no DS com ids `account_review` e `account_blocked` em local separado; temas claro e escuro. |
| V–VI | OK. Fatia 030 do 1.6.0 antes do código. |
| VIII | OK. **Acesso**: situação conferida em toda chamada; credenciais erradas não revelam nada. **Texto**: motivo e nota validados (regras da 005), parametrizados, exibidos como texto; a nota nunca vai ao cliente. |
| README | Contas `cliente_analise` e `cliente_bloqueado`; as duas telas. |

Casos maliciosos (009): motivo com `<b>`, quebras de linha e 250 caracteres; nota com 501
caracteres; nota tentando aparecer no `details` do login.

## Project Structure

```text
server/migrations/025_account_review.sql          # users.review_note; seed das duas contas
server/lib/src/http/auth.dart                     # situação conferida em toda chamada
server/lib/src/auth/…                              # account_under_review / account_suspended no login
server/lib/src/admin/user_admin_routes.dart       # colocar e encerrar análise (026)
packages/design_system/lib/src/animations/account_review/, account_blocked/
lib/app/inter_screens/error_catalog.dart          # as duas linhas novas
lib/scenes/account_state/                          # a tela inteira com as ações
```

## A confirmar com o dono (030)

- Nenhum item aberto. (As inter telas também aparecem como botões "Forçar" na aba Demonstração da
  024.)
