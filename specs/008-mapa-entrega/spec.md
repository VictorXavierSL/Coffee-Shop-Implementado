# Feature Specification: Mapa de Entrega com Trajetos Reais em Palmas-TO

**Feature Branch**: `008-mapa-entrega` (sem branch git; diretório `specs/008-mapa-entrega`)

**Created**: 2026-11-27 · **Updated**: 2026-12-02 (mapa real com trajetos; ver Clarifications)

**Status**: Draft

**Onda**: 5 — ver [ONDAS.md](../ONDAS.md)

**Padrão visual**: prévia 04, grupo 4 (entrega) — ver [ONDAS.md](../ONDAS.md), regra 8

**Input**: User description (2026-11-27): "Mapa de delivery (usar um mapa gratuito de localização
de ponto, colocando a loja no meio da Praça dos Girassóis). Todos os endereços simulados em
Palmas-TO. Criar apenas uma simulação, sem usar outras dependências além das de animação, e deixar
a integração real como a definir."

User description (2026-12-02): "Utilização de uma API de mapa geolocalizado para trajetos. Deve
ser uma API gratuita, usando como endereço base a Praça dos Girassóis em Palmas."

## Clarifications

### Session 2026-12-02

- Q: O mapa continua simulado? → A: **Não.** A própria 008 passa a usar um **serviço de mapa real
  e gratuito**, com ruas reais de Palmas e **trajetos calculados pelas ruas**, a partir da loja na
  Praça dos Girassóis. Não há spec nova; a "integração real a definir" desta spec foi definida.
  A constitution foi emendada (1.2.0, princípios VII e X).
- Q: Quem fala com o serviço de mapa? → A: **O servidor mock.** Ele pede o trajeto, a distância
  e o tempo ao serviço de mapa e entrega tudo ao app pelo contrato (princípio V). O app só exibe
  o mapa (as imagens das ruas) e o que o servidor manda.
- Q: E o mapa desenhado no app? → A: Vira o **plano B**: aparece quando o serviço de mapa não
  responde, com o aviso de mapa simplificado (FR-011).
- Q: (014) Como o endereço é escolhido, e qual é a área? → A: O endereço é cadastrado pelo
  **formulário da 014** (CEP, quadra, lote), e o mapa desta spec mostra o ponto para o cliente
  **confirmar ou ajustar o pino**. A área atendida é o **município de Palmas-TO** inteiro,
  incluindo o Taquaralto (substitui o raio de ~8 km).
- Q: (016) Como o cliente chega ao mapa do pedido? → A: Pela **tela de detalhamento do pedido**
  (016), no botão **"Acompanhar pedido"**. O mapa continua sendo uma tela própria; voltar dele
  retorna à 016. O status do pedido segue as 5 etapas da 016 e o encerramento por confirmação
  dupla.

### Session 2026-12-02 (028, painel do entregador)

- Q: A posição do entregador continua simulada? → A: **Não, quando houver entregador real.** Com
  o Painel do entregador (028) e a localização permitida, o mapa mostra a **posição real** (GPS,
  a cada 10 s); a posição simulada sobre o trajeto vira **plano B** (sem permissão, sem GPS, sem
  sinal ou no modo de demonstração).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Acompanhar a entrega pelo trajeto real (Priority: P1)

Depois de confirmar um pedido com entrega, o cliente abre o mapa e vê as ruas reais de Palmas, a
loja na Praça dos Girassóis, o endereço de entrega e o trajeto pelas ruas entre os dois. O
entregador avança por esse trajeto conforme o status do pedido, e o tempo estimado diminui.

**Why this priority**: é o uso principal do mapa e o motivo de trocar a simulação por trajetos
reais.

**Independent Test**: fazer um pedido com entrega para um endereço de demonstração, abrir o mapa
e ver o trajeto seguindo as ruas (não uma linha reta), com distância e tempo, e o entregador
avançando por ele até "entregue".

**Acceptance Scenarios**:

1. **Given** um pedido com entrega em andamento, **When** o cliente abre o mapa, **Then** vê as
   ruas de Palmas, a loja na Praça dos Girassóis, o destino, o entregador e o trajeto pelas ruas
   entre a loja e o destino.
2. **Given** o trajeto exibido, **When** o cliente olha o resumo, **Then** vê a distância (km) e o
   tempo estimado vindos do servidor.
3. **Given** o status do pedido avança, **When** o mapa está aberto, **Then** o entregador se move
   **sobre o trajeto** (nunca fora das ruas do trajeto) e o tempo estimado diminui.
4. **Given** o pedido entregue, **When** o mapa é aberto, **Then** o entregador aparece no destino
   com o status "Entregue".
5. **Given** um pedido para retirada, **When** o cliente abre o mapa, **Then** vê só a loja, com a
   indicação "Retire aqui".

---

### User Story 2 - Confirmar o ponto do endereço no mapa real (Priority: P2)

No cadastro de endereço (014, aberto no primeiro login, pelo carrinho ou pelo perfil), depois de
preencher CEP, quadra e lote, o cliente vê o ponto achado pelo servidor no mapa real de Palmas,
confirma ou ajusta o pino, e vê o trajeto desde a loja, a distância e a taxa de entrega calculada
pelo servidor.

**Why this priority**: o usuário decidiu (2026-11-27) que o mapa serve para acompanhar e para
escolher o endereço. Vem depois de acompanhar, porque o pedido já tem um endereço padrão.

**Independent Test**: cadastrar um endereço do Taquaralto na 014, ver o pino no ponto certo,
arrastá-lo um pouco, confirmar e ver o trajeto, a distância e a taxa aplicados ao pedido.

**Acceptance Scenarios**:

1. **Given** CEP, quadra e lote validados (014), **When** o mapa abre, **Then** mostra o pino no
   ponto achado pelo servidor, o endereço por extenso, o trajeto desde a loja, a distância e a
   taxa.
2. **Given** o pino, **When** o cliente o arrasta e confirma, **Then** o ponto ajustado é salvo
   com o endereço e a taxa é recalculada pelo servidor.
3. **Given** o pino arrastado para fora de Palmas, **When** o cliente confirma, **Then** vê "Esse
   ponto fica fora de Palmas. Ajuste o pino." e o ponto não é aceito.
4. **Given** um endereço que o serviço de mapa não localiza, **When** o mapa abre, **Then** o pino
   começa no centro do setor (ou na loja) e o cliente o posiciona à mão.

---

### User Story 3 - O app continua funcionando sem o serviço de mapa (Priority: P2)

Se o serviço de mapa gratuito não responder (fora do ar, limite de uso atingido ou lento), o
cliente continua acompanhando a entrega e escolhendo o endereço, com o mapa simplificado desenhado
pelo app e um aviso discreto.

**Why this priority**: o serviço é gratuito e de terceiros; o app não pode depender dele para
funcionar, e não pode confundir essa falha com o servidor do app fora do ar.

**Independent Test**: bloquear o acesso ao serviço de mapa (no servidor e no aparelho) e abrir o
mapa de um pedido: aparece o mapa simplificado, com o aviso, e o status continua atualizando.

**Acceptance Scenarios**:

1. **Given** o serviço de mapa sem responder, **When** o cliente abre o mapa, **Then** vê o mapa
   simplificado de Palmas, a loja, o destino e o entregador, com o aviso "Mapa simplificado: o
   serviço de mapa não responde no momento."
2. **Given** o mapa simplificado, **When** o serviço volta, **Then** o mapa real aparece na
   próxima abertura (ou ao tocar em "Tentar de novo"), sem reiniciar o app.
3. **Given** o servidor do app funcionando e só o serviço de mapa fora, **When** isso acontece,
   **Then** o app **não** mostra a tela de "fora do ar" (`server_down`) da 004.

### Edge Cases

- Destino muito próximo da loja: o trajeto continua visível, com zoom que mostra os dois pontos.
- O serviço de mapa devolve um trajeto que passa fora da área atendida: vale o trajeto, mas a
  validação da área é sempre pelo **destino**.
- O serviço de mapa não encontra trajeto até o ponto (ex.: ponto no meio do lago): o ponto é
  recusado com "Não encontramos um caminho até esse ponto. Escolha outro." 
- Limite de uso do serviço gratuito atingido: o servidor usa o trajeto guardado (FR-008) ou o
  plano B (FR-011); o cliente não vê erro técnico.
- Aparelho sem internet: vale a tela de sem internet (`no_internet`, 004), que tem prioridade.
- Rotação da tela e telas pequenas: loja e destino continuam visíveis.
- O painel lateral do carrinho (feature 007) não aparece no mapa.
- Endereço de demonstração antigo (do mapa simulado) sem coordenadas reais: o seed passa a ter
  coordenadas reais em Palmas para todos os pontos (FR-004).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: O sistema MUST exibir um **mapa real** de Palmas-TO, com ruas e nomes, vindo de um
  **serviço de mapa gratuito**, com a loja na **Praça dos Girassóis** como ponto base e centro
  inicial do mapa.
- **FR-002**: O mapa MUST mostrar loja, destino e entregador, com o **trajeto pelas ruas** entre a
  loja e o destino, a distância (km) e o tempo estimado.
- **FR-003**: O trajeto, a distância, o tempo estimado, a posição do entregador e o endereço de um
  ponto MUST vir **do servidor** do app, pelo contrato da API (001); o servidor é quem consulta o
  serviço de mapa. O app MUST NOT consultar o serviço de trajetos nem de endereços diretamente; ele
  só carrega as imagens do mapa.
- **FR-004**: Todos os endereços, pontos de entrega e entregadores de demonstração MUST estar em
  Palmas-TO, com **coordenadas reais**, e listados na documentação. A loja MUST ficar na Praça dos
  Girassóis.
- **FR-005**: O servidor MUST acessar o serviço de mapa por trás de uma interface (ponto de
  extensão), com duas implementações: a **real** (serviço gratuito) e a **simulada** (plano B),
  trocáveis por configuração, sem mudar o app nem o contrato.
- **FR-006**: O serviço de mapa MUST ser **gratuito**: sem custo, sem cartão de crédito e sem
  cadastro pago. Se ele exigir chave, ela MUST vir de configuração fora do versionamento (como as
  demais configurações sensíveis da 002, FR-013).
- **FR-007**: O sistema MUST respeitar a política de uso e a licença do serviço de mapa:
  **atribuição visível no mapa** (créditos dos dados), identificação do aplicativo nas
  requisições e limites de uso.
- **FR-008**: Para poupar o serviço gratuito, o servidor MUST guardar trajetos e endereços já
  consultados e reaproveitá-los; o mesmo par loja → destino MUST NOT gerar nova consulta enquanto
  o trajeto guardado for válido.
- **FR-009**: O entregador MUST avançar **sobre a geometria do trajeto**, de acordo com o status do
  pedido (a operação explícita de avançar status vem da 002, FR-012); a simulação do movimento
  continua ~~(não há rastreio real de entregador)~~ → (028) só como **plano B**: com entregador real e
  localização permitida, o mapa MUST mostrar a posição real enviada pelo Painel do entregador,
  com no máximo 15 s de atraso.
- **FR-010**: O endereço de entrega MUST ser cadastrado pelo formulário da **014**; este mapa
  mostra o ponto achado pelo servidor para o cliente **confirmar ou ajustar o pino**. O servidor
  valida que o ponto fica no **município de Palmas-TO** e calcula a taxa de entrega a partir da
  **distância do trajeto**.
- **FR-011**: Se o serviço de mapa não responder em até 5 segundos (ou recusar por limite), o app
  MUST mostrar o **mapa simplificado desenhado pelo app** (o mapa simulado original desta spec),
  com loja, destino, entregador e um trajeto aproximado, e o aviso "Mapa simplificado: o serviço
  de mapa não responde no momento." Essa falha MUST NOT acionar a tela de fora do ar do servidor.
- **FR-012**: Um ponto fora de Palmas MUST ser recusado com "Esse ponto fica fora de Palmas.
  Ajuste o pino."; um ponto sem trajeto possível, com "Não encontramos um caminho até esse ponto.
  Escolha outro."
- **FR-013**: O mapa interativo MUST permitir aproximar, afastar e arrastar.
- **FR-014**: O painel lateral do carrinho MUST NOT ser exibido no mapa interativo.
- **FR-015**: O serviço escolhido, a atribuição exigida, os limites de uso, a área atendida, os
  pontos de demonstração, o plano B e **como trocar de serviço** MUST estar documentados em
  `docs/SIMULACOES.md` (seção do mapa) e citados no README.
- **FR-016**: A exibição do mapa real é a **exceção ao princípio X** aprovada na emenda 1.2.0 da
  constitution: o `/speckit-plan` MUST justificar por escrito o pacote de mapa escolhido para o
  app (se houver) e confirmar que é gratuito e de licença livre.
- **FR-017**: (016) O mapa de um pedido MUST ser aberto pelo botão "Acompanhar pedido" da tela
  de detalhamento do pedido (016), e voltar MUST retornar a ela. A posição do entregador MUST
  seguir as etapas da 016: na loja em "Pedido confirmado", "Preparação" e "Aguardando
  entregador"; sobre o trajeto em "Saiu para entrega"; no destino em "Estamos na porta" e depois.
  O resumo do mapa MUST mostrar o nome da etapa atual da 016.

### Key Entities

- **Loja**: nome, endereço e coordenadas reais (Praça dos Girassóis), ponto base do mapa.
- **Ponto de entrega**: nome, endereço em Palmas-TO, coordenadas reais; de demonstração ou
  escolhido pelo cliente.
- **Trajeto**: origem (loja), destino, geometria pelas ruas, distância, tempo estimado, origem do
  cálculo (serviço real ou plano B) e validade do que foi guardado.
- **Entregador**: nome, foto e posição atual sobre o trajeto.
- **Área atendida**: o município de Palmas-TO (014), em que o destino é aceito.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: 100% dos pedidos com entrega mostram loja, destino, entregador e o trajeto pelas
  ruas no mapa real (ou no plano B, quando o serviço não responde).
- **SC-002**: Em 100% das atualizações de status, a posição do entregador fica sobre o trajeto
  exibido.
- **SC-003**: Em teste com usuários, 90% localizam a loja e o destino no mapa em menos de 10
  segundos.
- **SC-004**: O uso do serviço de mapa tem custo **zero** durante todo o desenvolvimento e as
  demonstrações.
- **SC-005**: Abrir de novo o mapa de um pedido já consultado não gera nova consulta de trajeto ao
  serviço de mapa (100% de reaproveitamento enquanto o trajeto guardado vale).
- **SC-006**: Com o serviço de mapa bloqueado, o plano B aparece em até 6 segundos e a tela de fora
  do ar do servidor aparece **0** vezes.
- **SC-007**: A atribuição exigida pela licença do serviço de mapa está visível em 100% das telas
  com mapa real.

## Assumptions

- Depende das features 001 (contrato: as rotas de trajeto e endereço entram no contrato antes do
  servidor), 002 (servidor), 004 (catálogo de erros), 007 (pedido) e 014 (endereço de entrega;
  ~~010, endereço padrão no perfil~~, trocado em 2026-12-02 para desfazer o ciclo 008 ↔ 010).
- "Palácio de Palmas" = Praça dos Girassóis (onde fica o Palácio Araguaia), confirmado pelo
  usuário. Coordenadas aproximadas da loja: -10,1845, -48,3336; o valor final é confirmado no
  plano.
- Candidatos a serviço gratuito (escolha final no `/speckit-plan`): mapas e trajetos baseados em
  dados abertos do OpenStreetMap, que exigem atribuição e têm política de uso justo nos
  servidores públicos.
- ~~A área atendida padrão é um raio de cerca de 8 km a partir da loja~~ → a área atendida é o
  **município de Palmas-TO** inteiro, incluindo o Taquaralto (014, 2026-12-02).
- A localização GPS do aparelho do cliente ("usar minha localização") está **fora do escopo**;
  o endereço é escolhido no mapa ou entre os pontos de demonstração.
- O rastreio real do entregador continua fora do escopo: o trajeto é real, o movimento é simulado.
- As prévias visuais (01–04) mostram o mapa esquemático antigo e não foram alteradas; elas são só
  ilustrativas.
