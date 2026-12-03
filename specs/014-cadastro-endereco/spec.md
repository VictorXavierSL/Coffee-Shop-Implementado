# Feature Specification: Cadastro de Endereço com CEP, Quadra e Lote

**Feature Branch**: `014-cadastro-endereco` (sem branch git; diretório `specs/014-cadastro-endereco`)

**Created**: 2026-12-02

**Status**: Draft

**Onda**: 2 (parte A), 5 (parte B) e 6 (parte C) — ver [ONDAS.md](../ONDAS.md)

**Padrão visual**: prévia 04, grupo 4 (mapa escolhendo o endereço); o formulário usa os tokens e componentes do DS — ver [ONDAS.md](../ONDAS.md), regra 8

**Input**: User description: "Uma tela de cadastro de endereço, sendo acessada no menu de edição de
perfil. Caso não tenha cadastrado, ao abrir o carrinho ele deve exigir o endereço para finalizar.
No primeiro login o usuário deve obrigatoriamente cadastrar seu endereço: CEP, quadra, lote. A API
deve validar esse endereço como válido, só sendo possível usar endereços de Palmas (Taquaralto)."

> **Ordem de implementação:** recebe o número **014** sem renumerar as outras, mas é feita junto
> das features que a usam: a obrigatoriedade no primeiro login entra com a 005, a exigência no
> carrinho com a 007, a confirmação no mapa com a 008 e o acesso pelo perfil com a 010.
> **Ondas** (2026-12-02): **014-A** na onda 2, **014-B** na onda 5 e **014-C** na onda 6; a
> exigência no carrinho entra com a 007 (onda 4). Ver `specs/ONDAS.md`.

## Clarifications

### Session 2026-12-02

- Q: Quais endereços são aceitos? → A: **Qualquer endereço do município de Palmas-TO**, do Plano
  Diretor ao **Taquaralto** (e Aurenys, Taquari etc.). A área de entrega da 008 passa a ser o
  município de Palmas, e não um raio de 8 km. A loja continua na Praça dos Girassóis.
- Q: Como o formulário se relaciona com o mapa (008/010)? → A: **Formulário + ponto no mapa.** O
  cliente preenche CEP, quadra e lote; o servidor valida e mostra o ponto no mapa da 008 para o
  cliente confirmar ou ajustar o pino. A edição de endereço da 010 passa a usar esta tela.
- Q: Como a API valida? → A: Com um **serviço de CEP gratuito real**, consultado pelo servidor
  (cidade = Palmas-TO), e o serviço de mapa da 008 para achar o ponto. A constitution foi emendada
  (1.3.0, princípio VII), com plano B simulado para quando o serviço de CEP não responder.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Cadastrar o endereço no primeiro login (Priority: P1)

Na primeira vez que o cliente entra no app (depois de criar a conta, ou na primeira entrada com
Google/Apple), ele é levado à tela de cadastro de endereço antes da Home. Ele digita o CEP; o app
preenche rua/avenida e setor a partir do CEP; ele completa quadra e lote (e, se quiser,
complemento e ponto de referência), confere o ponto no mapa e salva. Só então chega à Home.

**Why this priority**: o usuário exigiu o endereço como obrigatório no primeiro login; sem ele não
há entrega, e todos os pedidos dependem disso.

**Independent Test**: criar uma conta nova (ou entrar com a conta de demonstração "sem endereço"),
ver a tela de endereço antes da Home, tentar pular e não conseguir, cadastrar um endereço válido do
Taquaralto e chegar à Home.

**Acceptance Scenarios**:

1. **Given** uma conta sem endereço, **When** o cliente entra pela primeira vez, **Then** a tela
   de cadastro de endereço aparece antes da Home, sem opção de pular (só "Sair da conta").
2. **Given** o CEP digitado, **When** ele tem 8 dígitos, **Then** o servidor consulta o CEP e o
   app preenche rua/avenida, setor/bairro e "Palmas - TO", que o cliente pode corrigir (menos a
   cidade).
3. **Given** CEP, quadra e lote preenchidos, **When** o cliente toca em "Continuar", **Then** vê o
   ponto no mapa da 008 com o endereço por extenso, pode ajustar o pino e toca em "Confirmar
   endereço".
4. **Given** o endereço confirmado, **When** o servidor aceita, **Then** ele é salvo como
   endereço do cliente e o app segue para a Home.
5. **Given** o app fechado no meio do cadastro, **When** o cliente abre de novo, **Then** volta à
   tela de endereço, porque o cadastro ainda é obrigatório.

---

### User Story 2 - O carrinho exige o endereço para finalizar (Priority: P1)

Se, por algum motivo, o cliente chegar ao carrinho sem endereço cadastrado (ex.: conta antiga de
antes desta feature), o carrinho mostra que falta o endereço e não deixa finalizar até ele
cadastrar. Ao salvar, ele volta ao carrinho do ponto em que estava.

**Why this priority**: pedido sem endereço válido não pode ser entregue; o pedido do usuário
exige essa trava.

**Independent Test**: com uma conta sem endereço e itens no carrinho, abrir o carrinho, ver o
aviso, tentar finalizar e ser levado ao cadastro; salvar e voltar ao carrinho com os mesmos itens.

**Acceptance Scenarios**:

1. **Given** um cliente sem endereço e com itens no carrinho, **When** ele abre o carrinho (lateral
   ou completo), **Then** vê o aviso "Cadastre seu endereço para finalizar o pedido" com o botão
   "Cadastrar endereço", e "Fazer pedido" fica desativado.
2. **Given** o cadastro aberto pelo carrinho, **When** o endereço é salvo, **Then** o cliente
   volta ao carrinho com os mesmos itens e o endereço já aplicado, e a taxa de entrega é
   calculada pelo servidor.
3. **Given** um cliente com endereço, **When** ele abre o carrinho, **Then** o endereço cadastrado
   aparece no pedido, com a opção "Alterar" (que abre esta mesma tela).

---

### User Story 3 - Editar o endereço pelo perfil (Priority: P2)

Na edição de perfil (010), o cliente toca em "Endereço", vê o endereço atual na mesma tela de
cadastro, altera CEP, quadra, lote ou o pino, e salva.

**Why this priority**: o cliente muda de casa ou corrige o endereço; vem depois do cadastro
obrigatório.

**Independent Test**: no perfil, abrir "Endereço", trocar para outro endereço válido de Palmas,
salvar e ver o novo endereço no perfil e no próximo pedido.

**Acceptance Scenarios**:

1. **Given** a edição de perfil, **When** o cliente toca em "Endereço", **Then** abre a tela de
   cadastro com o endereço atual preenchido.
2. **Given** um novo endereço válido, **When** o cliente salva, **Then** ele vira o endereço dos
   próximos pedidos; pedidos já feitos mantêm o endereço que tinham.
3. **Given** a edição aberta, **When** o cliente desiste, **Then** o endereço anterior continua.

---

### User Story 4 - Recusar endereços inválidos ou fora de Palmas (Priority: P1)

O servidor só aceita endereços reais do município de Palmas-TO. CEP inexistente, CEP de outra
cidade ou ponto que não fica em Palmas são recusados com uma mensagem clara.

**Why this priority**: é a regra central pedida ("só endereços de Palmas") e protege a entrega.

**Independent Test**: tentar um CEP inexistente, um CEP de Porto Nacional e um de São Paulo, e ver
cada um recusado; depois um CEP do Taquaralto, aceito.

**Acceptance Scenarios**:

1. **Given** um CEP com formato errado (menos de 8 dígitos), **When** o cliente sai do campo,
   **Then** vê "Informe um CEP com 8 dígitos." sem consultar o servidor.
2. **Given** um CEP que não existe, **When** o servidor consulta, **Then** o cliente vê "CEP não
   encontrado. Confira os números."
3. **Given** um CEP válido de outra cidade, **When** o servidor consulta, **Then** o cliente vê
   "Entregamos apenas em Palmas - TO."
4. **Given** o pino ajustado para fora de Palmas, **When** o cliente confirma, **Then** vê
   "Esse ponto fica fora de Palmas. Ajuste o pino." e não salva.
5. **Given** quadra ou lote vazios ou com caracteres inválidos, **When** o cliente tenta
   continuar, **Then** vê a mensagem no campo correspondente.

### Edge Cases

- **CEP geral de Palmas** (um único CEP para a cidade toda, sem rua): o app não preenche
  rua/setor; o cliente digita setor e rua/avenida/alameda, e o ponto no mapa vira obrigatório.
- **Serviço de CEP não responde** ou limite atingido: o servidor usa o plano B (faixa de CEPs de
  Palmas e base de demonstração); o cliente continua, preenchendo rua e setor à mão, e o ponto no
  mapa é obrigatório. Nunca aparece a tela de fora do ar do servidor por causa disso.
- **Serviço de mapa não responde** (008): o cliente salva o endereço sem confirmar o pino; o
  ponto fica "a confirmar" e é pedido de novo no próximo pedido, quando o mapa voltar.
- **Aparelho sem internet**: vale a tela de sem internet (004).
- **Conta Google/Apple** (005): também cai no cadastro obrigatório na primeira entrada.
- **Contas de demonstração** (seed): já têm endereço em Palmas (incluindo uma no Taquaralto),
  exceto uma conta de demonstração "sem endereço", para testar o fluxo obrigatório.
- **Dados digitados com espaços, letras minúsculas ou hífen no CEP**: são normalizados (ex.:
  "77064-540" e "77064540" são iguais; "qd 12" vira "Quadra 12").
- **Endereço já usado em pedidos**: mudar o endereço não altera pedidos passados (US3).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: O app MUST ter uma **tela de cadastro de endereço**, nos temas do app, com os campos:
  **CEP** (obrigatório), **rua/avenida/alameda** (preenchida pelo CEP, editável), **setor/bairro**
  (preenchido pelo CEP, editável), **quadra** (obrigatória), **lote** (obrigatório),
  **complemento** (opcional), **ponto de referência** (opcional) e **cidade/UF**, fixa em
  "Palmas - TO".
- **FR-002**: No **primeiro login** de uma conta sem endereço (cadastro por e-mail, Google ou
  Apple), o app MUST abrir esta tela antes da Home, **sem opção de pular**; a única saída
  alternativa é "Sair da conta". A Home só abre depois do endereço salvo.
- **FR-003**: O carrinho (lateral e completo, 007) MUST exigir o endereço para finalizar: sem
  endereço cadastrado, mostra o aviso com "Cadastrar endereço" e desativa "Fazer pedido"; após
  salvar, volta ao carrinho com os mesmos itens.
- **FR-004**: A edição de perfil (010) MUST ter o item **"Endereço"**, que abre esta mesma tela com
  o endereço atual.
- **FR-005**: O **servidor** MUST validar o endereço antes de salvar: CEP existente, consultado em
  um **serviço de CEP gratuito real**; cidade = **Palmas-TO**; quadra e lote preenchidos no
  formato aceito; e ponto (coordenadas) dentro do município de Palmas (**(014-B)**, com o mapa da 008, onda 5; na 014-A o ponto fica "a confirmar"). O app MUST NOT consultar o
  serviço de CEP diretamente (princípio V).
- **FR-006**: Apenas endereços do **município de Palmas-TO** MUST ser aceitos, incluindo o
  **Taquaralto** e as demais regiões (Plano Diretor, Aurenys, Taquari etc.); qualquer outra cidade
  MUST ser recusada com "Entregamos apenas em Palmas - TO."
- **FR-007**: Depois de validar os campos, o app MUST mostrar o **ponto no mapa** (008), achado
  pelo servidor a partir do endereço, para o cliente **confirmar ou ajustar o pino**; o ponto
  ajustado MUST continuar dentro de Palmas.
- **FR-008**: O servidor MUST acessar o serviço de CEP por trás de uma interface (ponto de
  extensão), com a implementação **real** e uma **simulada** (plano B: faixa de CEPs de Palmas e
  base de demonstração), trocáveis por configuração, sem mudar o app nem o contrato.
- **FR-009**: Se o serviço de CEP não responder em até 5 segundos, o servidor MUST usar o plano B
  sem expor o erro: aceita CEPs da faixa de Palmas, pede rua e setor ao cliente e torna o ponto no
  mapa obrigatório (**(014-B)**: na 014-A o endereço fica com o ponto "a confirmar"). Essa falha MUST NOT acionar a tela de fora do ar.
- **FR-010**: O serviço de CEP MUST ser **gratuito** (sem custo, sem cartão), respeitar a política
  de uso do serviço e ter as consultas guardadas pelo servidor, para que o mesmo CEP não gere nova
  consulta enquanto o resultado guardado for válido.
- **FR-011**: Mensagens de validação MUST ser claras e no campo certo: "Informe um CEP com 8
  dígitos.", "CEP não encontrado. Confira os números.", "Entregamos apenas em Palmas - TO.",
  "Informe a quadra.", "Informe o lote.", "Esse ponto fica fora de Palmas. Ajuste o pino." Os
  códigos de erro correspondentes MUST estar no contrato (001) e no catálogo da 004.
- **FR-012**: O cliente MUST ter **um endereço cadastrado** (o endereço de entrega padrão da 010);
  o pedido usa esse endereço, e "Alterar" no carrinho abre esta tela. Vários endereços salvos
  ficam fora do escopo.
- **FR-013**: Mudar o endereço MUST NOT alterar pedidos já feitos.
- **FR-014**: O seed (002) MUST ter todas as contas de demonstração com endereço real de Palmas
  (pelo menos uma no **Taquaralto**), exceto uma conta de demonstração **sem endereço**,
  documentada no README, para testar o cadastro obrigatório.
- **FR-015**: O serviço de CEP escolhido, a política de uso, a faixa de CEPs de Palmas, o plano B
  e **como trocar de serviço** MUST estar documentados em `docs/SIMULACOES.md` e citados no
  README.
- **FR-016** (segurança de texto — **verificar no `/speckit-plan`**, pedido do usuário em
  2026-12-02): Todo texto digitado no cadastro de endereço (CEP, rua/avenida, setor, quadra,
  lote, complemento, referência) MUST ser tratado como **dado não confiável**: validado no
  servidor (tamanho máximo, formato e caracteres permitidos; a validação do app só ajuda o
  cliente e nunca substitui a do servidor) e MUST NOT ser interpretado como comando em nenhuma
  camada. O plano MUST mostrar como a feature se protege de **injeção de SQL** (consultas ao
  banco sempre parametrizadas, nunca montadas juntando texto), além de: texto enviado aos
  serviços de CEP e de mapa sempre codificado nos parâmetros (contra injeção na consulta
  externa) e texto reaproveitado no comprovante e na nota (018) sempre escapado, e quais testes
  com textos maliciosos (ex.: `' OR '1'='1`, `<script>alert(1)</script>`, quebras de linha,
  caracteres de controle e textos gigantes) entram na esteira (009).

### Key Entities

- **Endereço do cliente**: CEP, rua/avenida/alameda, setor/bairro, quadra, lote, complemento,
  ponto de referência, cidade/UF (Palmas - TO), coordenadas do pino, situação do ponto
  (confirmado ou a confirmar) e data da última alteração.
- **Consulta de CEP**: CEP, cidade, UF, rua, setor, origem (serviço real ou plano B) e validade do
  resultado guardado.
- **Área atendida**: o município de Palmas-TO (substitui o raio de 8 km assumido na 008).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: 100% das contas novas cadastram o endereço antes de ver a Home.
- **SC-002**: 0 pedidos são finalizados sem endereço cadastrado e validado.
- **SC-003**: 100% dos endereços de outras cidades testados são recusados, e 100% dos endereços
  de teste do Taquaralto e do Plano Diretor são aceitos.
- **SC-004**: Um cliente com o CEP em mãos conclui o cadastro em menos de 1 minuto e meio.
- **SC-005**: Com o serviço de CEP bloqueado, o cadastro continua possível pelo plano B em 100%
  dos testes, e a tela de fora do ar aparece 0 vezes.
- **SC-006**: O uso do serviço de CEP tem custo zero durante todo o desenvolvimento e as
  demonstrações.

## Assumptions

- Depende de 001 (contrato: as rotas e erros de endereço entram no contrato antes), 002
  (servidor e seed), 004 (catálogo de erros), 005 (primeiro login), 007 (carrinho), 008 (mapa e
  ponto) e 010 (edição de perfil).
- Palmas usa CEPs começando em 770 a 772 (faixa a confirmar no plano), e alguns CEPs são gerais
  da cidade, sem rua; por isso rua e setor são editáveis e o pino pode ser obrigatório.
- Quadra e lote não existem nos serviços de CEP; eles são validados pelo formato e pela coerência
  do ponto no mapa, que o cliente confirma.
- Candidato a serviço de CEP gratuito (escolha final no `/speckit-plan`): serviços públicos
  brasileiros de consulta de CEP, sem chave e sem custo.
- "Palmas Taquaralto" foi entendido como "Palmas, incluindo o Taquaralto" (decisão do usuário em
  2026-12-02).
- GPS do aparelho para preencher o endereço continua fora do escopo (como na 008).
