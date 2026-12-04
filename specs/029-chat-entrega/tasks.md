# Tasks: 029 — Chat da entrega (onda 7, contrato 1.6.0)

**Input**: [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/chat-1.6.0.md](contracts/chat-1.6.0.md). Depende da 024, 025 e 028.

- [X] T001 Fatia 029 no `openapi.yaml`; bateria "chat 1.6.0" (regras 1–9)
- [X] T002 Migração `024_chat.sql`; abrir o chat em `on_the_way` e fechar no encerramento; varredura dos 6 meses; anonimização na exclusão de conta (021-B)
- [X] T003 [P] `chat_routes.dart` (cliente e entregador: ler, enviar, limite, idempotência, notificação `chat_message`)
- [X] T004 [P] `chat_admin_routes.dart` (lista com filtros, leitura auditada); atalho na revisão da 025
- [X] T005 Core: modelos, `ChatRepository`, simulador com as mesmas regras
- [X] T006 [P] DS: `ChatBubble`, `ChatComposer` (N/250), `QuickReplies`; teste e Sample App
- [X] T007 [US1–US3] Cena `order_chat` (cliente e entregador; consulta a cada 2 s; "Enviando…", "Não enviada" e "Tentar de novo"; só leitura encerrada)
- [X] T008 Botão "Chat" do detalhamento (016) e da entrega (028); aviso curto da 020 para `chat_message`
- [X] T009 [US4] Cenas `admin_chats` e `admin_chat_detail`
- [X] T010 [P] Testes das ViewModels
- [X] T011 Docs (API, README, Política 3.0 com a guarda de 6 meses — E-1) e suítes verdes

## Notas da implementação (2026-12-04)

- **Sem a tabela `chats`**: o estado (`not_open`, `open`, `closed`) vem do status do pedido, e a guarda
  de 6 meses conta de `orders.closed_at`. Fica só a tabela `chat_messages`.
- **"Recebi meu café" já encerra o chat** (`delivered` conta como encerrado), seguindo a R3 à risca: só
  se escreve em "Saiu para entrega" e "Estamos na porta".
- O "não duplicar" usa `(pedido, papel de quem escreve, clientMessageId)`, para valer mesmo depois de a
  conta ser excluída.
- O aviso da 020 diz só "Nova mensagem do entregador/cliente" e o número do pedido, nunca o texto.
- A tela Chats do ADM tem **uma busca** que separa sozinha: só dígitos → número do pedido; começa com
  `@` → usuário do cliente; o resto → nome do entregador.
- O teste de ViewModel do entregador redesignado ficou só na bateria do contrato (regra 6).
- A Política de Privacidade 3.0 (com a guarda de 6 meses) entrou com a 028.
