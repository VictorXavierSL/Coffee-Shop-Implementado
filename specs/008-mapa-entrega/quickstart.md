# Quickstart: Mapa de Entrega (008)

## Pré-requisitos

- Postgres no ar; `server/.env` com as variáveis `MAP_*` novas ([data-model.md](data-model.md)).
- Servidor: `cd server && dart run bin/server.dart` (migra até `011_map.sql`). App:
  `flutter run -d chrome` (ou o link no celular).
- Entrar como `ana` / `123456` (endereço com ponto confirmado no Plano Diretor Sul).

## Cenários na tela

1. **Trajeto real**: fazer um pedido com entrega e pagamento aprovado (Caffe Mocha); abrir o mapa
   pelo "Acompanhar pedido". Aparecem as ruas de Palmas, a loja na Praça dos Girassóis, o destino,
   o entregador na loja e o trajeto pelas ruas (não uma linha reta), com km e minutos; a
   atribuição do OpenStreetMap fica visível.
2. **Entregador andando**: avançar o pedido pela operação de demonstração até "Saiu para entrega";
   o entregador anda sobre o trajeto e o tempo diminui; em "Estamos na porta"/entregue fica no
   destino.
3. **Retirada**: pedido para retirada → só a loja, com "Retire aqui".
4. **Reabrir**: sair e abrir o mapa de novo → o log do servidor não mostra nova consulta ao OSRM
   (cache).
5. **Plano B**: parar o acesso ao serviço (`MAP_PROVIDER=simulated`, ou `MAP_ROUTE_URL` para um
   endereço inválido) e abrir o mapa: mapa simplificado com o aviso "Mapa simplificado: o serviço
   de mapa não responde no momento." em até 6 s; nenhuma tela de fora do ar.
6. **Volta do serviço**: restaurar a variável, tocar "Tentar de novo" → mapa real sem reiniciar o
   app.
7. **Sem painel**: o ícone/painel lateral do carrinho não aparece no mapa.
8. **Gestos**: aproximar, afastar e arrastar.

## Comandos de teste

```bash
flutter analyze
flutter test                               # ViewModel do mapa (fake do MapServer)
cd packages/core && flutter test           # bateria 1.4.0 (mapa) contra o simulador
cd packages/api_contract && dart test      # bateria contra o servidor (MAP_PROVIDER=simulated)
cd server && dart test                     # unidade: PalmasArea, posição sobre o trajeto, taxa
```

Os testes nunca chamam o OSRM, o Nominatim nem os tiles (só o `SimulatedMapProvider` e fakes).
