# Simulações do Coffee Shop

O que é **simulado** no sistema, onde está e como remover (constitution, princípio VII). Toda
rota simulada aparece no contrato com `x-simulated: true` e "Simulado" no resumo.

## Operações de demonstração

### `POST /v1/demo/orders/{id}/advance` — avançar o pedido

- **O que faz:** avança uma etapa do pedido do próprio cliente (`placed → preparing →
  on_the_way → delivered`; na retirada, `preparing → delivered`). Em `delivered`, devolve o
  pedido igual. É o botão "Atualizar status" do acompanhamento. Só funciona com
  `DEMO_MODE=true`; desligado → `403 demo_disabled`.
- **Por que existe:** não há loja nem entregador de verdade. Antes, o avanço acontecia
  escondido no `GET /orders/{id}`; agora a leitura nunca muda nada (spec 001, FR-007).
- **Onde está:**
  - contrato: `packages/api_contract/openapi.yaml` (`/demo/orders/{id}/advance`);
  - simulador dos testes: `MockApiClient._advance` e `MockDatabase.advanceOrder`
    (`packages/core/lib/src/api/`);
  - servidor: rota `demo` em `server/` (spec 002);
  - app: `OrderRepository.advanceDemo` e `OrderTrackingViewModel.refresh`.
- **Como remover:** quando houver avanço real (painel da loja e do entregador, onda 7), apagar a
  rota do contrato (mudança MAJOR, ver `docs/API_CHANGELOG.md`), do simulador e do servidor, e
  trocar o botão "Atualizar status" por atualização automática (`GET /orders/{id}` periódico).

### `POST /v1/demo/reset` — restaurar os dados de demonstração

- **O que faz:** apaga pedidos, sessões e tentativas de login e volta ao seed (Ana, cardápio em
  R$, Palmas-TO). Resposta `204`.
- **Proteção:** só funciona com o servidor em `DEMO_MODE=true` **e** o cabeçalho `X-Demo-Key`
  igual à variável `DEMO_RESET_KEY`. Sem isso → `403 demo_disabled`, sem dizer se a chave estava
  errada. `DEMO_MODE` vem ligado (`true`), mas `DEMO_RESET_KEY` vem **vazia**: sem definir a
  chave, o reset pela API fica sempre `403`.
- **Onde está:**
  - contrato: `/demo/reset`;
  - simulador: `MockApiClient(demoMode: true, demoKey: ...)` e `MockDatabase.reset`;
  - servidor: rota `demo` e o comando `dart run bin/reset.dart` (spec 002, FR-004), que faz o
    mesmo pela linha de comando;
  - configuração: `DEMO_MODE` e `DEMO_RESET_KEY` em `server/.env` (exemplo em
    `server/.env.example`).
- **Como remover:** desligar `DEMO_MODE` (o servidor passa a responder sempre `403`) ou apagar a
  rota do contrato, do simulador e do servidor (MAJOR). O comando de linha de comando pode
  continuar para quem roda o servidor localmente.

## Dados de demonstração (seed base)

- **O que é:** o conteúdo que o servidor grava num banco vazio (`dart run bin/server.dart` ou
  `bin/migrate.dart`) e que o reset restaura (`server/lib/src/seed/seed_base.dart`; o simulador
  usa os mesmos dados em `MockDatabase`).
- **Conteúdo:** categorias Machiato, Latte e Americano; 7 cafés com preços em R$ (Iced Latte
  indisponível); a promoção "Leve 2, pague 1"; a cliente **Ana Souza** (`ana@coffee.dev` / `ana` /
  senha `123456`, guardada como hash bcrypt gerado na hora) com o endereço "Casa — Quadra 104
  Norte, Alameda 5, Lote 10, Plano Diretor Norte, Palmas-TO"; dois pedidos de histórico já
  entregues (`ord_1001` entrega e `ord_1002` retirada) e o entregador Carlos Lima. A taxa de
  entrega é R$ 7,00 cheia e R$ 5,00 cobrada (tabela `settings`). O próximo pedido é o
  `ord_1003`.
- **Restaurar:** `dart run bin/reset.dart` (linha de comando, imprime o tempo gasto) ou
  `POST /v1/demo/reset` (acima). Os dois apagam numa transação só pedidos, sessões, tentativas
  de login e chaves de idempotência, e reaplicam o seed.
- **Como remover:** trocar o seed por dados reais e tirar o `seedIfEmpty()` da subida em
  `server/bin/server.dart`.

## Outras simulações

As demais simulações (confirmação de e-mail, pagamento, Pix, Google/Apple, CEP com plano B…)
entram aqui nas ondas em que forem implementadas.
