# Implementation Plan: Comprovante do Pedido e NFC-e Simulada (onda 5)

**Branch**: `dev` (diretório `specs/018-comprovante-nota-fiscal`) | **Date**: 2026-12-03 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/018-comprovante-nota-fiscal/spec.md`

**Escopo**: quinta spec da **onda 5** (008 → 014-B → 016 → 017 → **018** → 019 → 020). O servidor
emite uma NFC-e simulada (modelo 65) na aprovação do pagamento, gera o comprovante e o DANFE em PDF e
o XML, e cancela a nota quando o pedido é cancelado ou estornado. O detalhamento (016) ganha
"Baixar comprovante" e "Nota fiscal". Traz as notas adiadas da 022-A (código do cupom) e da 023
(personalização) para os documentos. Ver research R1.

**Parada obrigatória**: depois de `/speckit-tasks` e `/speckit-analyze` da onda, pedir aprovação
antes de qualquer `/speckit-implement`.

## Summary

`FiscalIssuer` (interface) com a implementação `SimulatedFiscalIssuer` (FR-009) emite a nota fora
da transação do pagamento, com chave de acesso de 44 dígitos, QR para uma página de demonstração e
protocolo simulado; falha deixa "Em processamento" e o `InvoiceRetrier` tenta de novo (FR-012).
Os arquivos são gerados na hora pelo servidor (pacote `pdf`, **a confirmar**, A-1; XML à mão com
escape), com "Demonstração"/"SEM VALOR FISCAL" e, depois do cancelamento, a tarja "CANCELADA". O app
baixa os bytes e salva ou compartilha (`share_plus` no celular, **a confirmar**, A-2; link de
download na web, sem pacote). Mesmo contrato **1.4.0** (fatia 018).

## Technical Context

**Language/Version**: Dart ≥ 3.6 / Flutter ≥ 3.27.

**Primary Dependencies**: **novas, a confirmar**: `pdf` no servidor (A-1) e `share_plus` no app
(A-2), exceções da emenda 1.4.0.

**Storage**: migração `014_invoices.sql` ([data-model.md](data-model.md)).

**Testing**: bateria "documentos 1.4.0" ([contrato](contracts/documents-1.4.0.md), regras 1–7) contra
o servidor (conteúdo dos arquivos) e o simulador (bytes mínimos); unidade da chave de acesso (DV),
do CNPJ fictício e do `xmlText` (escape, R6); ViewModel com `FileSaver` falso. Maliciosos na
esteira: onda 7.

**Target Platform**: web e Android/iOS. **Performance Goals**: arquivo em < 1 s local.

**Constraints**: só o dono baixa (FR-013); nenhum dado de empresa real (FR-005); nome de arquivo do
servidor (FR-016); app nunca monta o documento (FR-008).

**Scale/Scope**: 1 cena alterada (`order_detail`), 5 rotas (1 de demonstração), 1 tabela nova, 1
interface de app (`FileSaver`).

## Constitution Check

*GATE*: Constitution **2.2.0**.

| Princípio | Situação |
|---|---|
| I–IV | OK. Documentos no servidor; o app só baixa e salva; botões e situação na ViewModel da `order_detail`. |
| V | OK. Arquivos e situação da nota vêm do servidor (FR-008). |
| VI | OK. Fatia 018 do 1.4.0 antes do código. |
| VII | OK. NFC-e simulada sem SEFAZ por trás do `FiscalIssuer`; o que é simulado, o emitente fictício, o que a real exige e como trocar em `docs/SIMULACOES.md` (FR-014). |
| VIII | OK. **Portão de texto (FR-016)**: research R6 lista cada campo, o escape do XML sem DTD/entidades, PDF sem conteúdo ativo, nome de arquivo do servidor, consultas parametrizadas e os testes maliciosos para a onda 7. Portão de acesso: só o dono. |
| IX | OK. Chave, CNPJ e `xmlText` puros; emissor e `FileSaver` injetados. |
| X | **Exceções previstas (emenda 1.4.0)**: `pdf` (servidor) e `share_plus` (app), gratuitos e de licença livre (Apache-2.0 / BSD-3), justificados em research A-1/A-2. Instalação **a confirmar com o dono**. |
| Moeda | OK. Valores em R$ nos documentos. |
| README | **Mudanças a refletir**: comprovante, NFC-e simulada (o que é e o que não é), variáveis `FISCAL_*`. Nenhuma divergência. |

**Resultado**: aprovado, com as exceções previstas a confirmar.

## Project Structure

```text
specs/018-comprovante-nota-fiscal/  plan.md, research.md (R1–R7, A-1, A-2), data-model.md, quickstart.md, contracts/documents-1.4.0.md, tasks.md

packages/api_contract/  openapi.yaml (Invoice, rotas de documentos), contract_suite.dart
packages/core/lib/src/  models (Invoice), repositories (DocumentRepository, DownloadedFile)
server/
├── migrations/014_invoices.sql
├── lib/src/fiscal/fiscal_issuer.dart        # interface + SimulatedFiscalIssuer
├── lib/src/fiscal/access_key.dart           # 44 dígitos + DV (pura)
├── lib/src/fiscal/xml_text.dart             # escape (pura)
├── lib/src/fiscal/nfce_xml.dart             # XML da NFC-e
├── lib/src/fiscal/pdf_documents.dart        # comprovante e DANFE (pacote pdf)
├── lib/src/fiscal/invoice_retrier.dart
├── lib/src/fiscal/document_routes.dart
└── lib/src/orders/… e payments/pix_service.dart   # emitir na aprovação; cancelar no cancelamento/estorno
lib/app/file_saver.dart                       # ShareFileSaver / WebFileSaver
lib/scenes/order_detail/                       # botões e situação da nota
```

## Ordem de implementação

1. Contrato (fatia 018) + docs + bateria falhando.
2. Servidor: migração, funções puras com testes, emissor simulado, geração dos arquivos, emissão
   na aprovação e cancelamento, retrier, rotas; simulador; bateria verde.
3. `core`: modelos e repositório.
4. App: `FileSaver`, botões no detalhamento; testes.
5. Docs, README, linha do tempo.

## A confirmar com o dono — RESPONDIDO em 2026-12-03

Todos os itens abaixo foram aprovados pelo dono como propostos (ver linha do tempo, ponto 68).

- **A-1**: pacote `pdf` no servidor.
- **A-2**: pacote `share_plus` no app (na web, download sem pacote).

## Complexity Tracking

| Violação | Por que é necessária | Alternativa recusada porque |
|---|---|---|
| `pdf` no servidor e `share_plus` no app (princípio X) | Exceção já aprovada na emenda 1.4.0 (FR-007) | PDF à mão é inviável; sem compartilhar, o arquivo fica inacessível no celular |
