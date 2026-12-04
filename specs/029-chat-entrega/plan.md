# Implementation Plan: Chat da entrega — onda 7

**Branch**: `dev` (diretório `specs/029-chat-entrega`) | **Date**: 2026-12-04 | **Spec**: [spec.md](spec.md)

**Escopo**: sexta spec da onda 7, depois da [028](../028-painel-entregador/plan.md) (entregador da
vez, redesignação). Contrato **1.6.0**, fatia da 029.

## Summary

Um chat por pedido de **entrega**, escrito só de `on_the_way` até o encerramento (concluído ou
cancelado). Mensagens de texto de 1 a 250 caracteres, sem links tocáveis.

- **Entrega das mensagens**: consulta a cada **2 s** com a tela do chat aberta (`GET …/messages?after=`)
  — cumpre os 5 s sem pacote novo e sem conexão permanente. Fora da tela, a mensagem vira uma
  notificação da 020 (`chat_message`, uma por conversa até ser lida), que o aviso curto já mostra.
- **Cliente**: o botão "Chat" do detalhamento (016) deixa de ser "(em breve)": desativado antes de
  sair para entrega ("O chat abre quando o pedido sair para entrega."), ativo durante, só leitura
  depois ("Conversa encerrada").
- **Entregador**: botão "Chat" na entrega (028) e as 4 respostas rápidas; perde o acesso ao encerrar
  ou ao ser redesignado (o novo vê as mensagens anteriores).
- **ADM**: tela **Chats** (`admin_chats`, `admin_chat_detail`), só leitura, filtros por entregador,
  número do pedido e @usuário (curingas como texto); cada leitura grava "Chat lido" na auditoria; o
  atalho "Ver chat do pedido" na revisão da 025.
- **Envio**: id único por mensagem (`clientMessageId`) para não duplicar reenvios; "Não enviada" com
  "Tentar de novo"; 10 mensagens por minuto por pessoa (`429 chat_rate_limited`); mensagem que chega
  depois do encerramento → `409 chat_closed` ("A conversa foi encerrada.").
- **Guarda**: 6 meses a partir do encerramento; na exclusão de conta (021-B), as mensagens do
  cliente ficam como "Cliente removido" (o `user_id` vira `NULL` e o autor fica `customer`).

## Technical Context

**Storage**: migração `024_chat.sql` ([data-model.md](data-model.md)).
**Dependências novas**: nenhuma (consulta periódica).
**Testing**: bateria "chat 1.6.0" ([contrato](contracts/chat-1.6.0.md)); ViewModels; acesso negado
(cliente de outro pedido, entregador antigo) e textos maliciosos.

## Constitution Check

| Princípio | Situação |
|---|---|
| I–IV | OK. Cenas `order_chat` (cliente e entregador, mesma cena com o papel), `admin_chats`, `admin_chat_detail`; DS: `ChatBubble`, `ChatComposer` (contador N/250), `QuickReplies`. |
| V–VI | OK. Fatia 029 do 1.6.0 antes do código. |
| VIII | OK. **Portão de acesso**: só o cliente do pedido, o entregador da vez e o ADM (leitura), conferido a cada chamada. **Portão de texto** abaixo. |
| X | OK. Sem pacote de tempo real; consulta a cada 2 s. |
| README | Chat da entrega, guarda de 6 meses, tela Chats do ADM; Política 3.0 (E-1 da 028) cita a guarda. |

### Portão de segurança de texto (FR-012)

| Campo | Servidor | Exibição |
|---|---|---|
| Mensagem (1–250 em caracteres visíveis) | NFC; remove controles e invisíveis (`​`–`‏`, `‪`–`‮`, `⁦`–`⁩`); recusa vazia; parametrizada | `Text` puro, sem `Linkify`, sem markdown |
| Filtros do ADM (≤ 40) | `%`, `_`, `\` escapados; número do pedido só dígitos | — |
| `clientMessageId` | UUID | — |

Casos maliciosos (009): `<script>alert(1)</script>`, `' OR '1'='1`, texto com `‮` (inverte a
direção), 251 caracteres, só espaços, link `javascript:`, 11 mensagens em 1 minuto.

## Project Structure

```text
server/migrations/024_chat.sql
server/lib/src/chat/chat_routes.dart            # cliente e entregador
server/lib/src/admin/chat_admin_routes.dart     # leitura do ADM
packages/core/lib/src/api/mock_chat.dart
lib/scenes/order_chat/, admin_chats/, admin_chat_detail/
```

## A confirmar com o dono (029)

- Nenhum item novo (a Política 3.0 é a E-1 da 028).
