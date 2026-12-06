# Feature Specification: Testes de desempenho e review de código

**Feature Branch**: `032-desempenho-review` (sem branch git; diretório `specs/032-desempenho-review`)

**Created**: 2026-12-06

**Status**: Draft

**Onda**: 10 (única, depois da esteira 009 da onda 9; decisão do dono em 2026-12-06) — ver [ONDAS.md](../ONDAS.md)

**Padrão visual**: não se aplica (sem tela própria); a fluidez medida é a das telas da prévia 04 — ver [ONDAS.md](../ONDAS.md), regra 8

**Input**: User description: "Spec 032 — Testes de desempenho e review de código (onda 10, única,
depois da esteira 009 da onda 9). Uma spec só. Testes de desempenho: servidor (tempo de resposta e
carga), app (fluidez em aparelhos intermediários), web (abertura e tamanho), banco (consultas lentas e
índices), vários navegadores (Chrome, Edge, Firefox, Safari do iPhone) e acesso de mais de um usuário
ao mesmo tempo. Review de código por pacote, com relatório priorizado aprovado pelo dono antes de
qualquer correção; cada correção com teste, passando pela esteira."

## Clarifications

### Session 2026-12-06

- Q: Onde entra? → A: **Onda 10**, sozinha, depois da esteira (onda 9), para que toda correção passe
  pela esteira.
- Q: Uma ou duas specs? → A: **Uma spec só** (032), com desempenho e review juntos.
- Q: O que medir? → A: servidor (tempo e carga), app (fluidez), web (abertura e tamanho), banco
  (consultas lentas), **vários navegadores** e **mais de um usuário ao mesmo tempo**.
- Q: Como fazer o review? → A: **relatório primeiro**; o dono aprova o que corrigir; depois as
  correções, cada uma com teste.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Saber se o servidor aguenta o uso (Priority: P1)

O dono roda uma medição que simula vários clientes, um entregador e um ADM usando o sistema ao
mesmo tempo e recebe um relatório com o tempo de resposta de cada tipo de ação, os erros e o ponto em
que o servidor começa a ficar lento.

**Why this priority**: é o risco mais alto de uma demonstração com várias pessoas abrindo o link ao
mesmo tempo.

**Independent Test**: rodar a medição de carga contra o servidor de teste e obter o relatório.

**Acceptance Scenarios**:

1. **Given** o servidor de teste com os dados de demonstração, **When** a medição simula 50 pessoas
   usando ao mesmo tempo por 5 minutos, **Then** o relatório mostra o tempo de resposta por ação
   (típico e dos 5% mais lentos) e nenhuma resposta de erro do servidor.
2. **Given** a carga subindo aos poucos, **When** o tempo de resposta passa da meta, **Then** o
   relatório indica com quantas pessoas isso aconteceu e qual ação piorou primeiro.

---

### User Story 2 - Várias pessoas ao mesmo tempo sem bagunçar os dados (Priority: P1)

Clientes, entregador e ADM usam o sistema juntos: vários clientes pedem o mesmo café e usam o mesmo
cupom, o entregador pega entregas enquanto o ADM muda o cardápio, e duas abas da mesma conta mexem no
mesmo carrinho. Tudo termina certo: nenhum pedido duplicado, nenhum cupom usado além do limite,
nenhuma entrega com dois entregadores.

**Why this priority**: erro de dados com várias pessoas é o tipo de falha que não aparece no teste de
uma pessoa só.

**Independent Test**: rodar os cenários simultâneos e conferir o banco no fim.

**Acceptance Scenarios**:

1. **Given** um cupom com limite de usos, **When** 20 clientes fecham o pedido com ele ao mesmo
   tempo, **Then** o número de usos nunca passa do limite e quem ficou de fora recebe a mensagem do
   cupom esgotado.
2. **Given** uma entrega disponível, **When** dois entregadores tentam pegá-la ao mesmo tempo,
   **Then** só um consegue e o outro vê o aviso de que ela já foi pega.
3. **Given** o ADM marcando um café como indisponível, **When** clientes estão com ele no carrinho,
   **Then** nenhum pedido com o café indisponível é aprovado depois da mudança.

---

### User Story 3 - O app fica fluido em aparelhos intermediários (Priority: P2)

O dono mede a fluidez das animações e das listas do app num aparelho intermediário (e na web do
celular) e recebe a lista das telas que travam, com a quantidade de quadros atrasados de cada uma.

**Why this priority**: o dono já viu travadas no iPhone (linha do tempo, ponto 95).

**Independent Test**: rodar a medição de fluidez nas telas com animação e nas listas longas.

**Acceptance Scenarios**:

1. **Given** as telas com animação (café fumegante, resultado do pagamento, café passando, porta,
   barra da busca) e as listas (cardápio, catálogo, histórico, painel do ADM), **When** a medição
   roda, **Then** o relatório mostra, por tela, os quadros por segundo e a porcentagem de quadros
   atrasados.

---

### User Story 4 - Funciona e abre rápido em todos os navegadores (Priority: P2)

O app web abre e funciona no Chrome, no Edge, no Firefox e no Safari do iPhone, e o dono sabe quanto
tempo leva para abrir e quanto o navegador baixa.

**Why this priority**: o dono e os avaliadores abrem o app pelo link, em navegadores diferentes.

**Independent Test**: abrir o app em cada navegador, seguir o roteiro dos fluxos principais e medir
a abertura.

**Acceptance Scenarios**:

1. **Given** cada navegador da lista, **When** o roteiro (login, cardápio, pedido, acompanhamento,
   perfil, ADM, entregador) é seguido, **Then** cada passo funciona e o relatório marca ✅ ou ❌ por
   navegador e por passo.
2. **Given** o app publicado para a web, **When** ele é aberto pela primeira vez e depois de novo,
   **Then** o relatório mostra o tempo das duas aberturas e o tamanho total baixado.

---

### User Story 5 - O banco não tem consultas lentas (Priority: P3)

O dono recebe a lista das consultas mais lentas do servidor com um volume de dados maior que o de
demonstração, e de cada uma sabe se falta um índice.

**Why this priority**: com os dados de demonstração tudo é rápido; o problema só aparece com volume.

**Independent Test**: carregar o volume de dados de teste e rodar a análise das consultas.

**Acceptance Scenarios**:

1. **Given** o banco de teste com 10 vezes mais pedidos, avaliações e notificações que o de
   demonstração, **When** a análise roda, **Then** o relatório lista as consultas acima da meta, com
   o motivo (por exemplo, leitura da tabela inteira) e a sugestão de índice.

---

### User Story 6 - Review de código com aprovação do dono (Priority: P1)

O código de cada pacote (app, núcleo de dados, Design System, servidor e contrato) é revisado. Os
achados viram um relatório com prioridade. O dono escolhe quais corrigir. Só então as correções são
feitas, cada uma com um teste que falha antes e passa depois, e a esteira roda inteira no fim.

**Why this priority**: o projeto cresceu em 8 ondas; o review pega bugs e falhas de segurança que os
testes não pegaram.

**Independent Test**: gerar o relatório do review e conferir que nada foi alterado no código antes da
aprovação.

**Acceptance Scenarios**:

1. **Given** os cinco pacotes, **When** o review termina, **Then** existe um relatório com cada achado
   (pacote, arquivo, linha, o que está errado, como acontece, prioridade e sugestão) e **nenhum
   arquivo de código mudou**.
2. **Given** o relatório aprovado pelo dono (todo ou em parte), **When** as correções são feitas,
   **Then** cada achado aprovado tem um teste novo e a esteira passa inteira.
3. **Given** um achado recusado pelo dono, **Then** ele fica no relatório como "recusado", com o
   motivo, e nada muda no código.

### Edge Cases

- A medição de carga nunca roda contra o banco de demonstração nem contra serviços externos reais
  (mapa, CEP): só contra o servidor e o banco de teste, com os serviços no plano B.
- O limite de tentativas por IP (login, cadastro, recuperação) não pode ser confundido com lentidão:
  a medição distribui os usuários simulados para não cair no `429`, e um cenário à parte confere que
  o limite continua funcionando sob carga.
- Safari do iPhone não roda automatizado no Windows: esse navegador segue o roteiro à mão, no
  aparelho do dono, com o mesmo formato de relatório.
- Achado do review que muda o contrato da API ou uma regra de uma spec é uma **divergência**: vai ao
  dono antes, como manda o README.
- Correção de desempenho que muda o que o cliente vê (texto, ordem, animação) também vai ao dono
  antes.
- Uma meta que não for atingida não bloqueia a onda sozinha: vira um achado no relatório, com
  prioridade, para o dono decidir.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: O projeto MUST ter uma **medição de carga** do servidor que simula clientes,
  entregadores e ADM ao mesmo tempo, com os fluxos reais (login, cardápio, busca, carrinho, pedido,
  Pix, acompanhamento, notificações, chat, painel do entregador, painel do ADM), e mede o tempo de
  resposta por ação (típico e dos 5% mais lentos), os erros e o número de pessoas em que o tempo passa
  da meta.
- **FR-002**: O projeto MUST ter **cenários simultâneos** que conferem os dados no fim: mesmo cupom
  com limite, mesmo café, mesma entrega disputada por dois entregadores, ADM mudando o cardápio e as
  taxas com clientes comprando, duas abas da mesma conta no mesmo carrinho, cancelamento e
  confirmação da entrega ao mesmo tempo, e mensagens de chat dos dois lados.
- **FR-003**: O projeto MUST medir a **fluidez** do app (quadros por segundo e porcentagem de quadros
  atrasados) nas telas com animação e nas listas longas, num aparelho intermediário ou com o
  desempenho limitado para simular um.
- **FR-004**: O projeto MUST medir a **abertura do app web** (primeira vez e com o navegador já
  tendo os arquivos) e o **tamanho total baixado**, por tipo de arquivo (código, fontes, imagens,
  sons).
- **FR-005**: O projeto MUST seguir um **roteiro de navegadores** (Chrome, Edge, Firefox e Safari do
  iPhone) com os fluxos principais de cliente, entregador e ADM, marcando cada passo por navegador;
  os navegadores de computador rodam automatizados, e o Safari do iPhone à mão.
- **FR-006**: O projeto MUST ter uma **análise das consultas do banco** com um volume de dados de
  teste 10 vezes maior que o de demonstração, listando as consultas acima da meta, o motivo e a
  sugestão de índice.
- **FR-007**: As medições MUST rodar só contra o servidor e o banco de teste da esteira (009), nunca
  contra o banco de demonstração, e MUST gerar um relatório no mesmo formato da esteira (`.md` e
  `.json`), com a comparação com a rodada anterior quando houver.
- **FR-008**: As medições de desempenho MUST poder rodar por um comando, como etapa **à mão** da
  esteira (não em todo envio), para não deixar a esteira lenta nem instável.
- **FR-009**: O **review de código** MUST cobrir os cinco pacotes (app, núcleo de dados, Design
  System, servidor e contrato), procurando bugs, falhas de segurança (com atenção às regras de texto
  de fora e de acesso da constitution), desempenho e o que não segue a constitution, e MUST gerar um
  relatório com: pacote, arquivo, linha, o que está errado, como acontece, prioridade (crítica, alta,
  média, baixa) e sugestão.
- **FR-010**: Durante o review, o código MUST NOT ser alterado. As correções só começam depois que o
  dono aprova o relatório (todo ou em parte); os achados recusados ficam registrados com o motivo.
- **FR-011**: Cada correção aprovada (do review ou de uma medição) MUST vir com um teste que falha
  antes e passa depois, e a **esteira inteira** (009) MUST passar no fim da onda.
- **FR-012**: Os achados de desempenho que não atingirem a meta MUST entrar no mesmo relatório do
  review, com prioridade, para o dono decidir junto.

### Key Entities

- **Medição**: uma rodada de desempenho (tipo: carga, simultâneos, fluidez, web, navegadores ou
  banco), com data, ambiente, números por ação, tela ou consulta, e o resultado contra a meta.
- **Achado**: um problema encontrado pelo review ou por uma medição: origem, pacote, arquivo e linha
  (quando houver), descrição, como acontece, prioridade, sugestão e decisão do dono (aprovado,
  recusado com motivo, corrigido com o teste que o cobre).
- **Relatório da onda 10**: junta as medições e os achados; é o documento que o dono aprova.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Com 50 pessoas usando ao mesmo tempo, 95% das ações de leitura (cardápio, busca,
  pedido, notificações) respondem em menos de 0,5 s e 95% das ações que gravam (carrinho, pedido,
  marcações, chat) em menos de 1 s, sem contar o tempo simulado do banco de pagamento; 0 erros do
  servidor.
- **SC-002**: Em todos os cenários simultâneos, 0 inconsistências nos dados no fim (cupom além do
  limite, pedido duplicado, entrega com dois entregadores, pedido aprovado com café indisponível).
- **SC-003**: Nas telas com animação e nas listas, no máximo 1 em cada 100 quadros atrasado no
  aparelho intermediário de referência.
- **SC-004**: O app web abre em menos de 5 s na primeira vez (rede de celular 4G simulada) e em
  menos de 2 s nas seguintes; o tamanho baixado aparece no relatório e o review aponta o que dá para
  cortar.
- **SC-005**: 100% dos passos do roteiro funcionam nos quatro navegadores.
- **SC-006**: Nenhuma consulta do servidor passa de 100 ms com o volume 10 vezes maior.
- **SC-007**: 100% dos cinco pacotes revisados; 100% dos achados com decisão do dono; 100% dos
  achados aprovados corrigidos com teste; esteira verde no fim.

## Assumptions

- Fica na **onda 10**, sozinha, depois da esteira (onda 9), porque as medições usam o servidor e o
  banco de teste da esteira e as correções precisam dela para conferir que nada quebrou.
- As metas do SC-001 a SC-006 são padrões de mercado para um app de pedidos; o dono pode ajustá-las
  no plano. Uma meta não atingida vira achado, não bloqueia a onda sozinha.
- "Aparelho intermediário de referência": um Android de gama média ou o app com o desempenho
  limitado no computador; o Safari do iPhone é o do aparelho do dono.
- O review usa as ferramentas de revisão do Claude Code (`/code-review` e `/security-review`), sem
  os níveis mais caros (`max` e `ultra`), a menos que o dono peça.
- Ferramentas de medição (carga, navegadores) são escolhidas no plano; uma dependência nova só de
  teste, se precisar, é justificada no plano (constitution, princípio X).
- Nenhuma rota nova no contrato; nenhuma tela nova no app.
