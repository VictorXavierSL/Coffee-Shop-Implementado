# Data Model: Comprovante e NFC-e Simulada (018, onda 5)

## Servidor — migração `014_invoices.sql`

```sql
CREATE SEQUENCE invoice_number_seq START 1;

CREATE TABLE invoices (
  id               TEXT PRIMARY KEY,                     -- 'nf_' + aleatório
  order_id         TEXT NOT NULL UNIQUE REFERENCES orders (id) ON DELETE CASCADE,
  number           INTEGER NULL,                          -- da sequência, ao emitir
  series           INTEGER NOT NULL DEFAULT 1,
  access_key       TEXT NULL CHECK (access_key ~ '^\d{44}$'),
  protocol         TEXT NULL,
  environment      TEXT NOT NULL DEFAULT 'demo' CHECK (environment = 'demo'),
  status           TEXT NOT NULL CHECK (status IN ('processing','issued','cancelled')),
  issued_at        TIMESTAMPTZ NULL,
  cancelled_at     TIMESTAMPTZ NULL,
  cancel_reason    TEXT NULL CHECK (cancel_reason IN ('order_cancelled','refunded')),
  attempts         INTEGER NOT NULL DEFAULT 0,
  created_at       TIMESTAMPTZ NOT NULL
);
CREATE INDEX invoices_pending_idx ON invoices (created_at) WHERE status = 'processing';
```

Os arquivos (PDF e XML) são **gerados na hora** a partir do pedido e da nota (dados do momento da
compra), não guardados: o mesmo pedido gera sempre o mesmo conteúdo (FR-010).

`settings`: emitente fictício (`fiscal_company_name`, `fiscal_trade_name`, `fiscal_cnpj`,
`fiscal_ie`, `fiscal_address`).

## Configuração

| Variável | Padrão | Uso |
|---|---|---|
| `FISCAL_ISSUER` | `simulated` | emissor (FR-009) |
| `FISCAL_RETRY_SECONDS` | `30` | nova tentativa da emissão (FR-012) |

## Contrato (1.4.0, fatia 018) — ver [contracts/documents-1.4.0.md](contracts/documents-1.4.0.md)

- `Invoice { status: processing | issued | cancelled, number, series, accessKey, issuedAt,
  cancelledAt }`.
- `Order.invoice: Invoice|null` (resumo, para o botão "Nota fiscal").

## Core

- `Invoice`; `DocumentRepository.receipt(orderId)`, `invoice(orderId)`, `invoicePdf`,
  `invoiceXml` → `DownloadedFile { bytes, fileName, mimeType }`.

## App

- `FileSaver` (interface em `lib/app/`): `ShareFileSaver` (celular, `share_plus`, A-2) e
  `WebFileSaver` (web, link de download por `dart:js_interop`); fake nos testes.
