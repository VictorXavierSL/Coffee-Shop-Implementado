# Quickstart: Detalhamento do Pedido (016)

## Pré-requisitos

- Servidor com o modo de demonstração ligado e `DELIVERY_CONFIRM_TIMEOUT_MIN=2` no `.env` (para
  testar os prazos sem esperar 1 hora). Migra até `012_order_detail.sql`.
- Entrar como `ana` / `123456`. As operações de demonstração (avançar, marcar do entregador,
  decidir na fila) estão em `docs/SIMULACOES.md`, com os comandos `curl`.

## Cenários na tela

1. **Abrir**: pedido com Caffe Mocha M ×2 (personalizado) e Flat White P ×1, com o cupom `CAFE10`,
   pago no cartão; "Acompanhar pedido" no resultado abre o **detalhamento**: 5 barras (1ª cheia,
   2ª enchendo), itens com foto, tamanho com ml, quantidade, preço e o resumo da personalização;
   resumo com "Desconto (CAFE10)", taxa, total, "Visa •••• 4242", endereço, número e data.
2. **Avanço sozinho**: avançar pela operação de demonstração; em até 10 s a barra seguinte enche
   e o texto da etapa muda, sem recarregar.
3. **Mapa**: "Acompanhar pedido" abre o mapa da 008; voltar retorna à tela com as barras
   atualizadas.
4. **Chat**: "Chat (em breve)" desativado, com a dica.
5. **Porta**: avançar até "Estamos na porta" com a tela aberta: o café passa com a motinha e
   aparece "Seu café está na porta!"; fechar e abrir: abre direto no estado final.
6. **Recebi meu café**: tocar → "Pedido entregue. Bom café!", 5 barras cheias, o botão some.
7. **Caminhos do encerramento**: com as operações de demonstração, conferir os 6 caminhos da US5
   (só cliente, só entregador, os dois, divergência, ausente com nova tentativa, recusado) e os
   dois prazos (`sweep`).
8. **Retirada**: pedido para retirada → 3 barras e "Pedido retirado" no fim, sem porta nem botão.
9. **Encerrados**: pedido recusado/estornado (Mocha Fusi/Caffe Panna) → "Pagamento recusado" /
   "Pagamento estornado" no lugar das barras, com itens e resumo.
10. **Falha numa atualização**: parar o servidor com a tela aberta → "Não foi possível atualizar
    agora." sem tela de erro; ao abrir com o servidor parado → `server_down`.

## Comandos de teste

```bash
flutter analyze
flutter test                               # ViewModel do detalhamento, OrderStages
cd packages/core && flutter test           # bateria 1.4.0 (detalhamento) contra o simulador
cd packages/api_contract && dart test      # bateria contra o servidor
cd server && dart test                     # DeliveryClosing.next, RefundPolicy
cd packages/design_system && flutter test  # ProgressSteps, linha do tempo de delivery_at_door
```
