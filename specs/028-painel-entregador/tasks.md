# Tasks: 028 — Painel do entregador (onda 7, contrato 1.6.0)

**Input**: [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/courier-1.6.0.md](contracts/courier-1.6.0.md). Depende da 024, 025 e 026.

- [X] T001 Fatia 028 no `openapi.yaml`; bateria "entregador 1.6.0" (regras 1–11)
- [X] T002 Migração `023_courier.sql` e seed (conta `entregador`, pedidos aguardando entregador)
- [X] T003 [P] `courier_routes.dart` (disponíveis, pegar, devolver, iniciar, entregas, histórico, marcações idempotentes)
- [X] T004 [P] `position_guard.dart` e posição; mapa do cliente com `gps | simulated`; limpeza de 24 h
- [X] T005 [P] Designar e redesignar pelo ADM (detalhe do pedido da 024) com auditoria
- [X] T006 Login só com senha para entregador (`staff_password_only`); "Cliente ausente" no lugar de "Não entregue"/"não atendeu" (016)
- [X] T007 Core: modelos, `CourierRepository`, simulador com as mesmas regras
- [X] T008 Pacotes `geolocator` e `url_launcher` (exceção 1.7.0) atrás de `LocationSource` e `NavigationLauncher`; permissões Android/iOS
- [X] T009 [P] DS: `DeliveryCard`, `BigActionButton`, `OutcomeSheet`; teste e Sample App
- [X] T010 [US1] Cena `courier_home` (Disponíveis, Minhas entregas, Iniciar viagem, Devolver; celular com GPS e navegador com posição simulada)
- [X] T011 [US2–US3] Cena `courier_delivery` (mapa com GPS, navegação, Cheguei, três opções com confirmação, Tentar de novo)
- [X] T012 Fila local das marcações sem internet (`pending_marks.dart`), envio com a hora real
- [X] T013 [US4] ADM: designar e redesignar no `admin_order_detail`
- [X] T014 [P] Testes das ViewModels (GPS negado, sem rede, limite, ausente)
- [X] T016 Revisão do ADM (025): decisões do "Cliente ausente" (`wait_retry`, `confirm_delivery`, `cancel_refund`, `refund_all`) na fila, no detalhe e na bateria da 025 (regra nova)
- [X] T015 Docs (API, SIMULACOES: GPS real e plano B, README, Política 3.0 (E-1) com o seed aceito) e suítes verdes

## Notas da implementação (2026-12-04)

- **Mapa do entregador**: a entrega aberta usa o **mapa simplificado** do DS (loja, destino e a posição
  do GPS, com um trajeto aproximado em "L"), não o mapa com imagens e o trajeto pelas ruas da 008. O
  caminho de verdade fica com "Abrir no app de navegação". **Aprovado pelo dono (2026-12-04).**
- **Fila das marcações** (T012) fica **em memória** enquanto o app está aberto; fechar o app com
  marcações pendentes as perde (o entregador marca de novo). **Aprovado pelo dono (2026-12-04).**
- "Tentar de novo" do entregador fecha a revisão do ausente com a decisão `retry` (sem nota de ADM).
- "Cliente ausente" vale também com o pedido em `delivered` (o cliente tocou em "Recebi" antes): vira
  divergência, como na 016.
- Ao pegar ou ser designado, `orders.courier_name` passa a ser o nome da conta do entregador.
- Login: o aviso fixo da tela de login virou "Contas ADM e de entregador entram só com senha."; a
  mensagem do erro usa o `details.role`.
- O teste de ViewModel do limite de 3 ficou só na bateria do contrato (regra 3).
- Permissões de localização de Android e iOS estão no README (as pastas de plataforma não vão ao git).
