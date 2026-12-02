---
name: ondas-specs
description: Reanalisa as specs do Coffee Shop (Mobile II) e as encaixa nas ondas de implementação de specs/ONDAS.md, encaixa specs novas (ex.: perfil de ADM) e procura incompatibilidades entre specs (dependências em ciclo, "feita junto" que não fecha, notas cruzadas sem onda, regras contraditórias). Use quando o usuário pedir para reorganizar as specs, encaixar uma spec nova numa onda, conferir consistência entre specs ou saber em que onda está uma spec.
---

# Ondas das specs — Coffee Shop (Mobile II)

A ordem de implementação mora em **`specs/ONDAS.md`**. A numeração das specs é só a ordem em que
foram escritas. Esta skill mantém o `ONDAS.md` e as specs coerentes entre si.

## Regras permanentes do usuário (valem aqui também)

- O **README.md prevalece**; a constitution (`.specify/memory/constitution.md`) prevalece sobre
  preferências.
- **Divergências e decisões importantes se perguntam** (AskUserQuestion), nunca se decidem
  sozinho. Mudar uma spec de onda, dividir uma spec em partes, desfazer um ciclo trocando uma
  dependência ou criar uma onda nova são decisões importantes: **proponha e pergunte antes de
  editar**.
- Trabalho só na branch `dev`; **não** commitar nem dar push sem pedido explícito.
- Depois de mudar algo, ofereça registrar na `/linha-do-tempo`.

## Parar antes do implement (OBRIGATÓRIO)

- Esta skill **nunca** roda nem sugere rodar direto o `/speckit-implement`. O ciclo que ela
  conduz ou indica vai **até** `/speckit-tasks` → `/speckit-analyze` e **para ali**.
- Ao chegar nesse ponto, **peça aprovação** (AskUserQuestion) antes de qualquer implementação,
  mostrando: a onda e a spec (ou parte), quantas tarefas o `tasks.md` tem, o que será instalado
  ou executado (Flutter, Dart, Postgres, pacotes, scripts) e o que pode ser bloqueado.
- Motivo (decisão do usuário, 2026-12-02): nesta máquina o usuário **não tem acesso de
  administrador**. Uma implementação sem aprovação pode gastar tokens só tentando contornar
  bloqueios (instaladores, PATH, política de execução, permissões).
- Se um comando for bloqueado por falta de permissão, **pare e informe** o bloqueio e o comando;
  não tente caminhos alternativos para contorná-lo sem pedir.
- No modo `onda <N>`, a "próxima spec a planejar" termina em "pronta para pedir aprovação do
  implement", nunca em "implementar".

## Modos

- **Sem argumento** ou `analisar`: faça a análise completa (passos 1–4) e mostre o relatório.
  **Não edite nada** sem a aprovação do usuário.
- `encaixar: <spec ou pasta>`: encaixe uma spec nova (ou várias) nas ondas (passos 1, 2 e 5).
- `onda <N>`: mostre o que entra na onda N, as partes, as notas cruzadas que caem nela (regra 3)
  e a próxima spec a planejar.
- `onde <NNN>`: diga em que onda (e parte) está a spec NNN e de quais ondas ela recebe notas.

## Passos

### 1. Ler o estado

- Ler `specs/ONDAS.md` inteiro (regras, ondas, partes, dependências, ideias fora do escopo).
- Ler a constitution (versão atual e princípios V, VI, VIII, IX, X e o portão de segurança de
  texto).
- Para cada `specs/NNN-*/spec.md`, extrair:
  - a linha `**Onda**:` do cabeçalho (toda spec MUST ter uma);
  - a seção Assumptions: linhas "Depende de/da/das …" e "Entra como …";
  - as **notas cruzadas**: trechos "(0NN) …" dentro de FRs, cenários e tabelas
    (`grep -n "(0[0-9][0-9])"`);
  - os itens "fora do escopo".
- Conferir se há `plan.md`/`tasks.md` em alguma pasta (spec já planejada não muda de onda sem
  perguntar).

### 2. Montar o grafo

- Nó = spec ou parte (ex.: 014-A). Aresta X → Y = "X depende de Y" (das Assumptions) ou "X
  precisa de uma tela/dado que só existe em Y".
- A onda de cada nó deve ser **maior ou igual** à de todas as suas dependências.
- A 001 e a 002 estão em todas as ondas (regra 2: contrato primeiro, em fatias).

### 3. Procurar incompatibilidades

Liste cada achado com arquivo e linha (`specs/NNN-x/spec.md:LL`):

1. **Ciclos** de dependência (ex.: A depende de B e B depende de A).
2. **Dependência para frente**: spec ou parte numa onda anterior à de algo de que depende.
3. **"Feita junto"/"Entra como"** que contradiz a onda do cabeçalho ou o `ONDAS.md`.
4. **Spec sem `**Onda**`**, ou onda do cabeçalho diferente da do `ONDAS.md`.
5. **Notas cruzadas órfãs**: "(0NN)" que aponta para spec inexistente.
6. **Regras contraditórias** entre specs sobre o mesmo assunto: valores (prazos, limites,
   caracteres, percentuais, R$), formas de pagamento, quem pode o quê, o que é guardado, textos de
   mensagem do catálogo da 004 diferentes do texto na spec de origem. Compare especialmente:
   - limites de texto (250 da 019/006, 100 da 023, 4–20 do cupom da 022);
   - dinheiro (removido; só Pix, crédito e débito);
   - cartão (só mascarado: 007 FR-012, 011, 021);
   - reembolso (017) × cupom (022) × adicionais (023);
   - fora do escopo de uma spec × requisito de outra (ex.: 010 × 021 já resolvido).
7. **Tabelas transversais desatualizadas**: catálogo de loading/erros da 004, locais de som da
   012 (FR-012), marcos de animação da 012 (FR-014), transições da 013, fluxos da esteira da 009
   (FR-001 e FR-007), contrato da 001 (FR-005) e seed/servidor da 002 (FR-012) — toda spec nova
   com telas, erros, animações, rotas ou texto livre deve aparecer nelas.
8. **Constitution**: requisito que fere um princípio sem exceção registrada (ex.: pacote novo ×
   princípio X), ou campo de texto sem FR de segurança de texto (portão 1.5.0).
9. **Textos velhos**: referências a intervalos de specs que não valem mais (ex.: "features
   005–008"), ou à numeração como ordem de implementação.

### 4. Relatório

Mostre, em português e de forma curta:

- tabela de achados: nº, tipo (1–9), onde, problema, correção proposta;
- a tabela de ondas atual e, se for o caso, a **proposta** de tabela nova (com o motivo de cada
  mudança);
- perguntas ao usuário para cada decisão importante (AskUserQuestion, opção recomendada
  primeiro).

Só depois das respostas, edite.

### 5. Encaixar uma spec nova

1. Ler a spec nova e listar do que ela depende e o que ela muda nas outras.
2. Propor a onda: a **primeira onda** em que todas as dependências já existem. Se ela só
   acrescenta algo a uma tela de outra onda, as notas cruzadas seguem a regra 3. Se for um bloco
   grande e independente (ex.: perfil de ADM), propor uma **onda nova** depois da última que ela
   usa.
3. Se a spec tiver pedaços que dependem de ondas diferentes, propor **partes** (A, B…) com o que
   entra em cada uma.
4. Perguntar ao usuário. Depois de aprovado:
   - adicionar a linha `**Onda**: N — ver [ONDAS.md](../ONDAS.md)` logo abaixo de `**Status**`;
   - atualizar `specs/ONDAS.md` (tabela de ondas, partes e dependências que mudaram);
   - atualizar a lista de ondas do `CLAUDE.md`;
   - atualizar as tabelas transversais (passo 3, item 7) com as notas "(NNN)" da spec nova;
   - conferir de novo os itens 1–5 do passo 3.

### 6. Ao editar

- Manter o estilo das specs: português, MUST/MUST NOT, decisões substituídas riscadas com
  `~~antiga~~ → nova (data, motivo)`.
- Não renumerar specs.
- Não apagar decisões; registrar a troca.
- Validar no fim: toda spec tem `**Onda**`, nenhum ciclo, nenhuma dependência para frente,
  nenhum "feita junto" contraditório.
- Reportar o que mudou, o que ficou pendente e lembrar que nada foi commitado.

## Ideias fora do escopo

O `ONDAS.md` guarda ideias que o usuário quer lembrar sem implementar (ex.: **reduzir
animações**, para acessibilidade). Não as transforme em requisito sem pedido explícito.
