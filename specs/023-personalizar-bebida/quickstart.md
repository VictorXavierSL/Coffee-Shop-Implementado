# Quickstart: Personalizar a Bebida (023)

## Pré-requisitos

Os da 007, com o servidor migrado até `009_customization.sql`.

## Cenários na tela

1. **Padrões**: abrir Caffe Mocha → Açúcar em "Normal", Leite em "Integral".
2. **Sem leite**: abrir Americano → não há seção de leite; adicionais só dose extra e canela.
3. **Leite vegetal**: no Caffe Mocha, escolher "Aveia" → aparece "+ R$ 2,00" e o preço sobe.
4. **Adicionais**: 2 doses extras + 1 chantilly → o preço soma os três; o "+" da dose fica
   desativado com "Máximo 2".
5. **Trocar o tamanho**: as escolhas ficam e o preço é recalculado.
6. **Observação**: digitar até ver "100/100"; não passa disso.
7. **Linhas separadas**: adicionar um Caffe Mocha M normal e outro com aveia e "bem quente" → duas
   linhas no carrinho, a segunda com "Aveia · Obs.: bem quente".
8. **Somar**: adicionar de novo o Caffe Mocha M normal → a primeira linha vai a 2.
9. **Editar**: "Editar" na segunda linha → detalhes com as escolhas dela → mudar para "Pouco" →
   "Salvar alterações" → o carrinho mostra "Aveia · Pouco açúcar · Obs.: bem quente".
10. **Preço igual**: o preço dos detalhes é igual ao da linha e ao do pedido pago (SC-001).

## Comandos de teste

```bash
flutter analyze && flutter test
cd packages/core && flutter test
cd packages/api_contract && dart test
cd server && dart test        # customization: canônica, merge_key, limpeza, resumo, preço
```
