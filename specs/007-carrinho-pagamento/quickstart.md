# Quickstart: Carrinho e Pagamento (007)

## Pré-requisitos

- Postgres local no ar e `server/.env` com as variáveis de `server/.env.example` (inclui as
  `PAYMENT_*` novas, [data-model.md](data-model.md)).
- Servidor: `cd server && dart run bin/server.dart` (migra até `007_cart_payment.sql` e atualiza o
  seed). App: `flutter run -d chrome`.
- Entrar como `ana` / `123456` (tem endereço e o cartão "Visa •••• 4242").

## Cenários na tela

1. **Badge e painel**: na Home, tocar "+" em dois cafés; o badge da Sacola mostra 2. Tocar na aba
   Sacola: o painel desliza da direita com os itens, os tamanhos e o subtotal do servidor.
2. **Quantidade no painel**: "+" e "−" numa linha; o subtotal muda. "−" na última unidade remove a
   linha; sem linhas aparece o estado vazio.
3. **Mesmo carrinho em outro lugar**: fechar o navegador e entrar de novo: o carrinho continua.
4. **Painel em outras telas**: o ícone de sacola em Detalhes, Catálogo, Favoritos e Busca abre o
   mesmo painel.
5. **Tela completa**: "Ver carrinho completo" abre o pedido com os mesmos itens; trocar
   Entregar/Retirar recalcula o total.
6. **Formas de pagamento**: aparecem só Pix, Cartão de crédito e Cartão de débito (sem dinheiro),
   na entrega e na retirada.
7. **Aprovado**: carrinho só com Caffe Mocha e/ou Americano, crédito com o Visa 4242, CVV `123`,
   "Fazer pedido": "Processando pagamento…" e depois a tela de pagamento aprovado; "Acompanhar
   pedido" abre o acompanhamento; o carrinho fica vazio.
8. **Recusado**: incluir Mocha Fusi; a tela de recusa aparece e o carrinho continua igual;
   "Tentar outra forma" volta ao pedido.
9. **Estornado**: incluir Caffe Panna (e nenhum Mocha Fusi): "Não foi possível concluir o pedido. O
   valor foi estornado."; "Voltar ao carrinho".
10. **CVV inválido**: CVV `12` → o campo aponta o erro antes de enviar.
11. **Sem endereço**: entrar como a conta sem endereço (README); o painel e a tela mostram
    "Cadastre seu endereço para finalizar o pedido" e "Fazer pedido" desativado; "Cadastrar
    endereço" → salvar → volta ao carrinho com os mesmos itens.
12. **Toque duplo**: tocar "Fazer pedido" duas vezes seguidas → um pedido só.

## Comandos de teste

```bash
flutter analyze
flutter test                               # ViewModels do app
cd packages/core && flutter test           # bateria 1.3.0 contra o simulador
cd packages/api_contract && dart test      # bateria contra o servidor (PAYMENT_DELAY_MS=0)
cd server && dart test                     # unidade: PaymentScenario.decide, preço do carrinho
```

Resultado esperado: tudo verde; `PaymentScenario` com produtos comuns entre 70% e 90% de
aprovação em 100 tentativas com o sorteio fixo do teste (SC-004).
