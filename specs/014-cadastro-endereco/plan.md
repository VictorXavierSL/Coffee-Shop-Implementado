# Implementation Plan: Cadastro de Endereço — parte A (onda 2)

**Branch**: `dev` (diretório `specs/014-cadastro-endereco`) | **Date**: 2026-12-02 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/014-cadastro-endereco/spec.md`

**Escopo**: só a **014-A** (`specs/ONDAS.md`): tela de cadastro de endereço com o CEP validado pelo
**ViaCEP** (decisão do dono) e plano B, e a **obrigatoriedade no primeiro login** (FR-002 e FR-016
da 005). Ficam para depois, cada parte com plano que estende este (regra 4): exigência no carrinho
(FR-003, com a 007, onda 4), pino no mapa (FR-007, **014-B**, onda 5) e item "Endereço" no perfil
(FR-004, **014-C**, onda 6). Estende os planos da 005 e da 021-A (mesma onda).

**Parada obrigatória**: depois de `/speckit-tasks` e `/speckit-analyze`, pedir aprovação antes de
qualquer `/speckit-implement`.

## Summary

Uma cena de formulário (CEP, rua, setor, quadra, lote, complemento, referência; cidade fixa
"Palmas - TO") que preenche rua e setor pelo CEP. O servidor consulta o ViaCEP (5 s, cache de 30
dias), aceita só o município de Palmas e, com o ViaCEP fora, cai no plano B (faixa de CEPs de
Palmas, rua e setor digitados), sem tela de fora do ar. A etapa `AddressStep` entra no
`PostLoginRouter` depois do aceite dos termos: conta sem endereço não chega à Home. O seed ganha a
conta Davi Sem Endereço e endereços reais para as outras (uma no Taquaralto).

## Technical Context

**Language/Version**: Dart ≥ 3.6 / Flutter ≥ 3.27.

**Primary Dependencies**: servidor ganha o pacote `http` (oficial do Dart) para consultar o ViaCEP,
dentro da permissão do princípio X ("consulta aos serviços gratuitos de mapa e de CEP"). App: nada
novo.

**Storage**: Postgres; migração `004_address.sql` ([data-model.md](data-model.md)).

**Testing**: bateria (fatia 1.1.0) com o `SimulatedCepProvider` (sem internet); teste do
`ViaCepProvider` contra um servidor HTTP falso (resposta, `erro`, demora > 5 s); ViewModel da cena;
fluxo de primeiro login.

**Target Platform**: web e Android/iOS.

**Project Type**: app Flutter + servidor de demonstração.

**Performance Goals**: cadastro em < 1 min 30 s com o CEP em mãos (SC-004); o plano B decide em ≤ 5 s.

**Constraints**: custo zero no ViaCEP (SC-006), sem consultas em massa (cache); o app nunca chama o
ViaCEP.

**Scale/Scope**: 2 tabelas, 2 rotas, 1 cena nova, 1 etapa no `PostLoginRouter`, 1 conta nova no seed.

## Constitution Check

| Princípio | Situação |
|---|---|
| I. Camadas | ✅ Validação e ViaCEP só no servidor. |
| II. Cenas MVVM | ✅ `address_form` com os 5 papéis; etapa no `PostLoginRouter`. |
| III. DS fiel à prévia 04 | ✅ A prévia não mostra esta tela: tokens e componentes do DS (`AppTextField`, `ActionButton`). |
| IV. Componentes | ✅ Sem componente novo (reaproveita os do DS). |
| V. Servidor como fonte | ✅ O app pede ao servidor (`GET /cep/{cep}`), nunca ao ViaCEP (FR-005). |
| VI. Contrato primeiro | ✅ Fatia 1.1.0 ([contracts/address-1.1.0.md](contracts/address-1.1.0.md)). |
| VII. Integrações substituíveis (1.3.0) | ✅ `CepProvider` com `ViaCepProvider` e `SimulatedCepProvider` (plano B), por `CEP_PROVIDER`; documentado em `docs/SIMULACOES.md` com como trocar (ex.: BrasilAPI). |
| VIII. Segurança | ✅ Portão de texto: research R5 (CEP só vira URL depois de 8 dígitos). Portão de acesso: research R6. Limite de consultas de CEP por conta. |
| IX. Testabilidade | ✅ Provedor e relógio injetáveis; servidor HTTP falso para o ViaCEP. |
| X. Dependências mínimas | ✅ `http` no servidor já previsto pela emenda 1.3.0; nada no app. |
| README prevalece | ✅ Sem divergência; o README ganha o ViaCEP, o plano B e a conta Davi na entrega. |

**Resultado**: aprovado, sem exceções novas.

## Project Structure

### Documentation (this feature)

```text
specs/014-cadastro-endereco/
├── plan.md  research.md  data-model.md  quickstart.md  tasks.md
└── contracts/address-1.1.0.md
```

### Source Code (repository root)

```text
packages/api_contract/  openapi.yaml (fatia 1.1.0) · contract_suite.dart (regras 1–5)
packages/core/lib/src/  models (DeliveryAddress, CepResult, User.hasAddress/deliveryAddress) · repositories (AddressRepository)
                        api/mock_api_client.dart (rotas, com provedor simulado)
server/
├── migrations/004_address.sql
├── lib/src/address/cep_provider.dart     # CepProvider, ViaCepProvider (5 s), SimulatedCepProvider
├── lib/src/address/address_routes.dart   # GET /cep/{cep}, PUT /me/address (+ cache)
└── lib/src/seed/seed_base.dart           # endereços das contas + Davi Sem Endereço
lib/
├── app/post_login_router.dart            # + AddressStep (depois do TermsStep)
└── scenes/address_form/                  # nova (modo obrigatório; o modo edição vem na 014-C)
docs/  SIMULACOES.md (ViaCEP, faixa, plano B, como trocar), API.md, INTER_TELAS.md
README.md  ViaCEP + plano B, conta Davi, CEP_PROVIDER
```

**Structure Decision**: a mesma da 005.

## Configuração nova do servidor

| Variável | Padrão | Para quê |
|---|---|---|
| `CEP_PROVIDER` | `viacep` | `viacep` ou `simulated` (testes e demonstração sem internet) |

## Complexity Tracking

Nenhuma violação a justificar.

---

# Parte B — Confirmação do ponto no mapa (014-B, onda 5)

**Date**: 2026-12-03 | Estende a parte A acima (ONDAS.md, regra 4) e usa o `MapProvider` da
**008** ([plan da 008](../008-mapa-entrega/plan.md)), planejada logo antes na mesma onda.

## Summary (014-B)

Depois de validar os campos, o cadastro de endereço ganha um **segundo passo**: o mapa real com o
**pino** no ponto achado pelo servidor (Nominatim pela 008; sem ponto, no centro do setor ou na
loja), que o cliente **arrasta** e confirma. O servidor recalcula o **trajeto, a distância e a
taxa** a cada posição (`POST /me/address/preview`), recusa ponto fora de Palmas ("Esse ponto fica
fora de Palmas. Ajuste o pino.") e ponto sem trajeto ("Não encontramos um caminho até esse ponto.
Escolha outro."), e salva o ponto com o endereço (`pointStatus = confirmed`). Com o serviço de
mapa fora, o endereço é salvo com o ponto **a confirmar**, e o pedido pede a confirmação de novo
quando o mapa voltar. Com o CEP no plano B (sem rua), o pino é **obrigatório** (FR-009). Mesmo
contrato **1.4.0** da onda (fatia 014-B).

## Technical Context (014-B)

- Dependências: as da 008 (`flutter_map` + `latlong2`, **a confirmar**, A-1 da 008). Nenhuma outra.
- Storage: nenhuma migração nova (as colunas `latitude`, `longitude` e `point_status` já existem
  desde a `004_address`); usa `map_geocodes` e `map_routes` da `011_map` (008).
- Testing: bateria "endereço 1.4.0" ([contracts/address-1.4.0.md](contracts/address-1.4.0.md))
  contra o simulador e o servidor (`MAP_PROVIDER=simulated`); ViewModel do formulário com o passo do
  mapa. Maliciosos e acesso negado: onda 7.

## Constitution Check (014-B)

| Princípio | Situação |
|---|---|
| I–IV | OK. O passo do mapa é parte da cena `address_form` (cinco papéis); o mapa real fica na View da cena; o DS dá o `MapSummary` (008) e o pino. |
| V | OK. Ponto achado, área, trajeto, distância e taxa vêm do servidor; o app só move o pino e mostra. |
| VI | OK. Fatia 014-B do 1.4.0 antes do código. |
| VII | OK. Mesmo `MapProvider` real/simulado da 008; o plano B do endereço documentado em `docs/SIMULACOES.md`. |
| VIII | OK. Portão de texto: nenhum campo de texto novo (o ponto são dois números validados: faixa, dentro de Palmas); campos da 014-A sem mudança. Portão de acesso: só o próprio endereço (`/me`). |
| IX | OK. `PalmasArea` e `MapProvider` testáveis (008). |
| X | OK com a exceção da 008 (A-1). |
| README | Mudança a refletir: "confirme o ponto no mapa" no cadastro de endereço. |

## Project Structure (014-B)

```text
packages/api_contract/  openapi.yaml: AddressRequest.point, DeliveryAddress.point, POST /me/address/locate, POST /me/address/preview
server/lib/src/address/address_routes.dart   # locate, preview, PUT com ponto
lib/scenes/address_form/                      # passo do mapa (pino arrastável), confirmar
lib/scenes/order/                             # ponto "a confirmar" → "Confirmar ponto no mapa"
```

## A confirmar com o dono (014-B) — RESPONDIDO em 2026-12-03 (aprovados como na 008)

- Os mesmos A-1 e A-2 da 008 (pacote de mapa e serviços do OpenStreetMap).

---

# Parte C — Endereço pelo perfil (014-C, onda 6)

**Date**: 2026-12-03 | Estende as partes A e B acima; a entrada é a edição de perfil da **010**.

## Summary (014-C)

O item "Endereço" da `profile_edit` (010) abre a mesma cena `address_form` (A + B) no modo
**edição**: campos preenchidos com o endereço atual (`GET /me`), pino no ponto salvo. Salvar usa o
`PUT /me/address` existente; o endereço novo vira o dos próximos pedidos e os pedidos já feitos
mantêm o deles (as colunas de endereço do pedido são copiadas na criação, 007). Desistir (voltar)
não muda nada. **Nenhuma mudança de contrato** (fatia vazia no 1.5.0).

## Technical Context (014-C)

- Dependências e storage: nenhum.
- Testing: ViewModel da `address_form` no modo edição (preenche, salva, desiste sem salvar);
  regra nova na bateria "endereço": pedido antigo mantém o endereço depois do `PUT /me/address`.

## Constitution Check (014-C)

| Princípio | Situação |
|---|---|
| I–IV | OK. Mesma cena; o coordinator ganha a origem "perfil" (volta à edição do perfil). |
| V–VI | OK. Nada novo no contrato. |
| VIII | OK. Mesmos campos e validações da 014-A/B. |
| README | Mudança a refletir: "Endereço" também pelo perfil. |

## A confirmar com o dono (014-C)

- Nenhum item aberto.
