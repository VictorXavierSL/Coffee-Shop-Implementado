# Research: Comprovante do Pedido e NFC-e Simulada (018, onda 5)

"R-x" = decisão técnica; "A-x" = **a confirmar com o dono**.

## R1. Escopo da onda 5 e notas cruzadas

| Item | Onda | Motivo |
|---|---|---|
| Comprovante PDF, NFC-e simulada (PDF e XML), emissão na aprovação, cancelamento da nota, botões no detalhamento | 5 | dono da spec |
| (022-A T026) código do cupom no desconto do comprovante e da nota | 5 | regra 3 |
| (023 T024) resumo da personalização e adicionais pagos em cada item | 5 | regra 3 |
| (017 FR-017) nota cancelada e comprovante "CANCELADO" com valor devolvido e taxas | 5 | mesma onda |
| Notificação "Nota fiscal disponível" | 5 | planejada na 020 |
| Textos maliciosos nos arquivos (FR-016) na esteira | 7 | decisão do dono; **a proteção** é feita agora (R6) |

## A-1. Gerar PDF no servidor: pacote `pdf` (a confirmar)

- **Proposta**: `pdf` (Dart puro, licença Apache-2.0, gratuito) no `server/`, para o comprovante e
  o DANFE NFC-e (formato de cupom, 80 mm), com o QR Code pelo `BarcodeWidget` do próprio pacote
  (usa o `barcode`, Apache-2.0).
- **XML**: montado **à mão** com escape de todo texto (sem pacote), no leiaute da NFC-e 4.00
  simplificado (`infNFe`, `ide`, `emit`, `det`, `total`, `pag`, `infNFeSupl` com o QR), ambiente
  `tpAmb = 2` (homologação).
- **Rationale**: exceção da emenda 1.4.0 ("gerar PDF/XML no servidor"); escrever PDF à mão é
  inviável; XML à mão é simples e evita dependência.
- **Por que a confirmar**: dependência nova (regra do projeto).

## A-2. Salvar ou compartilhar no app: `share_plus` (a confirmar)

- **Proposta**: `share_plus` (BSD-3, gratuito) no celular: abre a folha do sistema com "Salvar
  em Arquivos", e-mail, WhatsApp etc. (FR-007). **Na web**, sem pacote: o app baixa os bytes e
  dispara o download por um link temporário (`dart:js_interop`, já usado na onda 1), com o nome que
  o servidor mandou.
- **Alternatives considered**: `file_saver` (salva, mas não compartilha); `path_provider` +
  escrita manual (não mostra ao usuário onde ficou).
- **Por que a confirmar**: dependência nova (exceção da emenda 1.4.0).

## R2. Ponto de extensão (FR-009)

- `FiscalIssuer` (interface): `issue(order) → Invoice`, `cancel(invoice, reason)`.
  `SimulatedFiscalIssuer` monta a nota a partir de um modelo, sem SEFAZ. `FISCAL_ISSUER=simulated`
  (a real fica "a definir", documentada em `docs/SIMULACOES.md` com o que exige: certificado A1,
  credenciamento na SEFAZ-TO, CSC para o QR Code, contingência).

## R3. Quando a nota é emitida (FR-004, FR-010, FR-012)

- Na aprovação do pagamento (cartão no `_settle` do `POST /orders`, Pix no `PixService.finish`),
  **fora** da transação do pagamento: grava `invoices` com `status = processing` e chama o
  emissor. Sucesso → `issued`; falha → continua `processing` e o `InvoiceRetrier` (a cada 30 s,
  como os outros settlers) tenta de novo. O pedido segue normal (FR-012).
- Uma nota por pedido: `invoices.order_id` é `UNIQUE`; o número vem de uma sequência
  (`invoice_number_seq`), série `1`.
- Pedidos aprovados antes da onda 5 (seed): emitidos no upgrade do seed.

## R4. Chave de acesso e QR (FR-004)

- 44 dígitos: `cUF` 17 (TO) + AAMM + CNPJ (14) + modelo 65 + série (3) + número (9) + `tpEmis` 1 +
  código numérico (8, aleatório) + dígito verificador (módulo 11). Função pura com teste.
- QR Code aponta para uma **página de demonstração** do próprio servidor
  (`/v1/demo/nfce?chave=…`, texto "Documento de demonstração, sem valor fiscal"), nunca para a
  SEFAZ.
- Protocolo simulado: `9` + 14 dígitos (ambiente de demonstração).

## R5. Emitente fictício (FR-005)

- Razão social "Coffee Shop Demonstração Ltda", nome fantasia "Coffee Shop", CNPJ com o prefixo
  `99.999.999/0001-` e dígitos verificadores calculados, IE "ISENTO-DEMONSTRAÇÃO", endereço na
  Praça dos Girassóis. Nenhum dado de empresa real; tudo em `settings` e documentado.

## R6. Segurança de texto (FR-016, constitution 1.5.0)

| Campo do cliente | Onde entra | Proteção |
|---|---|---|
| Nome | comprovante e nota | validado na 005 (2–60, sem controle); no XML, escape de `& < > " '`; no PDF, texto simples |
| Endereço (rua, setor, quadra, lote, complemento, referência) | idem | validado na 014; mesmo escape |
| Observação da personalização (023) | itens | validada na 023 (≤ 140, sem controle); mesmo escape |
| Nome do arquivo | download | **gerado pelo servidor** (`comprovante-ord_1234.pdf`, `nfce-<chave>.xml`), nunca pelo texto do cliente |

- O XML é montado só por concatenação **com escape** de cada valor (função `xmlText`), sem DTD,
  sem entidades e sem `<!DOCTYPE>`; o servidor nunca **lê** XML de fora (sem risco de XXE).
- O PDF não tem JavaScript, formulários nem links ativos (o `pdf` só gera texto e imagens).
- Caracteres de controle e invisíveis removidos antes de entrar nos arquivos.
- Consultas ao banco parametrizadas (como em todo o servidor).
- Testes maliciosos (`' OR '1'='1`, `<script>…`, `]]>`, `&xxe;`, quebras de linha, textos
  gigantes) listados para a esteira (onda 7); um teste de unidade do `xmlText` entra **agora**
  porque é a proteção em si.

## R7. Entrega dos arquivos (FR-008, FR-013, FR-015)

- `GET /orders/{id}/receipt` → `application/pdf`; `GET /orders/{id}/invoice` → JSON com a
  situação; `GET /orders/{id}/invoice/pdf` e `/invoice/xml` → arquivos. Só o dono (`404
  order_not_found`); nota ainda não emitida → `409 invoice_not_ready`.
- `Content-Disposition: attachment; filename="…"` gerado pelo servidor; `Cache-Control:
  no-store`.
- O `ApiClient` já aceita corpo binário (onda 2).
- Loading compacto no botão; falha → mensagem curta e "Tentar de novo" (FR-015).
