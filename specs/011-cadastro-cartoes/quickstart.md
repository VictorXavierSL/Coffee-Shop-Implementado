# Quickstart: Cadastro de Cartão — parte A (011-A)

## Pré-requisitos

Os da 007 (servidor migrado, `ana` com o Visa 4242 do seed).

## Cenários na tela

1. **Abrir**: pedido → Cartão de crédito → "Adicionar cartão" → imagem do cartão vazia ("Cartão",
   "•••• •••• •••• ••••", "NOME IMPRESSO", "MM/AA").
2. **Imagem tomando forma**: digitar `5555 5555 5555 4444` → "Mastercard" e o número em grupos de
   4; trocar para `4...` → "Visa"; nome e validade aparecem na imagem enquanto digita.
3. **Salvar**: `5555 5555 5555 4444`, "Ana Souza", validade futura, CVV `123` → volta ao pedido
   com "Mastercard •••• 4444" escolhido, sem nenhuma etapa de confirmação.
4. **Erros no campo**: número com um dígito trocado (Luhn), validade do mês passado e CVV `12` →
   cada campo aponta o próprio erro e nada é salvo.
5. **Repetido**: cadastrar de novo o mesmo cartão → "Este cartão já está cadastrado".
6. **Limite**: com 5 cartões, "Adicionar cartão" fica desativado com a explicação.
7. **Descartar**: preencher e tocar em voltar → "Descartar o cadastro do cartão?".
8. **Temas**: repetir 1–3 no tema escuro.
9. **Compra**: com o cartão novo escolhido, "Fazer pedido" pede só o CVV.

## Comandos de teste

```bash
flutter analyze && flutter test
cd packages/core && flutter test        # CardFormat + bateria no simulador
cd packages/api_contract && dart test
cd server && dart test                  # CardBrand (Luhn, bandeiras)
```
