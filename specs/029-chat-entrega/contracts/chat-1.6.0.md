# Contrato 1.6.0 — fatia da 029 (Chat da entrega)

| Método e caminho | Quem | Resposta | Erros |
|---|---|---|---|
| `GET /orders/{id}/chat?after` | cliente do pedido | `ChatThread { state: not_open\|open\|closed, peerName, messages: ChatMessage[] }` | 404 |
| `POST /orders/{id}/chat/messages` `{ body, clientMessageId }` | cliente | `201 ChatMessage` | 400, `409 chat_not_open`, `409 chat_closed`, `429 chat_rate_limited` |
| `GET /courier/deliveries/{id}/chat?after` | entregador da vez | `ChatThread` (+ `quickReplies`) | 404 |
| `POST /courier/deliveries/{id}/chat/messages` | entregador da vez | `201 ChatMessage` | idem |
| `GET /admin/chats?courier&order&username&cursor` | ADM | `{ items: [{ orderId, number, courierName, customerUsername, date, messageCount, state }], nextCursor }` | 400 |
| `GET /admin/chats/{orderId}` | ADM | `ChatThread` (só leitura; grava "Chat lido" na auditoria) | 404 |

`ChatMessage { id, author: customer\|courier, authorName, body, createdAt }`; autor de conta
excluída → `authorName: "Cliente removido"`.

## Regras da bateria

1. Antes de `on_the_way`: `state: not_open` e envio → `409 chat_not_open`.
2. Durante: cliente e entregador trocam mensagens; o outro lado vê com `after`.
3. 251 caracteres ou só espaços → `400`; `‮` é removido; `<script>` volta igual, como texto.
4. Mesmo `clientMessageId` duas vezes → uma mensagem só.
5. 11ª mensagem em 1 minuto → `429 chat_rate_limited`.
6. Cliente de outro pedido e entregador redesignado → `404`; o novo entregador vê o histórico.
7. Encerrado: cliente lê com `state: closed`; entregador → `404`; envio → `409 chat_closed`.
8. ADM lê, não escreve (sem rota de envio); a leitura aparece no `GET /admin/audit`.
9. Pedido de retirada → `404` (sem chat).
