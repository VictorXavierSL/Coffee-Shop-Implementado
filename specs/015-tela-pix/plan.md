# Implementation Plan: Tela do Pix com QR Code e Chave Copia e Cola (onda 4)

**Branch**: `dev` (diretório `specs/015-tela-pix`) | **Date**: 2026-12-03 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/015-tela-pix/spec.md`

**Escopo**: segunda spec da **onda 4**, logo depois da 007 (usa o checkout em 3 passos, a
idempotência, os cenários de demonstração, o `PaymentInfo` e a cena `payment_result`). Notas
cruzadas (research R1): notificação "Seu Pix expira em 2 minutos" (020) → onda 5; sons (012) →
onda 8.

**Parada obrigatória**: depois de `/speckit-tasks` e `/speckit-analyze` da onda, pedir aprovação.

## Summary

Escolher Pix e tocar "Fazer pedido" cria o pedido `awaiting_payment` e uma **cobrança Pix** no
servidor, com o código "copia e cola" no formato BR Code, **impagável por construção** (chave em
domínio `.invalid`, research R2), e a **matriz do QR gerada pelo pacote `qr` no servidor** (decisão
D-A do dono, constitution 2.2.0). A cena nova `pix_payment` mostra valor, QR, código, "Copiar
código", tempo restante, "Aguardando pagamento…" e a etiqueta "Demonstração". O banco simulado
responde sozinho entre 5 e 15 s (ou já pelo atalho "Simular pagamento agora") e a tela vai sozinha
ao resultado. Prazo de 10 min, "Gerar novo Pix", "Escolher outra forma de pagamento" e retomada
depois de sair do app. Contrato continua na **1.3.0** (segunda fatia).

## Technical Context

**Language/Version**: Dart ≥ 3.6 / Flutter ≥ 3.27.

**Primary Dependencies**: **nova no servidor**: `qr` (Dart puro, BSD-3), só para a matriz do QR
(emenda 2.2.0). App: nenhuma (`Clipboard` e `AppLifecycleListener` vêm do Flutter).

**Storage**: Postgres; migração `008_pix.sql` ([data-model.md](data-model.md)).

**Testing**: bateria "pix 1.3.0" (regras 1–9 do [contrato](contracts/pix-1.3.0.md)) contra o
simulador e o servidor (com `PIX_EXPIRY_SECONDS` e `PIX_SETTLE_SECONDS` curtos); `BrCode` (CRC
com vetor conhecido, campos e tamanhos) e a matriz (`rows.length == size`) em testes de unidade;
ViewModel da `pix_payment` com relógio e consulta falsos (contagem reiniciada pelo servidor, saída
sozinha para aprovado/negado/expirado, cópia com sucesso e com falha, desistir com confirmação).

**Target Platform**: web e Android/iOS.

**Project Type**: app Flutter + servidor de demonstração.

**Performance Goals**: SC-002 ("Código copiado!" em < 0,5 s); SC-003 (resultado em até 3 s após a
confirmação: consulta a cada 2 s + `PixSettler` de 1 s).

**Constraints**: `GET` sem efeito (research R3); um Pix válido por pedido (índice único parcial);
o QR é sempre do mesmo texto do código (gerado do mesmo `String` no servidor); a tela do Pix não
usa o loading de tela inteira nem os 15 s da 007 (FR-012).

**Scale/Scope**: 1 cena nova (`pix_payment`), 2 alteradas (`order`, `cart_panel` com "Ver Pix"),
1 componente novo no DS (`PixQrCode`), 4 rotas novas e 2 alteradas, 1 tabela nova.

## Constitution Check

*GATE: checado antes da pesquisa e de novo depois do desenho.* Constitution **2.2.0**.

| Princípio | Situação |
|---|---|
| I. Camadas | OK. Código, QR, prazo e resultado no servidor; o DS só desenha a matriz recebida. |
| II. Cenas MVVM | OK. `pix_payment` com os cinco papéis; consulta e relógio atrás do `PixPaymentServer`; a navegação para o resultado é do coordinator. |
| III. DS fiel à prévia 04 | OK. A prévia só cita "Código copia e cola simulado" na forma Pix; a tela usa tokens e componentes do DS (regra 8: telas que a prévia não mostra). |
| IV. Componentes | OK. `PixQrCode` (VM + Factory + Component), exportado e no Sample App. |
| V. Servidor como única fonte | OK. Código, QR, valor, prazo, `secondsLeft` e resultado vêm do servidor. |
| VI. Contrato primeiro | OK. Fatia [pix-1.3.0](contracts/pix-1.3.0.md) e bateria antes do código; `GET /orders/{id}/pix` só lê; liquidação pelo `PixSettler`. |
| VII. Simulações documentadas | OK. `PixGateway` + `SimulatedPixGateway` (cria o código e sorteia o resultado), atalho de demonstração com `DEMO_MODE`; `docs/SIMULACOES.md` com o tempo, o prazo, a chave `.invalid` e **como trocar por um Pix real**. |
| VIII. Segurança | OK. Portão de texto: research R7 (sem campo digitado; caminho validado). Portão de acesso: research R8. |
| IX. Testabilidade | OK. `BrCode` puro; relógio, consulta e área de transferência atrás de interfaces na ViewModel. |
| X. Dependências mínimas | OK **com a emenda 2.2.0**: pacote `qr` só no servidor, justificado em research D-A. |
| Moeda e demonstração | OK. Valor em R$; recebedor "COFFEE SHOP DEMONSTRACAO", Palmas. |
| README prevalece | Refletir no README: Pix com QR e prazo, variáveis `PIX_*`, dependência `qr` do servidor. Sem divergência. |

**Resultado**: aprovado; a única exceção (pacote `qr`) está coberta pela emenda 2.2.0.

## Project Structure

### Documentation (this feature)

```text
specs/015-tela-pix/
├── spec.md
├── plan.md
├── research.md          # D-A, R1–R9
├── data-model.md        # migração 008_pix, transições, configuração
├── quickstart.md
├── contracts/
│   └── pix-1.3.0.md
└── tasks.md
```

### Source Code (repository root)

```text
packages/api_contract/   openapi.yaml (PixCharge, QrMatrix, rotas /pix); contract_suite.dart ("pix 1.3.0")
packages/core/lib/src/   models (PixCharge, QrMatrix, PendingPayment); OrderRepository (pix, renew, cancel, settle);
                         mock_api_client.dart (Pix simulado com relógio injetado)
packages/design_system/lib/src/components/pix_qr_code/   matriz → CustomPainter, quiet zone, cores fixas preto/branco nos dois temas

server/
├── pubspec.yaml                          # + qr
├── migrations/008_pix.sql
├── lib/src/payments/br_code.dart         # BrCode.build + CRC16 (puro)
├── lib/src/payments/pix_gateway.dart     # interface + SimulatedPixGateway
├── lib/src/payments/pix_settler.dart     # Timer de 1 s: liquida e expira
├── lib/src/payments/pix_routes.dart      # GET/renew/cancel + demo settle
└── lib/src/config.dart                   # PIX_*

lib/scenes/
├── pix_payment/        # nova: tela do Pix
├── order/              # Pix → pix_payment; "Ver Pix" com pendingPayment
└── cart_panel/         # aviso "Você tem um Pix aguardando pagamento"

docs/  API.md, API_CHANGELOG.md, SIMULACOES.md (Pix), DESIGN_SYSTEM.md, INTER_TELAS.md, ARQUITETURA.md
```

**Structure Decision**: a mesma das ondas anteriores.

## Ordem de implementação (para o `/speckit-tasks`)

1. Fatia 1.3.0 do Pix no contrato + docs + bateria (falhando).
2. Simulador passando a bateria.
3. Servidor: `qr`, migração, `BrCode`, gateway, `PixSettler`, rotas; bateria verde.
4. `core`: modelos e repositório.
5. DS: `PixQrCode` + Sample App.
6. App: cena `pix_payment`, ligação com `order`, `cart_panel` e `payment_result`; testes das
   ViewModels.
7. Docs e README.

## Complexity Tracking

| Exceção | Por que é necessária | Alternativa mais simples recusada porque |
|---|---|---|
| Pacote `qr` no servidor (princípio X) | gerar um QR válido exige codificação Reed-Solomon e máscaras; o pacote é puro Dart, BSD-3 e testado | codificador próprio: ≈400 linhas com risco de QR ilegível; pacote no app: contraria a preferência da spec e abre exceção no app |
