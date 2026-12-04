# Data Model: Tela de Usuário (Perfil) — onda 6

**Date**: 2026-12-03 | **Plan**: [plan.md](plan.md)

## Banco (migração `017_profile.sql`)

- Índice `orders_user_history_idx ON orders (user_id, created_at DESC, id DESC)` para o cursor.
- Nenhuma tabela nova: o perfil já está em `users` (005) e `addresses` (014).

## Contrato / core

| Entidade | Campos | Regras |
|---|---|---|
| `User` (existente) | + nada; já tem `name`, `username`, `email`, `provider`, `avatarUrl`, `memberSince`, `deliveryAddress` | `hasPassword` (novo, boolean) diz se mostra "Alterar senha" ou "Criar senha" |
| `ProfileUpdate` | `name?`, `username?` | ao menos um; mesmas regras da 005 |
| `EmailChange` | `email`, `password?` | `password` obrigatório se `hasPassword` |
| `PasswordChange` | `currentPassword?`, `newPassword` | `currentPassword` obrigatório se `hasPassword` |
| `OrderSummary` | `id`, `number`, `createdAt`, `status`, `itemsSummary`, `itemCount`, `total` (Money), `paymentMethod`, `cardLast4?` | só do dono do token |
| `OrderHistoryPage` | `items: OrderSummary[]`, `nextCursor?` | 10 por página (1–20) |

## App

- `ProfileViewModel`: `user`, `history` (lista + cursor + estado: carregando, erro compacto,
  vazio "Você ainda não fez pedidos" com "Ver cardápio"), `shortcuts` (só os das features prontas).
- `ProfileEditViewModel`: rascunho de nome e usuário, erros por campo, `hasChanges`, folhas de e-mail
  e senha com os próprios erros.
