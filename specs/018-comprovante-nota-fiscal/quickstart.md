# Quickstart: Comprovante e NFC-e Simulada (018)

## Pré-requisitos

- Servidor migrado até `014_invoices.sql`; `FISCAL_ISSUER=simulated`.
- Entrar como `ana` / `123456`.

## Cenários na tela

1. **Comprovante**: pedido aprovado (Caffe Mocha personalizado, com `CAFE10`); no detalhamento,
   "Baixar comprovante" → no celular abre a folha de compartilhar (salvar em Arquivos); na web,
   baixa `comprovante-ord_….pdf`. O PDF tem loja, número, data, itens com ml, personalização e
   adicionais, "Desconto (CAFE10)", taxa, total, "Visa •••• 4242", endereço, situação,
   "Demonstração" e "Este comprovante não é documento fiscal."
2. **Nota**: "Nota fiscal — Emitida (demonstração)" → "PDF (DANFE)" e "XML". O DANFE em formato de
   cupom com "SEM VALOR FISCAL — DOCUMENTO DE DEMONSTRAÇÃO", chave de 44 dígitos e QR Code; o QR
   abre a página de demonstração do servidor. O XML tem o ambiente de homologação.
3. **Mesma nota**: baixar de novo → mesmo número e chave.
4. **Cancelada**: cancelar o pedido (017) → "Nota fiscal — Cancelada (demonstração)"; os arquivos
   têm a tarja "CANCELADA" e o comprovante mostra o valor devolvido e as taxas retidas.
5. **Recusado**: pedido com Mocha Fusi → sem os botões.
6. **Falha no download**: parar o servidor e tocar → mensagem curta com "Tentar de novo", sem tela
   de erro.

## Comandos de teste

```bash
flutter analyze
flutter test                               # ViewModel do detalhamento (botões, FileSaver falso)
cd packages/core && flutter test           # bateria 1.4.0 (documentos) contra o simulador
cd packages/api_contract && dart test      # bateria contra o servidor (conteúdo dos arquivos)
cd server && dart test                     # chave de acesso (DV), xmlText, CNPJ fictício
```
