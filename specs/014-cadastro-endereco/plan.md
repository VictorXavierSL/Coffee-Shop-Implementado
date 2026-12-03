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
