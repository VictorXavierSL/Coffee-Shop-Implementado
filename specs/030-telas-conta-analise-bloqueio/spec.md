# Feature Specification: Inter Telas de Perfil em Análise e Perfil Bloqueado

**Feature Branch**: `030-telas-conta-analise-bloqueio` (sem branch git; diretório `specs/030-telas-conta-analise-bloqueio`)

**Created**: 2026-12-02

**Status**: Draft

**Onda**: 7 (depois da 026) — ver [ONDAS.md](../ONDAS.md)

**Padrão visual**: prévia 04 não mostra estas telas: usar os tokens e componentes do DS no mesmo estilo — ver [ONDAS.md](../ONDAS.md), regra 8

**Input**: User description: "Adicionar mais uma inter tela: caso o usuário tente logar com um
perfil que está em análise/bloqueado, essa tela deve aparecer. Ela deve ter um café com expressão
neutra e uma chave mexendo nele, para simbolizar manutenção no perfil; caso seja de bloqueio, deve
mostrar um café atrás das grades com o rosto triste, informando que o perfil foi bloqueado por
'motivo'."

## Clarifications

### Session 2026-12-04 (desvios do bloco A, decisões do dono)

- Q: "Tentar de novo" aparece fora do login? → A: **Não.** Só quando a tela vem do login, porque no
  meio do uso o app não guarda a senha para entrar de novo; fora do login fica "Voltar ao login".
- Q: O `403 account_*` vai em todas as rotas do `openapi.yaml`? → A: **Não.** Uma nota geral no
  início do contrato diz que toda rota com sessão pode responder esses dois códigos; o detalhe fica
  em `GET /me` e nas rotas de entrada.

### Session 2026-12-02 (antes da escrita da spec)

- Q: O que coloca um perfil "em análise"? → A: **O ADM**, por uma ação nova na 026 ("Colocar em
  análise"), temporária, para investigar a conta. A tela de análise **não** mostra motivo.
  **Bloqueado** é a suspensão que já existe na 026 (com motivo).
- Q: Onde fica? → A: **Spec nova (030)**, na **onda 7**, depois da 026.
- Q: Quem vê? → A: **Todas as contas** (cliente, entregador e ADM), sempre **depois de
  credenciais corretas**; com credenciais erradas continua a mensagem genérica da 005.
- A tela de bloqueio **substitui** a mensagem simples "Sua conta está suspensa. Motivo: …" da 026
  e da 005.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Perfil em análise (Priority: P1)

Quem tenta entrar com um perfil em análise vê, em tela inteira, um **café com expressão neutra e
uma chave (ferramenta) mexendo nele**, como quem faz manutenção, com o texto "Seu perfil está em
análise".

**Why this priority**: sem a tela, a pessoa não entende por que não entra.

**Independent Test**: no painel de ADM, colocar a conta de demonstração `cliente_analise` em
análise; entrar com ela e ver a animação e o texto; encerrar a análise e entrar normalmente.

**Acceptance Scenarios**:

1. **Given** um perfil em análise, **When** a pessoa entra com credenciais corretas (login,
   senha, boas-vindas ou Google/Apple, quando o papel permitir), **Then** abre a inter tela
   **perfil em análise** (`account_review`): o café neutro e a chave mexendo, com "Seu perfil está
   em análise" e "Estamos revisando sua conta. Tente entrar de novo mais tarde.".
2. **Given** a tela, **When** a pessoa toca em "Voltar ao login", **Then** volta ao login completo
   e a conta lembrada no aparelho é esquecida.
3. **Given** a tela, **When** a pessoa toca em "Tentar de novo", **Then** o app consulta o servidor;
   se a análise terminou, entra normalmente; se não, a chave dá mais uma volta e a tela continua.
4. **Given** um perfil em análise, **When** a pessoa erra a senha, **Then** vê a mensagem genérica
   da 005, sem saber que o perfil está em análise.

---

### User Story 2 - Perfil bloqueado (Priority: P1)

Quem tenta entrar com um perfil bloqueado (suspenso pelo ADM, 026) vê, em tela inteira, um **café
atrás das grades, com o rosto triste**, e o texto "Seu perfil foi bloqueado" com o **motivo**
escrito pelo ADM.

**Why this priority**: pedido explícito; a pessoa precisa saber o motivo.

**Independent Test**: suspender a conta de demonstração `cliente_bloqueado` com o motivo "Uso
indevido de cupons"; entrar com ela e ver o café atrás das grades e o motivo; reativar e entrar
normalmente.

**Acceptance Scenarios**:

1. **Given** um perfil bloqueado, **When** a pessoa entra com credenciais corretas, **Then** abre
   a inter tela **perfil bloqueado** (`account_blocked`): as grades descem na frente do café, que
   fica com o rosto triste, e aparece "Seu perfil foi bloqueado" e "Motivo: <motivo>.".
2. **Given** a tela, **When** a pessoa olha abaixo do motivo, **Then** vê "Se você acha que foi um
   engano, fale com a loja." (só texto) e o botão "Voltar ao login".
3. **Given** um perfil bloqueado, **When** a pessoa erra a senha, **Then** vê a mensagem genérica
   da 005.
4. **Given** um motivo longo (até 250 caracteres), **When** aparece, **Then** cabe na tela em
   todos os tamanhos de celular, com rolagem se precisar.

---

### User Story 3 - ADM coloca e tira de análise (Priority: P2)

Na ficha da conta (026), o ADM tem "Colocar em análise" e "Encerrar análise".

**Why this priority**: sem a ação, a tela de análise não aparece para ninguém.

**Independent Test**: colocar uma conta em análise, ver a situação "Em análise" na lista de
usuários, encerrar e ver "Ativa".

**Acceptance Scenarios**:

1. **Given** a ficha de uma conta ativa sem pedido ou entrega em andamento, **When** o ADM toca
   em "Colocar em análise", escreve uma nota interna opcional (até 500
   caracteres) e confirma a senha, **Then** a conta
   fica "Em análise" e as sessões dela são encerradas.
2. **Given** uma conta em análise, **When** o ADM toca em "Encerrar análise", **Then** ela volta a
   "Ativa"; ou o ADM pode "Bloquear" (suspender, com motivo obrigatório).
3. **Given** uma conta com pedido ou entrega em andamento, **When** o ADM tenta colocá-la em
   análise, **Then** vê a mesma recusa da suspensão (026).
4. **Given** o último ADM ativo, **When** alguém tenta colocá-lo em análise, **Then** o sistema
   recusa (024, ao menos um ADM ativo).

### Edge Cases

- **Bloqueio temporário por tentativas erradas** (005, 15 minutos) **não** usa estas telas:
  continua a mensagem da 005, porque não é uma decisão do ADM.
- Sessão aberta quando o ADM coloca em análise ou bloqueia: na próxima chamada ao servidor, o app
  encerra a sessão e mostra a tela correspondente.
- Perfil em análise **e** depois bloqueado: vale o bloqueio (a tela de bloqueio aparece).
- Sem internet ao tocar em "Tentar de novo": vale a inter tela `no_internet` da 004.
- Conta Google/Apple bloqueada: a tela aparece depois da autorização simulada do provedor.
- Motivo com texto estranho (marcação, quebras de linha): aparece só como texto.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: A conta MUST ter as situações **ativa**, **em análise** (030) e **bloqueada**
  (a suspensão da 026), além do bloqueio temporário por tentativas da 005.
- **FR-002**: Com credenciais corretas, perfil **em análise** MUST abrir a inter tela
  `account_review` (café com expressão neutra e uma chave mexendo nele), sem motivo, com "Voltar
  ao login" e "Tentar de novo".
- **FR-003**: Com credenciais corretas, perfil **bloqueado** MUST abrir a inter tela
  `account_blocked` (grades descendo na frente de um café de rosto triste) com o **motivo** do ADM
  e "Voltar ao login". Substitui a mensagem simples da 026 (FR-005) e da 005.
- **FR-004**: Com credenciais erradas, MUST continuar a mensagem genérica da 005, sem revelar a
  situação do perfil.
- **FR-005**: As duas telas MUST valer para cliente, entregador e ADM, e MUST encerrar as sessões e
  esquecer a conta lembrada no aparelho.
- **FR-006**: A 026 MUST ter "Colocar em análise" (nota interna opcional, de 0 a 500
  caracteres, senha do ADM, sessões encerradas, recusado com pedido ou entrega em andamento e
  para o último ADM) e "Encerrar análise", registradas na auditoria (024).
- **FR-007**: As animações MUST seguir a 003: arte original, tokens do Design System, temas claro
  e escuro, identificadores `account_review` e `account_blocked` em local separado, tocadas **uma
  vez** e paradas no quadro final (a chave para dentro da xícara; as grades fechadas), com linha do
  tempo de marcos para o som da 012 (onda 8).
- **FR-008**: O seed (002) MUST trazer as contas de demonstração `cliente_analise` (em análise) e
  `cliente_bloqueado` (bloqueada com motivo), documentadas no README.
- **FR-009**: Loading e erros MUST seguir a 004 (catálogo ajustado: as duas linhas novas).
- **FR-010** (segurança — **verificar no `/speckit-plan`**, portões 1.5.0 e 1.6.0): a situação da
  conta MUST ser verificada pelo servidor no login e em toda chamada; o motivo (texto do ADM) e a
  nota interna MUST ser validados no servidor, gravados só por consulta parametrizada e exibidos
  sempre como texto; a nota interna MUST NOT ir para o app do cliente. O plano MUST listar os
  testes de acesso e os de textos maliciosos (009).

### Key Entities

- **Situação da conta** (amplia a 026): ativa, em análise (nota interna, ADM, data), bloqueada
  (motivo, ADM, data). A nota interna tem até 500 caracteres (decisão de 2026-12-02,
  revisão das ondas).
- **Animação de estado** (amplia a 003): `account_review`, `account_blocked`.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: 100% das tentativas de entrada com credenciais corretas em perfis em análise ou
  bloqueados mostram a tela certa; 0 entradas nesses perfis.
- **SC-002**: 0 casos em que credenciais erradas revelam que o perfil está em análise ou bloqueado.
- **SC-003**: A sessão aberta de um perfil colocado em análise ou bloqueado termina em até 10
  segundos.
- **SC-004**: Em teste com usuários, 90% entendem só pela tela se o perfil está "em revisão" ou
  "bloqueado".

## Assumptions

- Depende da 026 (suspensão e ficha da conta), da 024 (auditoria e último ADM), da 005 (login,
  mensagens genéricas, conta lembrada), da 003 (padrão das animações), da 004 (catálogo) e da 012
  (som, onda 8).
- "Chave" foi entendida como **chave de ferramenta** (chave inglesa), símbolo de manutenção.
- Linhas do tempo de referência (o plano pode ajustar, mudando animação e som juntos):
  - `account_review`: 0 a chave entra na xícara · 400–2000 duas voltas lentas mexendo o café (som
    de colher macio, ritmado) · 2000 a chave para · 2200 aparece o texto.
  - `account_blocked`: 0 o café aparece neutro · 500 as grades descem (som metálico suave) · 1000
    as grades batem embaixo · 1200 o rosto fica triste (nota descendente curta) · 1500 aparece o
    texto e o motivo.
- Contato real com a loja e pedido de revisão pelo app ficam **fora do escopo**.
