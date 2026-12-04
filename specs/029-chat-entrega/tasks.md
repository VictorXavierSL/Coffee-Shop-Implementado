# Tasks: 029 — Chat da entrega (onda 7, contrato 1.6.0)

**Input**: [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/chat-1.6.0.md](contracts/chat-1.6.0.md). Depende da 024, 025 e 028.

- [ ] T001 Fatia 029 no `openapi.yaml`; bateria "chat 1.6.0" (regras 1–9)
- [ ] T002 Migração `024_chat.sql`; abrir o chat em `on_the_way` e fechar no encerramento; varredura dos 6 meses; anonimização na exclusão de conta (021-B)
- [ ] T003 [P] `chat_routes.dart` (cliente e entregador: ler, enviar, limite, idempotência, notificação `chat_message`)
- [ ] T004 [P] `chat_admin_routes.dart` (lista com filtros, leitura auditada); atalho na revisão da 025
- [ ] T005 Core: modelos, `ChatRepository`, simulador com as mesmas regras
- [ ] T006 [P] DS: `ChatBubble`, `ChatComposer` (N/250), `QuickReplies`; teste e Sample App
- [ ] T007 [US1–US3] Cena `order_chat` (cliente e entregador; consulta a cada 2 s; "Enviando…", "Não enviada" e "Tentar de novo"; só leitura encerrada)
- [ ] T008 Botão "Chat" do detalhamento (016) e da entrega (028); aviso curto da 020 para `chat_message`
- [ ] T009 [US4] Cenas `admin_chats` e `admin_chat_detail`
- [ ] T010 [P] Testes das ViewModels
- [ ] T011 Docs (API, README, Política 3.0 com a guarda de 6 meses — E-1) e suítes verdes
