# Quickstart: Promoções e Cupons — parte A (022-A)

## Pré-requisitos

Os da 007, com o servidor migrado até `010_coupons.sql`.

## Cenários na tela

1. **Banner**: na Home, tocar no banner "Leve 2, pague 1" → Promoções, com ela em destaque no topo.
2. **Salvar**: "Salvar cupom" no card → o botão vira "Salvo"; tocar de novo não duplica.
3. **Ver cafés**: "Ver cafés" → só Caffe Mocha e Flat White; tocar num deles abre os detalhes (2
   toques desde o banner).
4. **Aplicar digitando**: carrinho com 2 Caffe Mocha M (R$ 29,80) → pedido → "Adicionar cupom" →
   `cafe10` → "Desconto (CAFE10) − R$ 2,98" e o total novo.
5. **Remover**: "Remover" → o total volta.
6. **Pela lista**: "Adicionar cupom" → "Seus cupons" → "Usar" no `LEVE2` salvo (3 toques).
7. **Recusas**: `VENCIDO`, `EMBREVE`, `NAOEXISTE`, `LEVE2` sem Caffe Mocha/Flat White, `CAFE10`
   com menos de R$ 20,00 → cada um com a sua mensagem, e o carrinho não muda.
8. **Cupom que sai**: com `CAFE10` aplicado, tirar itens até ficar abaixo de R$ 20,00 → "O cupom
   CAFE10 saiu: o pedido ficou abaixo de R$ 20,00.".
9. **Trocar**: com um cupom aplicado, aplicar outro → confirmação e troca.
10. **Consumo**: pagar com `CAFE10` e aprovar (Caffe Mocha) → aplicar de novo → "Você já usou este
    cupom."; com recusa (Mocha Fusi), o cupom continua aplicado.
11. **Boas-vindas**: criar uma conta nova → "Adicionar cupom" mostra `BEMVINDO10`, válido por 30
    dias.
12. **Bloqueio**: errar 10 códigos → "Muitas tentativas. Tente de novo mais tarde."; um cupom de
    "Seus cupons" ainda funciona.
13. **Sem promoção**: com o seed sem promoções ativas (teste do servidor), a Home não mostra o
    banner e Promoções mostra "Nenhuma promoção agora. Volte em breve!".

## Comandos de teste

```bash
flutter analyze && flutter test
cd packages/core && flutter test
cd packages/api_contract && dart test
cd server && dart test        # CouponPricing, normalização do código
```
