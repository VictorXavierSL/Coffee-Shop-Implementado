# Quickstart: Cancelar Pedido (017)

## Pré-requisitos

- Servidor com o modo de demonstração ligado; migra até `013_cancellation.sql`.
- Entrar como `ana` / `123456`; pedidos pagos com o cartão (Caffe Mocha sempre aprova).

## Cenários na tela

1. **Aviso no pedido**: na tela completa do pedido com entrega, acima de "Fazer pedido", o aviso
   das regras (taxa de entrega não devolvida; 10% depois do início do preparo) e o link
   "Políticas de cancelamento e reembolso", que abre o texto e volta ao pedido. Na retirada, só a
   parte dos 10%.
2. **Cancelar em "Pedido confirmado"**: no detalhamento, "Cancelar pedido" → janela com o valor a
   devolver (100% dos produtos), a taxa de entrega retida, o link das políticas, "Sim, cancelar" e
   "Manter pedido". "Manter pedido" fecha sem mudar nada.
3. **Animação**: "Sim, cancelar" → `order_cancelled` em tela inteira e "Pedido cancelado com
   sucesso."; "Ver pedido" volta ao detalhamento com "Cancelado por você" no lugar das barras.
4. **Reembolso**: "Processando o cancelamento…" e, depois da confirmação do banco simulado,
   "Solicitar reembolso de R$ X"; tocar → "Reembolso solicitado" e "Reembolsado: R$ X". Tocar de
   novo não gera um segundo estorno.
5. **Depois do preparo**: avançar até "Preparação" e cancelar → 90% dos produtos.
6. **Já saiu**: avançar até "Saiu para entrega" → o botão some; se a janela estava aberta e o
   pedido saiu, "Sim, cancelar" mostra "Seu pedido já saiu para entrega e não pode mais ser
   cancelado."
7. **Retirada**: cancelar em "Preparação" → 90%, sem taxa de entrega; em "Pronto para retirada" o
   botão some.
8. **Pedido recusado (016)**: "Consulte nossas políticas de reembolso." abre o mesmo texto.

## Comandos de teste

```bash
flutter analyze
flutter test                               # ViewModels do detalhamento (cancelar) e do pedido (aviso)
cd packages/core && flutter test           # bateria 1.4.0 (cancelamento) contra o simulador
cd packages/api_contract && dart test      # bateria contra o servidor
cd server && dart test                     # RefundPolicy (da 016), estados do reembolso
```
