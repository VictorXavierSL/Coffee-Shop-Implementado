# Research: Tela de Usuário (Perfil) — onda 6

**Date**: 2026-12-03 | **Plan**: [plan.md](plan.md)

## R1 — Acesso ao perfil (decisão do dono, 2026-12-03)

- **Decisão**: a foto (ou as iniciais) do cliente no topo da Home, no lugar do botão Sair, abre o
  perfil. Tema e Sair saem do topo e viram atalhos do perfil. A barra inferior continua com 5 abas.
- **Alternativas**: 6ª aba (apertada no celular); trocar Favoritos por Perfil (tira um atalho
  muito usado). Recusadas pelo dono.

## R2 — Um `PATCH /me` para nome e nome de usuário; rotas próprias para e-mail e senha

- **Decisão**: `PATCH /me { name?, username? }` devolve o `User`; `PUT /me/email { email,
  password? }` e `PUT /me/password { currentPassword?, newPassword }` ficam separados.
- **Motivo**: e-mail e senha têm regras próprias (confirmação simulada, senha atual, encerrar
  sessões) e erros próprios. Um `PATCH` só para os campos simples evita salvar meio perfil.
- **E-mail**: conta com senha confirma a troca com a senha atual (padrão de mercado: troca do
  identificador de login pede reautenticação); conta Google/Apple sem senha local não pede.
  O e-mail novo passa pelo `EmailConfirmer` da 005 (simulado: confirma na hora).

## R3 — Troca de senha encerra as outras sessões (FR-006)

- **Decisão**: `SessionService.revokeAllExcept(userId, tokenHashAtual)`; também os lembretes de
  aparelho (`remembered_devices`) da conta. A sessão atual continua.
- **Erros**: senha atual errada → `400 validation_error` com `currentPassword: invalid` e a
  mensagem "Senha atual incorreta"; conta Google/Apple sem senha → não pede `currentPassword`
  ("Criar senha"), e depois disso o login por senha também passa a valer.
- **Limite**: senha atual errada conta no limitador por conta (escopo `password_change`, 5 em 15 min,
  `429 too_many_attempts`), contra adivinhação com sessão roubada.

## R4 — Histórico paginado por cursor

- **Decisão**: `GET /me/orders?cursor=&limit=10` (1–20), ordem `created_at DESC, id DESC`, cursor
  opaco = base64 de `created_at|id`. Cada item é um `OrderSummary`: id, número, data, status,
  `itemsSummary` ("Caffe Mocha M ×2 + 1 item", montado no servidor), total, forma de pagamento e
  `cardLast4`. Pedidos `awaiting_payment` (Pix ainda aberto) aparecem com o status deles.
- **Motivo**: cursor não pula nem repete pedidos quando um pedido novo entra durante a rolagem
  (offset repetiria).

## R5 — Caneca (`ProfileMug`)

- **Decisão**: componente do DS desenhado em `CustomPainter` (borda, alça, sombra), com a foto
  recortada em círculo (`ClipOval` + `BoxFit.cover`, recorte central para fotos não quadradas) e
  as iniciais como na 005 quando não há foto ou a foto falha (`errorBuilder`). A arte fica em
  `packages/design_system/lib/src/illustrations/profile_mug_painter.dart`, identificada como
  `profile_mug` em `docs/ASSETS.md` (FR-012), e acompanha o tema pelos tokens.

## R6 — Edição com descarte (US2-6)

- **Decisão**: a `ProfileEditViewModel` guarda o rascunho e o original; `hasChanges` liga o
  `PopScope` com o diálogo "Descartar alterações?". Foto e endereço salvam na hora (como na 005 e
  na 014) e não contam como rascunho.
- **Toques repetidos**: botão "Salvar" desativado durante o envio (mesma regra da 005).

## R7 — Erros (FR-013)

| Caso | Código | Onde aparece |
|---|---|---|
| Nome de usuário em uso | `409 username_taken` (da 005) | no campo |
| E-mail em uso | `409 email_taken` (da 005) | no campo, "Este e-mail já está em uso." |
| Senha atual errada | `400 validation_error` (`currentPassword: invalid`) | no campo, "Senha atual incorreta" |
| Falha no histórico | qualquer | erro compacto do histórico com "Tentar novamente" |
| Sessão expirada | `401` | inter tela da 004 |

## R8 — Home sem os botões de tema e sair

- **Decisão**: a Home mostra a `AvatarButton` (foto ou iniciais, 40 px) à direita do topo; o
  botão de tema também sai do topo (vai ao perfil). Os testes da Home que tocavam em "Sair" passam a
  tocar no atalho do perfil. O atalho "Tema" alterna na hora (mesmo `ThemeController`).
