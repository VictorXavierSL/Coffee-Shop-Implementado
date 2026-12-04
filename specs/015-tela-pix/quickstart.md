# Quickstart: Tela do Pix (015)

## Pré-requisitos

Os da 007, com o servidor migrado até `008_pix.sql` e `DEMO_MODE=true`. Para ver a expiração sem
esperar 10 min, subir o servidor com `PIX_EXPIRY_SECONDS=60` e `PIX_SETTLE_SECONDS=120` (o banco
simulado só responderia depois do prazo).

## Cenários na tela

1. **Abrir o Pix**: carrinho com Caffe Mocha, forma Pix, "Fazer pedido" → tela do Pix com valor em
   R$, QR, código por extenso, "Copiar código", tempo restante, "Aguardando pagamento…" e a
   etiqueta "Demonstração".
2. **Copiar**: "Copiar código" → "Código copiado!" por cerca de 2 s; colar num bloco de notas e
   comparar com o código da tela; ler o QR com a câmera do celular e conferir o mesmo texto.
3. **Confirmação sozinha**: esperar de 5 a 15 s sem tocar → tela de pagamento aprovado.
4. **Atalho**: repetir e tocar "Simular pagamento agora" → resultado em até 3 s.
5. **Negado**: carrinho com Mocha Fusi → tela de pagamento recusado, sozinha.
6. **Expirado**: com o servidor de prazo curto (pré-requisitos), esperar 1 min → "O Pix expirou.
   Nenhum valor foi cobrado."; "Gerar novo Pix" → código diferente e prazo reiniciado.
7. **Desistir**: "Escolher outra forma de pagamento" → confirmar → volta ao pedido com o carrinho
   intacto.
8. **Sair e voltar**: copiar, mandar o app para segundo plano por 30 s e voltar → mesmo código e
   tempo descontado; deixar a confirmação acontecer fora → ao voltar, já o resultado.
9. **Reabrir o app**: fechar com Pix aguardando, abrir de novo, abrir a Sacola → "Você tem um Pix
   aguardando pagamento" → "Ver Pix" volta à tela do Pix.
10. **Toque duplo** em "Fazer pedido" → um Pix só.

## Comandos de teste

```bash
flutter analyze && flutter test
cd packages/core && flutter test
cd packages/api_contract && dart test      # servidor com PIX_EXPIRY_SECONDS=2 e PIX_SETTLE_SECONDS=30 (liquidar só pelo atalho)
cd server && dart test                     # BrCode (CRC "123456789" → 29B1), matriz do QR
```
