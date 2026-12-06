# Tasks: Comprovante do Pedido e NFC-e Simulada (018, onda 5)

**Input**: [plan.md](plan.md), [spec.md](spec.md), [research.md](research.md),
[data-model.md](data-model.md), [contracts/documents-1.4.0.md](contracts/documents-1.4.0.md),
[quickstart.md](quickstart.md)

**Tests**: só os que mostram que nada quebrou, mais o teste do escape do XML (é a proteção do
FR-016). Maliciosos completos, acesso negado e ponta a ponta: onda 7.

**Pré-requisito**: 016 (cena `order_detail`) e 017 (cancelamento). **Antes do implement**:
respostas do dono para A-1 e A-2.

**Parada obrigatória**: só depois do `/speckit-analyze` da onda e da aprovação do dono.

## Format: `[ID] [P?] [Story] Description`

---

## Phase 1: Setup

- [X] T001 Fatia 018 em `openapi.yaml` ([contrato](contracts/documents-1.4.0.md)): `InvoiceStatus`, `Invoice`, `Order.invoice`, rotas `receipt`, `invoice`, `invoice/pdf`, `invoice/xml`, `GET /demo/nfce`, erros `409 receipt_not_available`, `409 invoice_not_ready`; `docs/API.md`, `API_CHANGELOG.md`
- [X] T002 [P] (só com A-1) ~~`pdf` no `server/pubspec.yaml`~~ → **substituído**: o `pdf` não instala junto do `qr ^4` do Pix; gerador próprio `server/lib/src/fiscal/simple_pdf.dart`, sem dependência nova (registrado no README e em `docs/SIMULACOES.md`)
- [X] T003 [P] (só com A-2) `share_plus` no `pubspec.yaml` do app, com o comentário da exceção
- [X] T004 [P] `FISCAL_ISSUER` e `FISCAL_RETRY_SECONDS` em `.env.example` e `config.dart`, com caso no `config_test.dart`

## Phase 2: Foundational

- [X] T005 Regras 1–7 no grupo "documentos 1.4.0" de `contract_suite.dart` (falhando)
- [X] T006 `server/migrations/014_invoices.sql` e o emitente fictício no `settings` do seed (research R5)
- [X] T007 [P] Puras com testes: `access_key.dart` (44 dígitos, DV módulo 11), CNPJ fictício com DV, `xml_text.dart` (escape de `& < > " '`, remoção de controle/invisíveis; `]]>`, `&xxe;`, `<script>`) em `server/test/unit/fiscal_test.dart`
- [X] T008 [P] Modelo `Invoice` e `Order.invoice` no `core`, com casos em `models_forward_compat_test.dart`

---

## Phase 3: User Story 2 + 3 - NFC-e simulada pronta para a real (Priority: P1/P2) 🎯 MVP

- [X] T009 [US2] `FiscalIssuer` + `SimulatedFiscalIssuer` (`server/lib/src/fiscal/fiscal_issuer.dart`) e `nfce_xml.dart` (leiaute simplificado 4.00, `tpAmb = 2`, "SEM VALOR FISCAL", sem DTD)
- [X] T010 [US2] Emitir na aprovação (cartão em `order_routes.dart`, Pix em `pix_service.dart`) fora da transação do pagamento; `InvoiceRetrier` ligado no `bin/server.dart` (FR-012); upgrade do seed emite as notas dos pedidos aprovados
- [X] T011 [US2] Cancelar a nota no cancelamento (017, 016 recusado/ausente) e no estorno (007) (FR-011, 017 FR-017)
- [X] T012 [US2] `pdf_documents.dart`: DANFE NFC-e (cupom de 80 mm, QR para `/v1/demo/nfce`, tarja "CANCELADA") e a página de demonstração do QR

---

## Phase 4: User Story 1 - Baixar o comprovante (Priority: P1)

- [X] T013 [US1] Comprovante em PDF (`pdf_documents.dart`): todos os campos de FR-002, cupom (022-A), personalização e adicionais (023), "Demonstração", "Este comprovante não é documento fiscal.", e o reembolso quando cancelado (017)
- [X] T014 [US1] `document_routes.dart` com as cinco rotas (dono do pedido, nome de arquivo do servidor, `no-store`); registro em `server.dart`; bateria verde contra o servidor
- [X] T015 [P] [US1] Simulador com bytes mínimos válidos e as mesmas regras de acesso; bateria (regras 1, 3, 4, 7) verde contra o simulador
- [X] T016 [P] [US1] `core`: `DocumentRepository` e `DownloadedFile`
- [X] T017 [US1] `lib/app/file_saver.dart`: `ShareFileSaver` (celular) e `WebFileSaver` (link de download por `dart:js_interop`); escolha no `AppDependencies`
- [X] T018 [US1] Detalhamento: "Baixar comprovante" (pagamento aprovado) e "Nota fiscal" com a situação "(demonstração)" e as opções "PDF (DANFE)" e "XML"; loading compacto no botão; falha com "Tentar de novo" (FR-015)
- [X] T019 [US1] Casos em `test/scenes/order_detail_view_model_test.dart` com `FileSaver` falso (aprovado, recusado sem botões, processando, cancelada, falha)

---

## Phase 5: Polish & Cross-Cutting Concerns

- [X] T020 [P] `docs/SIMULACOES.md` (seção da nota: o que é simulado, emitente fictício, modelo, o que a emissão real exige, como trocar, FR-014), `docs/INTER_TELAS.md`, `docs/ARQUITETURA.md`
- [X] T021 README: comprovante e NFC-e de demonstração, `FISCAL_*`, contrato 1.4.0
- [X] T022 `flutter analyze` e as suítes verdes
- [X] ~~T023~~ (adiada para a onda 7) Textos maliciosos completos nos arquivos (FR-016) e acesso negado → **feita** na onda 9 (009): `malicious_text_test.dart` (XML e PDF da nota) e `access_denied_test.dart`

## Dependencies & Execution Order

- Setup → Foundational → US2/US3 → US1 → Polish.
- A 020 cria a notificação "Nota fiscal disponível" quando a nota fica `issued`.
