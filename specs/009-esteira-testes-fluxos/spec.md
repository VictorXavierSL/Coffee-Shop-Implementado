# Feature Specification: Esteira de Testes dos Fluxos do Protótipo

**Feature Branch**: `009-esteira-testes-fluxos` (sem branch git; diretório `specs/009-esteira-testes-fluxos`)

**Created**: 2026-11-27

**Status**: Draft

**Onda**: 9 (esteira completa, sozinha, depois da onda 8; ~~fim da onda 7~~, decisão do dono em 2026-12-04; o teste de sincronia de som, FR-006, fica na onda 8) — ver [ONDAS.md](../ONDAS.md)

**Padrão visual**: não se aplica (sem tela própria); os testes visuais seguem a prévia 04 — ver [ONDAS.md](../ONDAS.md), regra 8

**Input**: User description: "Marque para depois uma esteira de testes para testar os fluxos do
protótipo."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Rodar todos os fluxos com um comando (Priority: P1)

Uma pessoa desenvolvedora executa um único comando que sobe o ambiente de demonstração, roda os
fluxos principais do protótipo de ponta a ponta e mostra um relatório de quais passaram e quais
falharam.

**Why this priority**: garante que nenhuma feature quebre as outras.

**Independent Test**: executar o comando em uma máquina com os pré-requisitos e obter o
relatório.

**Acceptance Scenarios**:

1. **Given** o repositório, **When** a pessoa roda o comando documentado, **Then** os fluxos
   rodam e o relatório indica sucesso ou falha de cada um.
2. **Given** um fluxo quebrado, **When** a esteira roda, **Then** o relatório aponta o fluxo e o
   passo que falhou.

---

### User Story 2 - Rodar a esteira automaticamente a cada envio (Priority: P2)

A cada envio de código para o repositório, a esteira roda sozinha e marca o envio como aprovado
ou reprovado.

**Why this priority**: evita depender da memória das pessoas para rodar os testes.

**Independent Test**: enviar uma alteração que quebra um fluxo e ver o envio reprovado.

**Acceptance Scenarios**:

1. **Given** um envio para o repositório, **When** a esteira termina, **Then** o resultado
   aparece no envio.

### Edge Cases

- Resultados aleatórios (pagamento, popup) precisam ser controláveis nos testes para não gerar
  falhas intermitentes.
- O ambiente de testes sempre começa com os dados de demonstração restaurados.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: A esteira MUST cobrir no mínimo estes fluxos: login por e-mail, login por nome de
  usuário, login Google/Apple simulado, criação de conta, bloqueio por tentativas, Home →
  detalhes com índices, favoritar, avaliações, carrinho lateral → completo, pagamento aprovado,
  recusado e estornado, mapa de entrega, telas de erro, não encontrado e fora do ar. (Ondas)
  Também os fluxos principais das specs 014–023: cadastro de endereço, Pix (pago e expirado),
  detalhamento com confirmação dupla, cancelar e solicitar reembolso, baixar comprovante e nota,
  avaliar pedido e café, notificações, aceite dos termos, baixar dados e excluir conta, aplicar
  cupom e personalizar a bebida. (Onda 2) Boas-vindas com a conta lembrada, tela de senha com
  sessão vencida e recuperação de senha pela caixa de demonstração (005). (Onda 3) Busca com a
  barra subindo, listagem, "nenhum café encontrado" e catálogo filtrado por categoria (031). (Onda 7) E os fluxos principais das specs 024–030: login do ADM só
  por senha, suspender e reativar conta, colocar e encerrar análise, fila de revisão, dashboard,
  entrega pelo entregador (Cliente recebeu, Cliente ausente com nova tentativa, Recusado), chat da
  entrega e as telas de perfil em análise e bloqueado.
- **FR-002**: A esteira MUST incluir as análises e os testes já existentes (análise estática,
  ViewModels, contrato).
- **FR-003**: A esteira MUST restaurar os dados de demonstração antes de rodar.
- **FR-004**: Comportamentos aleatórios MUST poder ser fixados durante os testes.
- **FR-005**: A esteira MUST rodar localmente com um comando e automaticamente a cada envio ao
  repositório.
- **FR-006**: Quando a 012 (sons) estiver implementada, a esteira MUST incluir o **teste de
  sincronia entre som e animação** (012, FR-015), que falha se algum marco passar de ±50 ms.
- **FR-007** (segurança de texto — **verificar no `/speckit-plan`**, pedido do usuário em
  2026-12-02): A esteira MUST ter um conjunto de **textos maliciosos** (injeção de SQL,
  script/marcação, injeção de XML, quebras de linha, caracteres de controle e invisíveis,
  textos gigantes) aplicado a todos os campos de texto das features 005, 006, 007, 031 (termo da busca), 010, 011, 014,
  018, 019, 020, 021 (confirmação da exclusão e arquivo exportado), 022 (código do cupom), 023
  (observação da bebida), 024–027 (textos do ADM: produto, promoção, cupom, motivos, notas,
  buscas e filtros, mais os testes de acesso negado a rotas de ADM) e 028 (posições e marcações
  do entregador, acesso negado e entrega de outro entregador), 029 (mensagem do chat, acesso
  negado a conversa de outro pedido ou de entregador antigo), 030 (motivo e nota interna; perfis em
  análise ou bloqueados sem acesso),
  e MUST falhar se algum texto for aceito fora da regra, alterar dados indevidos ou
  aparecer interpretado na tela ou nos arquivos.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: 100% dos fluxos listados em FR-001 têm teste automatizado.
- **SC-002**: A esteira completa roda em menos de 15 minutos.
- **SC-003**: 0 falhas intermitentes em 10 execuções seguidas sem alterações.

## Assumptions

- Fica na **onda 9**, sozinha (ver `specs/ONDAS.md`; ~~onda 8~~ → ~~fim da onda 7~~, decisões do
  dono em 2026-12-03 e 2026-12-04), junto dos testes robustos adiados das ondas 3 a 7; seu
  `/speckit-plan` só deve ser executado depois das ondas 1 a 8. O teste de sincronia de som (FR-006)
  entrou na onda 8, com a 012, e a esteira só o inclui como etapa. Os testes de cada spec são
  entregues na onda dela.
- Os testes de ViewModel e de contrato continuam sendo entregues por cada feature (constitution,
  princípio IX); esta esteira os integra e acrescenta os testes de ponta a ponta.
