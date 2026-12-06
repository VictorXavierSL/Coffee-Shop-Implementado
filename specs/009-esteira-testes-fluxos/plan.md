# Implementation Plan: 009 — Esteira de testes dos fluxos (onda 9)

**Branch**: `dev` (diretório `specs/009-esteira-testes-fluxos`) | **Date**: 2026-12-06 | **Spec**: [spec.md](spec.md)

**Escopo**: **onda 9**, sozinha, depois da onda 8 (decisão do dono, 2026-12-04; ~~fim da onda 7~~).
Junta na esteira todos os testes que já existem, acrescenta os **testes robustos adiados das ondas 3
a 7** (integração com Postgres, concorrência, textos maliciosos, acesso negado) e os **fluxos de ponta
a ponta** de todas as specs. O teste de sincronia de som (FR-006) **já existe** (onda 8,
`packages/design_system/test/sound/sync_test.dart`) e só entra como etapa da esteira. **Sem rotas novas
no contrato** e sem mudança de dados (por isso não há `data-model.md` nem fatia de contrato).

Substitui o plano de 2026-12-04 (escrito para o fim da onda 7). As decisões G-1 e G-2 continuam.

## Summary

Um comando, `tool/esteira.ps1` (Windows) e `tool/esteira.sh` (Linux/macOS e GitHub Actions):

1. **Ambiente**: confere Flutter, Dart e Postgres; cria o banco próprio `coffee_esteira` (nunca o
   `coffee_shop` de demonstração); gera uma **chave de reset aleatória só para esta rodada** (nunca lê o
   `server/.env`, ver research R6); sobe o servidor de teste numa porta livre com `DEMO_MODE=true` e os
   sorteios fixos (research R3).
2. **Etapas, em ordem** (cada uma com tempo e resultado):
   1. `flutter analyze` (app e Sample App) e `dart analyze` (servidor, `api_contract`);
   2. Design System (inclui a **sincronia de som**, FR-006);
   3. `core` (bateria do contrato no simulador);
   4. `api_contract` (validador de respostas);
   5. servidor: unidade e integração com Postgres (inclui os **robustos adiados**);
   6. **textos maliciosos** em todos os campos (FR-007);
   7. **acesso negado** em todas as rotas restritas (portão 1.6.0);
   8. bateria do contrato **por HTTP** contra o servidor de pé, com o `/demo/reset` antes;
   9. app: ViewModels e fluxos atuais (`test/scenes`, `test/flows`);
   10. **ponta a ponta** (FR-001), contra o servidor de pé.
3. **Relatório**: `build/esteira/relatorio.md` e `relatorio.json`, com cada etapa, cada fluxo e, na
   falha, **o fluxo e o passo** que falharam (US1 cenário 2). Sai com código ≠ 0 se algo falhou.
   Opções: `-Etapa <nome>` roda só uma etapa; `-Repetir <N>` repete a esteira (SC-003).

Na nuvem, o mesmo `esteira.sh` roda no **GitHub Actions** (`.github/workflows/esteira.yml`) a cada
push na `dev` e em todo pull request para a `main` (G-2), com um Postgres de serviço; o resultado
aparece no commit e no PR, e o relatório fica como artefato da execução.

## Fluxos de ponta a ponta (FR-001)

Ficam em **`test/e2e/`** do app (o pacote que tem as ViewModels), marcados com a tag `e2e` e pulados
quando não há servidor (`ESTEIRA_API_URL` vazio). Cada fluxo usa as **ViewModels e os repositórios
reais do app contra o servidor real por HTTP** (G-1), sem abrir tela. Um passo é um `passo('nome',
() async {...})` de `test/e2e/support/passos.dart`, que grava o nome do passo no relatório; a falha
diz "Fluxo X, passo Y". Cada fluxo começa com o `/demo/reset` e usa só as contas do seed.

| Grupo (arquivo) | Fluxos | Specs |
|---|---|---|
| `conta_e2e_test.dart` | login por e-mail; por usuário; Google/Apple simulado; criar conta (com aceite); bloqueio por 5 tentativas; boas-vindas com a conta lembrada; sessão vencida → tela de senha; recuperação pela caixa de demonstração; aceite de versão nova dos termos; baixar meus dados; excluir conta | 005, 021 |
| `catalogo_e2e_test.dart` | Home → detalhes com grão e índices; favoritar e ver depois de sair e entrar; avaliações; busca (com a linha do tempo da barra) → listagem; "nenhum café encontrado" → catálogo; catálogo por categoria; indicação do dia (chance fixa) | 006, 031 |
| `compra_e2e_test.dart` | primeiro login sem endereço → cadastro (CEP pelo plano B); carrinho lateral → completo; personalizar e editar; cupom (`BEMVINDO10`, `LEVE2`); cartão novo; pagamento aprovado (Caffe Mocha), recusado (Mocha Fusi) e estornado (Caffe Panna); Pix pago e expirado | 007, 011, 014, 015, 022, 023 |
| `pedido_e2e_test.dart` | detalhamento pelas 5 etapas com o mapa em cada uma; confirmação dupla; cancelar e solicitar reembolso (100% e 90%); comprovante e nota (PDF/XML); avaliar pedido e café; notificações em ordem e contador | 008, 016–020 |
| `perfil_e2e_test.dart` | editar nome, usuário, e-mail e senha (as outras sessões caem); histórico de 10 em 10; Meus cartões (remover); Meus cupons ("Usar") | 010, 011-B, 014-C, 022-B |
| `adm_entregador_e2e_test.dart` | ADM só por senha; aba Demonstração e inter tela forçada; suspender e reativar; colocar e encerrar análise; fila de revisão com decisão; dashboard; entregador: pegar, iniciar, "Cliente recebeu", "Cliente ausente" com nova tentativa, "Recusado"; chat da entrega (e o ADM só lendo); telas de perfil em análise e bloqueado | 024–030 |
| `inter_telas_e2e_test.dart` | erro inesperado, não encontrado, café indisponível, fora do ar (servidor parado de propósito) e sem internet (cliente sem rede), com a recuperação | 003, 004 |

## Textos maliciosos (FR-007 e portão 1.5.0)

- Catálogo único: o `maliciousTexts` que já existe no `api_contract` (usado desde a 005), acrescido do
  que falta da FR-007: XML com entidade externa, `javascript:`, curingas `%` e `_`, RTL (`‮`), zero
  width e 10 000 caracteres.
- Tabela **campo → rota → regra esperada** em `server/test/support/field_rules.dart`, com todos os
  campos listados na FR-007 (tabela completa em [research.md](research.md), R4). O teste
  `server/test/integration/malicious_text_test.dart` (hoje só a 005) passa a percorrer a tabela.
- Falha se: o servidor responder 500; o texto for aceito fora da regra; outro dado mudar; o texto
  aparecer **interpretado** na resposta, nos logs, no **PDF/XML da 018** ou no **JSON da 021-B**; ou a
  busca com curinga trouxer mais do que o texto literal.

## Acesso negado (portão 1.6.0)

`server/test/support/access_matrix.dart` lê o `openapi.yaml` e monta a tabela **rota → quem pode**
pelos prefixos (`/admin`, `/courier`, `/demo`, `/me`, `/orders/{id}`, chat) e pelas exceções conhecidas
(`/demo/inbox`, `/demo/nfce`, `/demo/reset` com a chave). Para **cada** rota restrita, tenta: sem token,
cliente, outro cliente (recurso alheio), entregador, entregador antigo do pedido, conta em análise,
conta bloqueada e ADM; confere `401`/`403`/`404` pela regra e que o `403` não revela a função e entra no
`access_denials`. Uma rota nova no `openapi.yaml` sem regra na tabela **faz o teste falhar** (não passa
calada).

## Testes robustos adiados das ondas 3 a 7

Triagem de todas as tarefas marcadas como adiadas (detalhe em [research.md](research.md), R1):

| Vai para a onda 9 (tarefas desta spec) | Já foi entregue por outra onda (só fechar a marcação) |
|---|---|
| 006 T009, T015, T016, T022, T025, T031, T037 | 007 T039 (onda 5) |
| 007 T037, T038 | 008 T026 (GPS, 028) |
| 008 T025 (sem chamar o serviço real na esteira, ver A-2) | 015 T026 (onda 5), T027 (onda 8) |
| 010 T019; 011 T017; 014 T032 | 016 T029 (029), T030 (025/028), T031 (onda 8) |
| 015 T025 (sem o decodificador de QR, ver A-3) | 017 T021 (025), T022 (onda 6), T023 (onda 8) |
| 016 T028; 017 T020; 018 T023 | 019 T019 (026), T020 (021-B), T021 (onda 8) |
| 019 T018; 020 T022; 021 T084 | 020 T020 (028/029), T021 (onda 8) |
| 022 T025; 023 T023; 031 T006, T012, T025 | 022 T026 (onda 5), T028 (025); 023 T024 (onda 5), T025 (025) |

A coluna da direita **é conferida no código** na implementação (T003) antes de marcar.

## Technical Context

**Linguagem**: Dart 3.14 / Flutter 3.50 (versões da máquina; a esteira imprime as versões no relatório).
**Testes**: `package:test` (servidor, `api_contract`), `flutter_test` (app, DS, `core`).
**Banco**: Postgres 18 portátil local; na nuvem, a imagem `postgres:18` como serviço.
**Dependências novas**: **nenhuma** no app, no `core` ou no servidor (A-3 decide o único caso
possível, só de teste).
**Sorteios fixos (FR-004)**: variáveis que já existem: `RECOMMENDATION_CHANCE=0` (ou `1` no fluxo da
indicação), `PAYMENT_SIMULATION=scenarios`, `PAYMENT_DELAY_MS=0`, `PIX_SETTLE_SECONDS=1`,
`PIX_EXPIRY_SECONDS=5`, `MAP_PROVIDER=simulated`, `CEP_PROVIDER=simulated`, `BCRYPT_COST=4`.
**Prazos longos (1 h na porta, 24 h do GPS, 6 meses do chat, 90 dias dos cupons)**: ver A-1.
**Metas**: esteira completa < 15 min (SC-002); 10 execuções seguidas sem falha intermitente (SC-003).

## Constitution Check (2.3.0)

| Princípio / portão | Situação |
|---|---|
| I, II, IV | Nenhuma camada nova no app; os fluxos usam as ViewModels pelas interfaces que já existem. ✅ |
| V | Os ponta a ponta rodam contra o **servidor real**, a única fonte de dados; o simulador só nas baterias de contrato. ✅ |
| VI | Sem rota nova; a matriz de acesso é **lida do `openapi.yaml`**, então o contrato continua sendo a fonte. ✅ |
| VII | Sorteios e serviços externos fixados pelas variáveis já documentadas em `docs/SIMULACOES.md`; nada novo a simular. ✅ |
| VIII, portão 1.5.0 | Todo campo de texto das specs da FR-007 listado na tabela R4, com a regra esperada; testes maliciosos para cada um. ✅ |
| VIII, portão 1.6.0 | Toda rota restrita listada pela matriz do `openapi.yaml` (R5), com o papel exigido, o registro em `access_denials` e o teste de acesso negado. ✅ |
| IX | Cumpre a promessa do princípio ("esteira planejada como feature própria"). ✅ |
| X | Nenhuma dependência nova no app. A única possível é **só de teste** (A-3). ✅ |
| Segredos | A esteira nunca lê o `server/.env`: a chave de reset é gerada por rodada e a senha do banco de teste vem do ambiente (R6). ✅ |
| README | Seção "Esteira de testes" (comando, relatório, selo do GitHub Actions) e a onda 9 no histórico. ✅ |

## Project Structure

```text
tool/esteira.ps1, tool/esteira.sh           # o comando único (ambiente, servidor, etapas, saída)
tool/esteira/report.dart                    # junta os resultados (json do dart test) no relatório
build/esteira/                              # relatorio.md, relatorio.json, logs (fora do git)
packages/api_contract/lib/src/malicious_texts.dart   # catálogo ampliado
server/test/support/field_rules.dart        # campo → rota → regra (FR-007)
server/test/support/access_matrix.dart      # rota → quem pode (do openapi.yaml)
server/test/integration/malicious_text_test.dart     # percorre a tabela inteira
server/test/integration/access_denied_test.dart      # percorre a matriz inteira
server/test/integration/*_test.dart         # robustos adiados (reviews, favorites, search, cart, pix, ...)
test/e2e/support/passos.dart, servidor.dart # passo nomeado, cliente do servidor de pé, reset
test/e2e/*_e2e_test.dart                    # sete grupos de fluxos
packages/design_system/test/...             # widgets adiados (006 T009, T016; 031 T006 no app)
.github/workflows/esteira.yml
```

## Decidido com o dono (2026-12-04)

- **G-1**: ponta a ponta pelas **ViewModels e repositórios do app contra o servidor real por HTTP**,
  sem abrir tela; o desenho segue coberto pelos testes de widget do DS.
- **G-2**: a esteira roda no GitHub Actions **a cada push na `dev`** e **em cada pull request para a
  `main`**.

## A confirmar com o dono — RESPONDIDO (2026-12-06)

O dono aprovou as quatro recomendações: **A-1** sem `TEST_CLOCK`, com as datas recuadas no banco de
teste; **A-2** mapa e CEP reais só à mão (`servico-real`); **A-3** QR conferido sem pacote novo;
**A-4** `-Repetir 10` local e um workflow manual no GitHub Actions. O texto abaixo fica como registro.

- **A-1 — Prazos longos sem `TEST_CLOCK`.** O plano antigo pedia um relógio controlável no servidor,
  mas o servidor usa a hora atual em **136 lugares** (e o `now()` do Postgres nas consultas). Trocar
  tudo é arriscado só para teste. **Recomendado**: sem `TEST_CLOCK`; os prazos curtos usam as variáveis
  que já existem (Pix, sessão) e os longos (1 h, 24 h, 6 meses, 90 dias) são testados **recuando as
  datas direto no banco de teste** e chamando a varredura. Nenhum código de produção muda.
- **A-2 — Serviço de mapa e CEP reais (008 T025).** Chamar OSRM, Nominatim e ViaCEP a cada push é
  instável e vai contra a política de uso deles. **Recomendado**: a esteira usa sempre o plano B
  (`simulated`); o teste com o serviço real fica numa tag `servico-real`, rodada **só à mão**
  (`-Etapa servico-real`).
- **A-3 — Leitura do QR do Pix por um decodificador (015 T025, SC-001).** Precisa de um pacote
  decodificador como **dependência só de teste** do servidor. **Recomendado**: não acrescentar
  pacote; conferir o QR gerando a matriz de novo pelo próprio `qr` e comparando com a matriz que o app
  desenha, e conferir o "copia e cola" pelo formato EMV com CRC. A alternativa é aceitar uma
  dependência só de teste (exceção a registrar).
- **A-4 — Como provar o SC-003 (10 execuções sem falha intermitente).** A esteira inteira leva até 15
  min; 10 seguidas levam até 2,5 h. **Recomendado**: `-Repetir 10` local, rodado uma vez no fim da
  onda, e um workflow manual (`workflow_dispatch`) no GitHub Actions para repetir quando quiser; o
  push comum roda uma vez só.
