# Quickstart: Avaliação do Pedido e dos Cafés (019)

## Pré-requisitos

- Servidor migrado até `015_ratings.sql`; entrar como `ana` / `123456`.
- Um pedido recebido: fazer um pedido com Caffe Mocha e Flat White, avançar pela demonstração até
  "Estamos na porta" e tocar "Recebi meu café" (016).

## Cenários na tela

1. **Convite**: no detalhamento, o cartão "Avalie seu pedido" e o botão "Avaliar pedido".
2. **Pedido**: "Como foi o pedido?" com 4 estrelas e um comentário → "Obrigado pela avaliação!",
   item marcado e "Editar".
3. **Cafés**: avaliar o Caffe Mocha (5 estrelas); nos detalhes do café a avaliação aparece com
   "Comprou este café" e a média muda. Avaliar o Flat White: o cartão some do detalhamento.
4. **Editar**: abrir de novo e mudar a nota → continua uma só avaliação.
5. **Limite**: colar 300 caracteres → o campo guarda 250 e avisa; contador "250/250".
6. **Sem nota**: "Enviar avaliação" sem estrelas → "Escolha de 1 a 5 estrelas."
7. **Nunca comprou**: detalhes de um café nunca comprado → avaliações sem opção de avaliar e
   "Só quem comprou pode avaliar."
8. **Falha**: parar o servidor e enviar → inter tela da 004; ao voltar, o texto continua.
9. **Texto malicioso**: comentar `<script>alert(1)</script>` → aparece como texto nos detalhes do
   café, sem executar nada.

## Comandos de teste

```bash
flutter analyze
flutter test                               # ViewModel da avaliação, ReviewText
cd packages/core && flutter test           # bateria 1.4.0 (avaliações) contra o simulador
cd packages/api_contract && dart test      # bateria contra o servidor
cd server && dart test                     # TextRules.reviewComment
```
