# Implementation Plan: Esteira de testes dos fluxos — fim da onda 7

**Branch**: `dev` (diretório `specs/009-esteira-testes-fluxos`) | **Date**: 2026-12-04 | **Spec**: [spec.md](spec.md)

**Escopo**: última da onda 7 (decisão do dono, 2026-12-03), depois da 024–030. Junta os testes que
já existem, acrescenta os **robustos adiados das ondas 3 a 6** (integração, textos maliciosos,
acesso negado, ponta a ponta) e os fluxos de ponta a ponta de todas as specs. O teste de sincronia
de som (FR-006) fica para a onda 8, com a 012. Sem rotas novas no contrato.

## Summary

Um comando (`tool/esteira.ps1` no Windows e `tool/esteira.sh` no Linux/macOS e na nuvem):

1. confere o ambiente (Flutter, Dart, Postgres) e sobe o servidor de teste num banco próprio
   (`coffee_shop_test`), com `DEMO_MODE=true`, sorteios fixos (`RECOMMENDATION_CHANCE=0`, Pix e
   pagamento pelos cenários fixos por produto) e os dados restaurados (`/demo/reset`);
2. roda, em ordem: `flutter analyze` → testes do DS → do core (com a bateria de contrato no
   simulador) → do `api_contract` → do servidor (com a bateria por HTTP) → do app (ViewModels) →
   **textos maliciosos** → **acesso negado** → **fluxos de ponta a ponta**;
3. gera o relatório `build/esteira/relatorio.md` (e `.json`) com cada etapa e cada fluxo, e, em caso
   de falha, o fluxo e o **passo** que falhou; sai com código ≠ 0.

Na nuvem, o mesmo script roda pelo **GitHub Actions** (`.github/workflows/esteira.yml`) a cada push
na `dev` e em cada pull request para a `main`, com um Postgres de serviço; o resultado aparece no
envio.

## Fluxos de ponta a ponta (FR-001)

Cada fluxo é uma sequência de **passos nomeados** que usa as mesmas ViewModels e repositórios do app
contra o **servidor real por HTTP** (ver G-1), conferindo o estado visível de cada tela (textos,
botões, inter telas) e o banco no fim:

| Grupo | Fluxos |
|---|---|
| Conta (005, 021) | login por e-mail, por usuário, Google/Apple simulado, cadastro, bloqueio por tentativas, boas-vindas com conta lembrada, sessão vencida, recuperação pela caixa de demonstração, aceite dos termos, baixar dados, excluir conta |
| Catálogo (006, 031) | Home → detalhes com índices, favoritar, avaliações, busca com a barra subindo, "nenhum café encontrado", catálogo por categoria |
| Compra (007, 015, 022, 023, 011, 014) | endereço, carrinho lateral → completo, personalizar, cupom, pagamento aprovado, recusado e estornado, Pix pago e expirado, cartão novo |
| Pedido (008, 016–020) | mapa, detalhamento com confirmação dupla, cancelar e reembolso, comprovante e nota, avaliar pedido e café, notificações |
| Perfil (010) | editar perfil, histórico, meus cartões e cupons |
| ADM e entregador (024–030) | ADM só por senha, aba Demonstração, suspender e reativar, análise, fila de revisão, dashboard, entregador (recebeu, ausente com nova tentativa, recusado), chat, telas de perfil em análise e bloqueado |
| Inter telas (003, 004) | erro, não encontrado, fora do ar, sem internet |

## Textos maliciosos (FR-007)

Um catálogo único `test_support/malicious_texts.dart` (SQL, `<script>`, XML/entidades, `\r\n`,
`\u0000`, `‮` e outros invisíveis, 10 000 caracteres, curingas `%`/`_`, `javascript:`) aplicado
**a cada campo de texto** listado na FR-007, por uma tabela `campo → rota → regra esperada`. Falha
se o texto for aceito fora da regra, se mudar outro dado, ou se aparecer interpretado na resposta,
no PDF/XML da 018 ou no JSON da 021-B.

## Acesso negado (portão 1.6.0 da constitution)

Tabela `rota → quem pode` gerada a partir do `openapi.yaml` (prefixos `/admin`, `/courier`, `/demo` e as rotas do dono): para cada rota,
tenta sem token, com cliente, com outro cliente, com entregador, com entregador antigo e com ADM, e
confere `401`/`403`/`404` conforme a regra.

## Technical Context

**Dependências novas**: nenhuma no app (ver G-1). Na nuvem: GitHub Actions com `postgres:16`.
**Sorteios fixos (FR-004)**: variáveis de ambiente do servidor já existentes (`RECOMMENDATION_CHANCE`,
cenários de pagamento por produto) e um relógio controlável (`TEST_CLOCK`) para os prazos (Pix 2
min, 1 h na porta, 24 h, 6 meses).
**Meta**: esteira completa < 15 min (SC-002); 10 execuções seguidas sem falha intermitente (SC-003).

## Constitution Check

| Princípio | Situação |
|---|---|
| IX | Integra os testes de cada spec; acrescenta ponta a ponta, maliciosos e acesso negado. |
| VIII | Os dois portões (texto 1.5.0 e acesso 1.6.0) viram testes automáticos em toda rota. |
| X | Nenhuma dependência nova no app. |
| README | Seção "Esteira de testes": o comando, o relatório e o selo do GitHub Actions. |

## Project Structure

```text
tool/esteira.ps1, tool/esteira.sh          # o comando único
tool/esteira/report.dart                   # relatório md/json com fluxo e passo
test_support/malicious_texts.dart          # catálogo de textos maliciosos
test_support/field_rules.dart              # campo → rota → regra
test_support/access_matrix.dart            # rota → quem pode (do openapi.yaml)
e2e/flows/*.dart                           # fluxos de ponta a ponta por grupo
server/lib/src/config.dart                 # TEST_CLOCK
.github/workflows/esteira.yml
```

## Decidido com o dono (2026-12-04)

- **G-1**: ponta a ponta pelas **ViewModels e repositórios do app contra o servidor real por HTTP**,
  sem abrir tela; o desenho segue coberto pelos testes de widget do DS.
- **G-2**: a esteira roda no GitHub Actions **a cada push na `dev`** e **em cada pull request para a
  `main`**.
