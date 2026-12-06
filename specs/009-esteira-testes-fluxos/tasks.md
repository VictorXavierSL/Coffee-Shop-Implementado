# Tasks: 009 — Esteira de testes dos fluxos (onda 9)

**Input**: [plan.md](plan.md), [research.md](research.md), [quickstart.md](quickstart.md).
Depende das ondas 1 a 8 implementadas. Substitui a lista de 2026-12-04 (fim da onda 7).

**Antes do implement**: A-1 a A-4 respondidas em 2026-12-06 (todas as recomendadas); falta só a
aprovação do implement (regra do ponto 44).

**Formato**: `[P]` = pode rodar em paralelo com as outras `[P]` da mesma fase; `[USn]` = história da spec.

## Fase 1 — Preparação

- [X] T001 `build/esteira/` no `.gitignore`; variáveis de sorteio da esteira documentadas em `docs/SIMULACOES.md` (research R3)
- [X] T002 Banco `coffee_esteira`: criação e migração pelo `bin/migrate.dart` com `DATABASE_NAME`, sem tocar no `coffee_shop` (quickstart cenário 3)
- [X] T003 Conferir no código as tarefas adiadas já entregues por outras ondas (research R1, segunda lista) e marcar cada uma no `tasks.md` da sua spec com "feita na onda N"; o que não estiver feito vira tarefa aqui

## Fase 2 — O comando e o relatório (US1, P1)

- [X] T004 [US1] `tool/esteira/report.dart`: lê os eventos `--reporter json` / `--machine` de cada etapa e o `PASSO:` dos fluxos; escreve `relatorio.json` e `relatorio.md` com etapa, tempo, ✅/❌ e "Fluxo X, passo Y" (R7); teste do próprio relatório com uma saída falsa
- [X] T005 [US1] `tool/esteira.ps1`: confere o ambiente, gera a chave de reset da rodada (R6), sobe o servidor de teste numa porta livre com as variáveis da R3, roda as 10 etapas em ordem, desliga o servidor mesmo na falha, chama o relatório e sai com o código certo; opções `-Etapa` e `-Repetir`
- [X] T006 [P] [US1] `tool/esteira.sh` com o mesmo comportamento (opções `--etapa` e `--repetir`)
- [X] T007 [US1] `test/e2e/support/`: `passos.dart` (passo nomeado), `servidor.dart` (URL do servidor de pé por `ESTEIRA_API_URL`, reset com `ESTEIRA_RESET_KEY`, login das contas do seed); sem servidor, os testes da tag `e2e` são pulados

## Fase 3 — Portões de segurança (FR-007, portões 1.5.0 e 1.6.0)

- [X] T008 [P] Textos maliciosos: ampliar o `maliciousTexts` do `api_contract` (R4); `server/test/support/field_rules.dart` lendo os campos `string` do `openapi.yaml` com uma regra para cada um (`recusa`, `guarda_literal`, `busca_literal`, `neutraliza`); `malicious_text_test.dart` percorrendo a tabela inteira; conferir PDF/XML (018 T023), JSON da 021-B, logs, contagem das tabelas e o número completo/CVV fora do banco e dos logs (011 T017). Fecha 006 T037, 007 T038, 010 T019, 011 T017, 014 T032, 018 T023, 019 T018, 021 T084, 022 T025, 023 T023 (parte dos textos), 031 T025
- [X] T009 [P] Acesso negado: `server/test/support/access_matrix.dart` lendo o `openapi.yaml` (R5); `access_denied_test.dart` com sem token, cliente, outro cliente, entregador, entregador antigo, em análise, bloqueada e ADM em toda rota restrita; `403` sem revelar a função e gravado em `access_denials`; caminho sem grupo falha. Fecha a parte de acesso das mesmas tarefas da T008 e 008 T025

## Fase 4 — Testes robustos adiados (integração com Postgres)

- [X] T010 [P] Catálogo: `server/test/integration/reviews_test.dart` (006 T015), `favorites_test.dart` (006 T022), `recommendation_test.dart` (006 T031), `search_test.dart` (031 T012)
- [X] T011 [P] Compra: `idempotency_test.dart` (100 reenvios, 007 T037 / SC-002), estorno em 100% das aprovações com falha (007 SC-003), concorrência no carrinho; `pix_race_test.dart` (último segundo, 0 Pix duplicados, QR pela decisão A-3; 015 T025); `coupon_race_test.dart` (022 T025 / SC-004); `price_consistency_test.dart` em todos os cafés do seed (023 T023 / SC-001)
- [X] T012 [P] Pedido: concorrência das duas confirmações (016 T028), do cancelamento e do reembolso (017 T020) e das notificações (020 T022)
- [X] T013 [P] Prazos longos pela decisão A-1 (1 h na porta, 24 h do GPS, 6 meses do chat, 90 dias dos cupons) e o teste `servico-real` do mapa e do CEP, fora da esteira normal (A-2, 008 T025)
- [X] T014 [P] Widgets adiados: `bean_scale_test.dart` e `bean_card_test.dart` (006 T009), `RatingSummary` e `ReviewTile` com texto malicioso literal (006 T016) no DS; `test/app/search_bar_rise_route_test.dart` (031 T006)

## Fase 5 — Fluxos de ponta a ponta (FR-001, SC-001)

- [X] T015 [P] [US1] `test/e2e/conta_e2e_test.dart` (005, 021)
- [X] T016 [P] [US1] `test/e2e/catalogo_e2e_test.dart` (006, 031)
- [X] T017 [P] [US1] Favoritos entre sessões dentro do grupo de catálogo (006 T025 / SC-003 da 006)
- [X] T018 [P] [US1] `test/e2e/compra_e2e_test.dart` (007, 011, 014, 015, 022, 023)
- [X] T019 [P] [US1] `test/e2e/pedido_e2e_test.dart` (008, 016–020)
- [X] T020 [P] [US1] `test/e2e/perfil_e2e_test.dart` (010, 011-B, 014-C, 022-B)
- [X] T021 [P] [US1] `test/e2e/adm_entregador_e2e_test.dart` (024–030)
- [X] T022 [P] [US1] `test/e2e/inter_telas_e2e_test.dart` (003, 004; R9)
- [X] T023 [US1] Conferir a cobertura: cada item da FR-001 aponta para um fluxo (tabela no fim deste arquivo); SC-001 = 100%

## Fase 6 — Automático a cada envio (US2, P2)

- [X] T024 [US2] `.github/workflows/esteira.yml`: push na `dev`, PR para a `main`, `workflow_dispatch` com repetições (A-4); `postgres:18` de serviço; Flutter 3.50.1 fixado; relatório como artefato e no resumo (R8)
- [ ] T025 [US2] Conferir no GitHub: um push mostra o resultado no commit; uma alteração que quebra um fluxo, numa branch de teste, deixa o envio reprovado (US2 teste independente); apagar a branch de teste

## Fase 7 — Fechamento

- [X] T026 SC-002 e SC-003: esteira completa < 15 min e `-Repetir 10` sem falha intermitente; anotar os tempos no relatório e aqui
  - **Feita em 2026-12-06.** Esteira completa: 10 min 6 s. `-Repetir 10`: **10 de 10 rodadas passaram**
    (1.881 testes por rodada, 125 min no total). Tempos: 15 min 23 s, 16 min 1 s, 11 min 38 s,
    10 min 51 s, 11 min 23 s, 10 min 26 s, 10 min 41 s, 13 min 52 s, 11 min 52 s e 11 min 1 s. As
    rodadas 1 e 2 passaram de 15 min porque o computador estava ocupado com outro trabalho na mesma
    hora (a análise levou 141 s, contra 8 s com a máquina livre).
  - A primeira tentativa do `-Repetir 10` falhou na rodada 3: `500` no reset da demonstração por um
    deadlock com a emissão das notas do seed. A correção foi feita em `SeedBase.reset`, que tenta de
    novo quando dá deadlock, com o teste `server/test/integration/demo_reset_race_test.dart`.
- [X] T027 Docs: README (seção "Esteira de testes" com o comando, o relatório e o selo; onda 9 nas ondas e no histórico), `ARQUITETURA_E_PROCESSO.md` (a esteira no processo), `docs/SIMULACOES.md`; `specs/ONDAS.md` (checklist da onda 9); linha do tempo

## Dependências

Fase 1 → Fase 2 → (Fases 3, 4 e 5 em paralelo; a 5 precisa da T007) → Fase 6 → Fase 7.
Total: **27 tarefas**.

## Cobertura da FR-001 (T023, conferida em 2026-12-06)

Todos os itens têm fluxo automatizado (SC-001 = 100%). Arquivo → grupo → fluxo; rodada local: **50/50**.

| Item da FR-001 | Arquivo | Fluxo |
|---|---|---|
| login por e-mail | `conta_e2e_test.dart` | login por e-mail (pelo `LoginViewModel`) |
| login por usuário | `conta_e2e_test.dart` | login por nome de usuário |
| Google/Apple simulado | `conta_e2e_test.dart` | Google e Apple simulados |
| criação de conta + aceite dos termos | `conta_e2e_test.dart` | cadastro com aceite |
| bloqueio por tentativas | `conta_e2e_test.dart` | bloqueio (5 erradas → 429) |
| boas-vindas com a conta lembrada | `conta_e2e_test.dart` | boas-vindas |
| sessão vencida | `conta_e2e_test.dart` | sessão encerrada por troca de senha em outro aparelho → 401 (o vencimento por relógio de 24 h fica nos testes do servidor e do simulador; esperar 24 h de verdade não cabe na esteira) |
| recuperação de senha pela caixa de demonstração | `conta_e2e_test.dart` | recuperação pelo código da caixa |
| aceite de versão nova da privacidade | `conta_e2e_test.dart` | nova versão → 403 → aceitar |
| baixar dados e excluir conta | `conta_e2e_test.dart` | exportar JSON; excluir conta |
| Home → detalhes com índices | `catalogo_e2e_test.dart` | Home → detalhes com grão e índices |
| favoritar (entre sessões, T017) | `catalogo_e2e_test.dart` | favoritar e ver de novo depois de sair e entrar |
| avaliações | `catalogo_e2e_test.dart` | avaliações dos cafés |
| busca, listagem, "nenhum café encontrado", por categoria | `catalogo_e2e_test.dart` | busca → listagem…; a barra subindo é visual e fica no `search_bar_rise_route_test.dart` (T014) |
| indicação do dia (chance fixa, FR-004) | `catalogo_e2e_test.dart` | indicação do dia |
| cadastro de endereço | `compra_e2e_test.dart` | primeiro login sem endereço → cadastro |
| carrinho lateral → completo, personalizar | `compra_e2e_test.dart` | carrinho lateral → completo, com personalização |
| aplicar cupom | `compra_e2e_test.dart`, `perfil_e2e_test.dart` | cupom no pedido (LEVE2); Meus cupons → "Usar" |
| pagamento aprovado, recusado, estornado | `compra_e2e_test.dart` | cartão novo e aprovado; recusado; estornado |
| Pix pago e expirado | `compra_e2e_test.dart` | Pix pago; Pix expirado (prazo de 8 s da esteira) |
| mapa de entrega | `pedido_e2e_test.dart` | detalhamento pelas 5 etapas, com o mapa |
| confirmação dupla | `pedido_e2e_test.dart` | confirmação dupla da entrega |
| cancelar e solicitar reembolso | `pedido_e2e_test.dart` | cancelar antes do preparo + reembolso; depois do preparo |
| comprovante e nota | `pedido_e2e_test.dart` | comprovante e nota (PDF e XML) |
| avaliar pedido e café | `pedido_e2e_test.dart` | avaliar o pedido e o café |
| notificações | `pedido_e2e_test.dart` | notificações em ordem e o contador |
| perfil (nome, usuário, e-mail, histórico, cartões, endereço) | `perfil_e2e_test.dart` | 5 fluxos |
| telas de erro, não encontrado, fora do ar, sem internet, indisponível | `inter_telas_e2e_test.dart` | 4 fluxos com falhas de verdade (porta fechada, nome que não resolve, 404, indisponível, forçada pelo ADM) |
| ADM só por senha | `adm_entregador_e2e_test.dart` | ADM entra só com senha e nunca é lembrado |
| suspender e reativar; colocar e encerrar análise | `adm_entregador_e2e_test.dart` | 2 fluxos |
| telas de perfil em análise e bloqueado | `adm_entregador_e2e_test.dart` | contas do seed |
| fila de revisão | `adm_entregador_e2e_test.dart` | "Cliente ausente" → fila → "esperar nova tentativa" |
| dashboard | `adm_entregador_e2e_test.dart` | dashboard e status do servidor |
| entregador: Cliente recebeu, ausente com nova tentativa, Recusado | `adm_entregador_e2e_test.dart` | 3 fluxos |
| chat da entrega | `adm_entregador_e2e_test.dart` | chat (o ADM só lê) |
| aba Demonstração | `adm_entregador_e2e_test.dart` | inter tela forçada |
