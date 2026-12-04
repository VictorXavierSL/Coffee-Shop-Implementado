# Tasks: 009 — Esteira de testes dos fluxos (fim da onda 7)

**Input**: [plan.md](plan.md). Depende da 024–030 implementadas.

- [ ] T001 `TEST_CLOCK` no servidor (relógio controlável) e banco de teste próprio; variáveis de sorteio fixas documentadas
- [ ] T002 `tool/esteira.ps1` e `tool/esteira.sh`: ambiente, servidor de teste, reset, etapas em ordem, código de saída
- [ ] T003 `tool/esteira/report.dart`: relatório `.md` e `.json` com etapa, fluxo e passo que falhou
- [ ] T004 [P] `test_support/malicious_texts.dart` e `field_rules.dart` (todos os campos da FR-007) com os testes
- [ ] T005 [P] `test_support/access_matrix.dart` a partir do `openapi.yaml` (prefixos `/admin`, `/courier`, `/demo`, rotas `/me` e `/orders` do dono) e o teste de acesso negado em toda rota
- [ ] T006 [P] Fluxos de conta (005, 021)
- [ ] T007 [P] Fluxos de catálogo (006, 031)
- [ ] T008 [P] Fluxos de compra (007, 011, 014, 015, 022, 023)
- [ ] T009 [P] Fluxos de pedido (008, 016–020)
- [ ] T010 [P] Fluxos de perfil (010)
- [ ] T011 [P] Fluxos de ADM e entregador (024–030)
- [ ] T012 [P] Fluxos das inter telas (003, 004)
- [ ] T013 `.github/workflows/esteira.yml` (Postgres de serviço; push na `dev` e pull request para a `main`)
- [ ] T014 10 execuções seguidas sem falha intermitente; tempo < 15 min
- [ ] T015 README (seção "Esteira de testes" e selo) e linha do tempo
