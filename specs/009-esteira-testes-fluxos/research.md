# Research: 009 — Esteira de testes dos fluxos (onda 9)

**Date**: 2026-12-06 | **Plan**: [plan.md](plan.md)

## R1 — Triagem das tarefas adiadas das ondas 3 a 7

Levantadas com a busca por "adiada" em todos os `specs/*/tasks.md`. As specs da onda 7 (024–030) não
adiaram testes: entregaram as baterias de contrato e as ViewModels na onda delas.

**Entram na onda 9** (viram tarefas da 009, agrupadas por assunto):

| Tarefa | O que testar | Tarefa da 009 |
|---|---|---|
| 006 T009, T016 | widgets `BeanScale`, `BeanCard`, `RatingSummary`, `ReviewTile` (texto malicioso literal, "Ainda sem avaliações") | T014 |
| 031 T006 | rota da barra subindo: 380 ms (até 450), foco no fim, volta ao contrário, 0 ms com `disableAnimations` | T014 |
| 006 T015, T022, T031 | integração: avaliações (média, paginação, nome "Carla M." sem id), favoritos (idempotência, entre contas), indicação do dia | T010 |
| 031 T012 | integração da busca (sem acento, paginação, mais pedidos primeiro, `q` de 1 e 51 caracteres → 400) | T010 |
| 006 T025 | fluxo: favoritar 2 → sair → entrar → os 2 continuam (SC-003 da 006) | T017 |
| 007 T037 | 100 reenvios da mesma `Idempotency-Key` (SC-002 da 007), estorno em 100% das aprovações com falha (SC-003), concorrência no carrinho | T011 |
| 015 T025 | último segundo do Pix (nunca as duas telas), 0 Pix ativos duplicados (SC-004 da 015), QR legível (ver A-3) | T011 |
| 022 T025 | corrida de pedidos simultâneos com o mesmo cupom (SC-004 da 022) | T011 |
| 023 T023 | preço igual do detalhe ao pedido pago em todos os cafés do seed (SC-001 da 023) | T011 |
| 016 T028, 017 T020, 020 T022 | concorrência das duas confirmações, do cancelamento e do reembolso, e das notificações | T012 |
| 008 T025 | mapa: maliciosos e acesso negado na esteira; serviço real só à mão (A-2) | T008, T009, T013 |
| 006 T037, 007 T038, 010 T019, 011 T017, 014 T032, 018 T023, 019 T018, 021 T084, 022 T025, 023 T023, 031 T025 | textos maliciosos e acesso negado das rotas de cada spec | T008, T009 |
| 011 T017 | número completo e CVV nunca no banco nem nos logs (SC-002 da 011) | T008 |
| 018 T023 | texto malicioso interpretado no PDF e no XML | T008 |

**Já entregues por outra onda** (a 009 só confere no código e fecha a marcação, T003):
007 T039; 008 T026; 015 T026, T027; 016 T029, T030, T031; 017 T021, T022, T023; 019 T019, T020,
T021; 020 T020, T021; 022 T026, T028; 023 T024, T025.

## R2 — Ponta a ponta com HTTP dentro do `flutter test`

O `flutter test` com `testWidgets` troca o `HttpClient` por um falso que responde 400. Os fluxos de
ponta a ponta **não abrem tela** (G-1), então usam `test()` comum (sem `TestWidgetsFlutterBinding`),
que deixa o `HttpClient` real funcionar. É o mesmo caminho que a bateria por HTTP do `core` já usa
(`packages/core/test/contract/server_contract_test.dart`). Se alguma ViewModel precisar do binding
(por exemplo, um `Timer` de animação), o fluxo usa `HttpOverrides.runZoned` com o cliente real.
Os fluxos ficam no app (`test/e2e/`) porque é lá que moram as ViewModels.

## R3 — Sorteios e serviços fixos (FR-004)

Tudo já existe como variável do servidor (`server/lib/src/config.dart`):

| Comportamento | Variável na esteira |
|---|---|
| Popup da indicação do dia | `RECOMMENDATION_CHANCE=0`; o fluxo da indicação liga com `1` |
| Resultado do pagamento | `PAYMENT_SIMULATION=scenarios` (cafés de cenário) e `PAYMENT_DELAY_MS=0` |
| Pix | `PIX_SETTLE_SECONDS=1`, `PIX_EXPIRY_SECONDS=5` |
| Mapa e CEP | `MAP_PROVIDER=simulated`, `CEP_PROVIDER=simulated` (A-2) |
| Tempo do hash | `BCRYPT_COST=4` (só deixa o teste rápido; a regra do hash não muda) |
| Sessão vencida | `SESSION_TTL_SECONDS=30` só no fluxo da sessão vencida (servidor próprio) |

Os produtos com pagamento sorteado (80%) nunca são usados nos fluxos que conferem o resultado.

## R4 — Campos de texto (portão 1.5.0)

Em vez de uma lista escrita à mão, que fica velha, o `field_rules.dart` **lê do `openapi.yaml` todo
campo `string` dos corpos de requisição e dos parâmetros de busca** e exige uma regra para cada um.
Campo novo sem regra faz o teste falhar. A regra diz o que se espera de cada texto malicioso:

| Regra | Quando | Exemplos de campo |
|---|---|---|
| `recusa` | formato fechado: deve dar `400 validation_error` | e-mail, CEP, código de 6 dígitos, ids, `markId`, número do cartão, validade, CVV, cor/tamanho |
| `guarda_literal` | texto livre: aceito só dentro do tamanho e devolvido **igual**, como texto | observação da bebida, comentário da avaliação, mensagem do chat, nome, complemento, referência, motivo, nota interna, nome do produto, descrição |
| `busca_literal` | busca: curinga tratado como texto, nunca traz tudo | termo da busca (031), buscas do ADM (usuários, chats, registro) |
| `neutraliza` | vai para arquivo: aparece escapado | campos que entram no PDF e no XML da 018 e no JSON da 021-B |

Toda regra também confere: nunca 500; nada de SQL ou pilha na mensagem; o texto não aparece cru no
log; nenhum outro dado mudou (contagem das tabelas antes e depois).

Specs cobertas, como pede a FR-007: 005, 006, 007, 010, 011, 014, 018, 019, 020, 021, 022, 023, 024–030
e 031.

## R5 — Matriz de acesso (portão 1.6.0)

`access_matrix.dart` lê os caminhos e métodos do `openapi.yaml` (135 caminhos hoje) e classifica:

| Grupo | Quem pode | Esperado para os outros |
|---|---|---|
| públicas (`/health`, `/auth/*`, `/legal/*`, `/categories`, `/products*`, `/catalog/*`, `/cep`, `/promotions*`, `/product-images/*`, `/avatars/*`) | todos | — |
| `/me/*`, `/orders*` | cliente dono | sem token `401`; recurso de outro cliente `404` (sem revelar que existe) |
| `/courier/*` | entregador | `403 forbidden`; entrega de outro entregador `404` |
| chat | cliente do pedido e entregador da vez | entregador antigo e outro cliente `403`/`404` |
| `/admin/*` | ADM | `403 forbidden` "Acesso negado.", gravado em `access_denials` |
| `/demo/*` | ADM (`/demo/reset` e `legal/*/publish` também pela chave) | `/demo/inbox` e `/demo/nfce` abertas |
| qualquer rota com conta em análise ou bloqueada | ninguém | `403 account_under_review` / `account_suspended` |

Caminho no `openapi.yaml` que não cai em nenhum grupo faz o teste falhar.

## R6 — Segredos

A regra do dono é nunca ler nem usar em comando o `DEMO_RESET_KEY` e o `DATABASE_PASSWORD` do
`server/.env`. Então:

- a esteira **gera uma chave de reset aleatória por rodada** e a entrega só ao servidor de teste que
  ela mesma sobe (variável de ambiente do processo) e aos testes (`ESTEIRA_RESET_KEY`); isso resolve a
  bateria por HTTP repetida, que travava no limite por IP (ponto 57 da linha do tempo);
- a senha do banco **não passa pelo script**: o servidor e os testes de integração continuam lendo o
  `server/.env` sozinhos, como já fazem hoje (`config.dart` e `server/test/support/test_db.dart`); o
  script só troca o **nome** do banco (`DATABASE_NAME=coffee_esteira`) e as variáveis de sorteio;
- no GitHub Actions, a senha do Postgres de serviço é um valor fixo só daquele contêiner descartável.

## R7 — Relatório com fluxo e passo

`dart test --reporter json` e `flutter test --machine` gravam um evento por teste. O
`tool/esteira/report.dart` junta os arquivos de cada etapa e escreve:

- `relatorio.json`: etapas (nome, tempo, passou, total), testes que falharam e, nos fluxos de ponta a
  ponta, o último passo iniciado (o `passo()` imprime `PASSO: <nome>`, que o relatório lê da saída);
- `relatorio.md`: uma tabela por etapa, ✅/❌, e para cada falha "Fluxo **X**, passo **Y**: mensagem".

## R8 — GitHub Actions

- Gatilhos: `push` na `dev`, `pull_request` para a `main` e `workflow_dispatch` com o número de
  repetições (A-4).
- Serviço `postgres:18` com usuário e banco de teste; `subosito/flutter-action` com a versão do
  Flutter fixada (a mesma da máquina, 3.50.1).
- As pastas de plataforma não estão no git (ponto 19 da linha do tempo); a esteira não precisa
  delas, porque nada abre emulador nem navegador.
- O relatório vai como artefato e o resumo `.md` entra no resumo da execução (`$GITHUB_STEP_SUMMARY`).
- Selo no README.

## R9 — Inter telas de ponta a ponta

- **Fora do ar**: o fluxo aponta o `HttpApiClient` para uma porta sem servidor; a ViewModel deve
  pedir `server_down`, e "Tentar novamente" com o servidor de pé recupera.
- **Sem internet**: um `ApiClient` que lança a falha de rede do aparelho; deve virar `no_internet`, e
  não `server_down`.
- **Erro, não encontrado e café indisponível**: pela aba Demonstração do ADM (inter tela forçada) e
  pelos códigos reais (`404 order_not_found`, `422 product_unavailable`).

## R10 — Orçamento de tempo (SC-002, < 15 min)

Medido nas últimas rodadas da onda 8: servidor ~457 testes, app ~309, `core` ~365, DS ~108. A maior
parte é o servidor com Postgres. Para caber em 15 min: `BCRYPT_COST=4`, etapas de análise primeiro
(falham rápido), e os ponta a ponta com o servidor já de pé (sem subir um por fluxo; só o fluxo da
sessão vencida sobe um servidor próprio).
