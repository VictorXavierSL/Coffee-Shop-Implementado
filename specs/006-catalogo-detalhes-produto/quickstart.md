# Quickstart: validar a 006 (onda 3)

**Spec**: [spec.md](spec.md) | **Contrato**: [contracts/catalog-1.2.0.md](contracts/catalog-1.2.0.md) |
**Dados**: [data-model.md](data-model.md)

## Pré-requisitos

- Postgres rodando e o servidor de pé (`cd server && dart run bin/server.dart`). Na primeira
  subida depois da onda 3, a base antiga é restaurada ao seed novo (research R13).
- App: `flutter run -d chrome` (ou o link na rede local, README seção 8).
- Para ver o popup sempre: `RECOMMENDATION_CHANCE=1` no `server/.env` (padrão 0.25) e reiniciar.

## Testes automatizados

```bash
flutter analyze
flutter test                              # ViewModels de detalhes, Home, favoritos e popup
cd packages/core && flutter test          # modelos 1.2.0 + bateria contra o simulador
cd packages/design_system && flutter test # BeanScale, BeanCard, RatingSummary, ReviewTile...
cd packages/api_contract && dart test
cd server && dart test -j 1               # recomendação, avaliações, favoritos, migração
```

## Cenários na tela

| # | Passos | Esperado |
|---|---|---|
| 1 | Entrar com a Ana e tocar no Caffe Mocha | Cartão do grão "Arábica Cerrado Mineiro" com o saco; índices Amargor 3,5 (3 grãos escuros e 1 pela metade), Doçura 3, Acidez 1, Corpo 4,5 |
| 2 | Abrir o Americano | Doçura com os 5 grãos claros (valor 0) |
| 3 | Abrir o Iced Latte | Acidez não aparece (índice ausente); estado de café indisponível na compra, como hoje |
| 4 | Nos detalhes, alternar P, M e G | Volume 150, 250 e 350 ml e o preço mudam na hora (SC-002) |
| 5 | Rolar até o fim do Caffe Mocha | "4,8", 5 estrelas, "4 avaliações" e as avaliações com nome, nota, data e comentário; sem botão "Avaliar" (019, onda 5) |
| 6 | Abrir o Iced Latte e rolar até o fim | "Ainda sem avaliações" |
| 7 | Falha só nas avaliações (coberta pelo teste da `ProductDetailViewModel`; na tela, difícil de provocar) | O resto dos detalhes continua; a seção mostra o erro compacto com "Tentar novamente" (edge case) |
| 8 | Favoritar 2 cafés (Home e detalhes), sair, entrar de novo | A aba "Favoritos" mostra os 2 (SC-003); em outro navegador, com a mesma conta, também |
| 9 | Na caixa de favoritos, desfavoritar um | Some da lista; com nenhum, aparece o estado vazio com "Ver cardápio" |
| 10 | Com `RECOMMENDATION_CHANCE=1`, abrir o app com a Ana | Popup "INDICAÇÃO DO DIA": Caffe Panna, "Porque você pediu Americano recentemente (mesma categoria)"; "Ver café" abre os detalhes |
| 11 | Mesmo passo com o Davi | Caffe Mocha, "O mais pedido da loja" |
| 12 | Com a chance padrão (0.25), abrir o app 20 vezes | O popup aparece algumas vezes e não aparece sempre; nunca no login nem sobre uma tela de erro (SC-004) |
| 13 | Teste de usuário (SC-001) | Mostrar o Caffe Panna e o Caramel Machiato; a pessoa diz qual é mais amargo só pelos grãos |
