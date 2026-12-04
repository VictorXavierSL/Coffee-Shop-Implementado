# Research — 029 (Chat da entrega)

- **R1 — Tempo de chegada.** Consulta a cada 2 s com a tela aberta, `after=<último id>` (resposta
  vazia barata). Alternativas (WebSocket, SSE) exigiriam pacote ou infraestrutura nova; ficam fora.
- **R2 — Quem vê.** Cliente: `orders.user_id = eu`. Entregador: `orders.courier_id = eu` e pedido
  não encerrado. ADM: só `GET` pelas rotas `/admin/chats` (auditadas). Outros → `404` (não revela).
- **R3 — Janela de escrita.** Status em `on_the_way` ou `at_door` (inclui "Tentar de novo" da 028).
  Antes → `409 chat_not_open`; depois → `409 chat_closed`.
- **R4 — Não duplicar.** `UNIQUE (order_id, sender_id, client_message_id)`; repetido devolve a
  mensagem já gravada.
- **R5 — Limite.** 10 por minuto por remetente (janela deslizante no banco); acima → `429
  chat_rate_limited` ("Aguarde um pouco para enviar.").
- **R6 — Aviso fora da tela.** A mensagem cria (ou atualiza) uma notificação `chat_message` da 020
  para o outro lado; o cliente a recebe pelo poller da 020; o entregador, pelo mesmo poller ligado
  no painel dele.
- **R7 — Guarda.** `chats.delete_after = closed_at + 6 meses`; a varredura diária apaga. Exclusão de
  conta: `chat_messages.sender_id` vira `NULL` com `sender_role = 'customer'` → "Cliente removido".
