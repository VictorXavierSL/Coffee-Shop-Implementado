# Feature Specification: Autenticação e Criação de Conta

**Feature Branch**: `005-autenticacao-contas` (sem branch git; diretório `specs/005-autenticacao-contas`)

**Created**: 2026-11-27

**Status**: Draft

**Onda**: 2 — ver [ONDAS.md](../ONDAS.md)

**Padrão visual**: prévia 04, grupo 1 (entrada e conta) — ver [ONDAS.md](../ONDAS.md), regra 8

**Input**: User description: "Telas de login e criação de conta, usando os métodos de login de
nome e senha (verificar erros e fragilidades comuns) e confirmação de e-mail (sem validar de
verdade), e os logins automatizados do Google e da Apple. É possível colocar uma foto de perfil,
mas é opcional. Aceitar e-mail e nome de usuário, com um exemplo de cada já feito. Google/Apple
são só um botão que simula, mas o back fica pronto para uma implementação real. A confirmação de
e-mail verifica se o e-mail é válido e sempre aprova, sem pedir código, e isso fica documentado
junto com como remover. Aplicar as proteções de login mais comuns do mercado."

## Clarifications

### Session 2026-12-02

Pedido do usuário: "Na tela de login deve aparecer a imagem do usuário e o botão de entrar caso
ele já tenha o token de login; caso não, ele aperta e vai para uma nova tela de login para colocar
a senha e autenticar. Caso seja a primeira vez, ou ele aperte em logoff (um no menu dentro do app e
um logo na entrada, antes de logar, para trocar a conta), vai para o login completo. Assim tendo
mais uma tela."

- Q: Com sessão válida, o app mostra a tela de boas-vindas ou entra direto na Home? → A: **Sempre
  mostra a tela de boas-vindas** (foto, nome e "Entrar"). Com sessão válida, "Entrar" vai direto
  à Home; com sessão vencida, "Entrar" abre a tela nova de senha. Substitui o "entra direto" do
  README (Launch) e da US1, cenário 5; o README deve ser atualizado na entrega da 005.
- Q: Quantas contas o aparelho lembra na tela de boas-vindas? → A: **Só a última conta.**
  "Trocar de conta" a esquece e abre o login completo; entrar com outra conta substitui a
  lembrada.
- Q: Conta lembrada de Google ou Apple com sessão vencida: o que faz "Entrar"? → A: **Repete a
  autorização simulada do provedor** e volta à Home, **sem tela de senha**.
- Q: A tela de senha tem "Esqueci minha senha"? → A: **Sim, com o desenho de uma recuperação
  real** (código de 6 dígitos, válido por 15 min, uso único, resposta que não revela se a conta
  existe) e **envio de e-mail simulado**: o servidor guarda a mensagem numa **caixa de entrada de
  demonstração**, que o app mostra como aviso, por uma rota só do modo de demonstração; o código
  também aparece no terminal do servidor. Trocar pelo envio real não muda o app nem o contrato
  (US6, FR-020 a FR-023).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Entrar com e-mail ou nome de usuário (Priority: P1)

Um cliente com conta digita seu e-mail **ou** seu nome de usuário e a senha e entra no app.

**Why this priority**: sem login não há acesso às demais funcionalidades.

**Independent Test**: com os dois usuários de demonstração documentados no README, entrar uma
vez com o e-mail e outra com o nome de usuário; os dois chegam à Home.

**Acceptance Scenarios**:

1. **Given** o usuário de demonstração por e-mail, **When** ele informa e-mail e senha corretos,
   **Then** entra e vê a Home.
2. **Given** o usuário de demonstração por nome de usuário, **When** ele informa o nome de
   usuário e a senha corretos, **Then** entra e vê a Home.
3. **Given** credenciais incorretas, **When** ele tenta entrar, **Then** vê a mensagem genérica
   "Usuário ou senha incorretos", sem revelar qual dos dois está errado.
4. **Given** campos vazios ou mal formatados, **When** ele tenta entrar, **Then** o app indica o
   campo com problema antes de enviar.
5. **Given** um login bem-sucedido, **When** o app é fechado e reaberto dentro da validade da
   sessão, **Then** vê a tela de boas-vindas com a sua foto e o seu nome, e um toque em "Entrar"
   leva à Home sem pedir a senha (US5).

---

### User Story 5 - Boas-vindas com a foto e entrada rápida (Priority: P1)

Quem já entrou neste aparelho vê, ao abrir o app, uma tela de boas-vindas com a sua foto (ou as
iniciais), o seu nome e o botão "Entrar". Se a sessão ainda vale, um toque leva à Home. Se a
sessão venceu, o toque abre uma **tela de senha** com a mesma foto e o mesmo nome, onde ele só
digita a senha. Nessa tela de boas-vindas também há "Trocar de conta", que encerra e esquece a
conta e leva ao login completo.

**Why this priority**: é a primeira tela que o cliente vê toda vez que abre o app.

**Independent Test**: entrar com a conta de demonstração, fechar e abrir o app (boas-vindas →
"Entrar" → Home); forçar a sessão a vencer e repetir (boas-vindas → "Entrar" → tela de senha →
Home); tocar em "Trocar de conta" e ver o login completo.

**Acceptance Scenarios**:

1. **Given** uma conta lembrada com sessão válida, **When** o app abre, **Then** mostra a tela de
   boas-vindas (foto, nome, "Entrar", "Trocar de conta"), e "Entrar" leva à Home.
2. **Given** uma conta lembrada com sessão vencida, **When** o cliente toca em "Entrar", **Then**
   abre a tela de senha com a foto e o nome; com a senha certa, vai à Home.
3. **Given** a tela de boas-vindas, **When** o cliente toca em "Trocar de conta", **Then** a
   sessão é encerrada no servidor, a conta é esquecida no aparelho e abre o login completo.
4. **Given** o cliente dentro do app, **When** ele toca em "Sair" (perfil ou menu), **Then** a
   sessão é encerrada, a conta é esquecida e a próxima abertura mostra o login completo.
5. **Given** a primeira abertura no aparelho (nenhuma conta lembrada), **When** o app abre,
   **Then** segue o fluxo atual (Onboarding e login completo).
6. **Given** uma conta lembrada de Google ou Apple com sessão vencida, **When** o cliente toca em
   "Entrar", **Then** vê a autorização simulada do provedor (US3) e volta à Home, sem tela de
   senha; se cancelar, fica na tela de boas-vindas.

---

### User Story 6 - Recuperar a senha com código (envio de e-mail simulado) (Priority: P2)

Na tela de senha (ou no login completo), o cliente toca em "Esqueci minha senha" e informa o
e-mail ou o nome de usuário. O servidor gera um código e o "envia". Na demonstração, o e-mail
não sai de verdade: ele cai numa **caixa de entrada de demonstração**, e o app mostra o aviso
"📬 Caixa de demonstração: Coffee Shop — seu código é 482913". O cliente digita o código, cria
uma senha nova e volta à tela de senha para entrar.

**Why this priority**: toda tela de senha precisa de saída para quem esqueceu; e o fluxo já fica
no formato de uma recuperação real, pronto para receber o envio de e-mail de verdade.

**Independent Test**: com a conta de demonstração por e-mail, tocar em "Esqueci minha senha",
ver o aviso da caixa de demonstração com o código, criar uma senha nova e entrar com ela; depois,
conferir que a senha antiga não funciona e que as outras sessões caíram.

**Acceptance Scenarios**:

1. **Given** a tela de senha, **When** o cliente toca em "Esqueci minha senha" e informa o e-mail
   ou o usuário, **Then** vê "Se existir uma conta, enviamos um código", **a mesma mensagem**
   para contas que existem e que não existem.
2. **Given** o modo de demonstração ligado e uma conta existente, **When** o código é gerado,
   **Then** o app mostra o aviso da caixa de demonstração com o código, e tocar nele abre o
   "e-mail" completo; o código também aparece no terminal do servidor.
3. **Given** o código certo e dentro de 15 minutos, **When** o cliente cria uma senha válida
   (FR-009), **Then** a senha é trocada, todas as sessões da conta são encerradas e ele volta à
   tela de senha com "Senha alterada. Entre com a nova senha."
4. **Given** um código errado, vencido ou já usado, **When** o cliente tenta usar, **Then** vê
   "Código inválido ou vencido. Peça um novo." ; depois de 5 erros, precisa pedir outro código.
5. **Given** o pedido de código, **When** o cliente pede de novo, **Then** só pode pedir outro
   depois de 60 segundos, e o código anterior deixa de valer.
6. **Given** o modo de demonstração desligado (envio real), **When** o código é gerado, **Then**
   nenhum aviso aparece no app: o código vai só por e-mail, e as telas e o contrato são os mesmos.

---

### User Story 2 - Criar conta com confirmação de e-mail simulada (Priority: P1)

Um novo cliente informa nome, nome de usuário, e-mail e senha (e, se quiser, uma foto). O app
verifica se o e-mail é válido, mostra a etapa de confirmação de e-mail, que é aprovada
automaticamente, e a conta fica pronta para uso.

**Why this priority**: permite que qualquer avaliador experimente o app com a própria conta.

**Independent Test**: criar uma conta nova, passar pela confirmação automática e entrar com ela
por e-mail e por nome de usuário.

**Acceptance Scenarios**:

1. **Given** dados válidos e únicos, **When** o cliente cria a conta, **Then** vê a etapa
   "Confirmando e-mail" seguida de "E-mail confirmado", sem precisar digitar código, e fica
   logado.
2. **Given** um e-mail com formato inválido, **When** ele tenta criar a conta, **Then** vê
   "E-mail inválido" e a conta não é criada.
3. **Given** um e-mail ou nome de usuário que já existe, **When** ele tenta criar a conta,
   **Then** vê uma mensagem indicando qual campo já está em uso.
4. **Given** uma senha fraca, **When** ele tenta criar a conta, **Then** vê quais requisitos
   faltam.
5. **Given** o cadastro sem foto, **When** a conta é criada, **Then** o perfil mostra um avatar
   padrão com as iniciais.

---

### User Story 3 - Entrar com Google ou Apple (simulado) (Priority: P2)

O cliente toca em "Continuar com Google" ou "Continuar com Apple". O app simula a autorização
do provedor e o cliente entra com uma conta de demonstração vinculada àquele provedor.

**Why this priority**: o protótipo exige os botões; a integração real fica para depois.

**Independent Test**: tocar em cada botão e chegar à Home com a conta de demonstração do
provedor; conferir em `docs/SIMULACOES.md` como trocar pela integração real.

**Acceptance Scenarios**:

1. **Given** a tela de login, **When** o cliente toca em "Continuar com Google", **Then** vê uma
   etapa de autorização simulada e entra com a conta de demonstração Google.
2. **Given** a tela de login, **When** o cliente toca em "Continuar com Apple", **Then** o mesmo
   acontece com a conta de demonstração Apple.
3. **Given** a autorização simulada, **When** o cliente cancela, **Then** volta ao login sem
   erro.

---

### User Story 4 - Proteção contra tentativas repetidas (Priority: P2)

Depois de várias senhas erradas seguidas, a conta fica temporariamente bloqueada para novas
tentativas.

**Why this priority**: é a fragilidade mais comum em logins (força bruta).

**Independent Test**: errar a senha 5 vezes seguidas e verificar o bloqueio temporário com a
mensagem de quanto tempo falta.

**Acceptance Scenarios**:

1. **Given** 5 tentativas erradas seguidas para a mesma conta, **When** o cliente tenta de
   novo, **Then** vê "Muitas tentativas. Tente novamente em X minutos", mesmo com a senha certa.
2. **Given** o bloqueio expirado, **When** o cliente informa a senha certa, **Then** entra
   normalmente e o contador zera.

### Edge Cases

- Espaços antes ou depois do e-mail ou do nome de usuário são ignorados; e-mail não diferencia
  maiúsculas de minúsculas.
- Nome de usuário com caracteres não permitidos é rejeitado com mensagem clara.
- Sessão expirada durante o uso leva à **tela de senha** da conta lembrada (ou à autorização do
  provedor, se Google/Apple), com a mensagem "Sessão expirada. Entre novamente."; depois de
  entrar, o cliente volta ao que estava fazendo.
- Perda de conexão durante o login ou o cadastro mostra o aviso de fora do ar (feature 002), e
  não "senha incorreta".
- Toques repetidos no botão de entrar ou criar conta não geram envios duplicados.
- Foto de perfil grande demais ou em formato não suportado é recusada com mensagem clara.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: O sistema MUST permitir login com **e-mail ou nome de usuário** + senha.
- **FR-002**: O sistema MUST ter ao menos um usuário de demonstração pronto para login por
  e-mail e outro por nome de usuário, ambos listados no README.
- **FR-003**: O sistema MUST permitir criar conta com nome, nome de usuário, e-mail, senha e
  confirmação de senha; a foto de perfil é opcional. (021) O cadastro MUST ter também a caixa
  obrigatória de aceite dos Termos de Uso e da Política de Privacidade; o primeiro acesso por
  Google ou Apple passa pela tela de aceite, e uma versão nova dos termos pede novo aceite no
  próximo login, antes da Home (e antes do endereço obrigatório da FR-016). Login e boas-vindas
  MUST ter o rodapé "Projeto de estudo, sem fim comercial · Créditos".
  (022) Toda conta nova MUST receber o cupom de boas-vindas `BEMVINDO10`.
  (024 e 026) Toda conta MUST ter um papel (cliente ou ADM); conta ADM entra no Painel de ADM.
  Conta **bloqueada** (suspensa, 026) ou **em análise** (030) MUST ver, depois de credenciais
  corretas, a inter tela da 030 (~~"Sua conta está suspensa. Motivo: …" no login~~); com
  credenciais erradas, vale a mensagem genérica.
  (024, clarify) Conta **ADM** entra **só com senha**: Google/Apple, "Entrar" direto na
  boas-vindas e conta lembrada não valem para ela; o login mostra "Contas ADM entram só com
  senha.". (028) A mesma regra vale para a conta **entregador**, que entra no Painel do
  entregador (só no celular).
- **FR-004**: O sistema MUST validar o formato do e-mail e a unicidade do e-mail e do nome de
  usuário.
- **FR-005**: A confirmação de e-mail MUST ser simulada: o formato é verificado e a confirmação
  é sempre aprovada, sem envio de código. Isso MUST estar documentado em `docs/SIMULACOES.md`,
  com instruções para ligar uma verificação real.
- **FR-006**: Os botões "Continuar com Google" e "Continuar com Apple" MUST simular a
  autorização e entrar com contas de demonstração específicas de cada provedor.
- **FR-007**: O servidor MUST tratar os provedores de login externo por um ponto de extensão
  próprio, de modo que uma integração real possa substituir a simulação sem mudar as telas nem
  o contrato da API.
- **FR-008**: Senhas MUST ser guardadas apenas de forma protegida (hash com salt) e nunca
  devolvidas pela API.
- **FR-009**: A senha MUST ter no mínimo 8 caracteres, com ao menos uma letra e um número.
- **FR-010**: Credenciais inválidas MUST gerar a mensagem genérica "Usuário ou senha
  incorretos".
- **FR-011**: Após 5 tentativas erradas seguidas, a conta MUST ficar bloqueada para login por
  15 minutos. (Ondas, 2026-12-02) Já entregue na **onda 1** pela 001/002 base (`429
  account_locked` com o tempo restante); a 005 só estende a regra ao login por usuário e às contas
  lembradas. (Lições de sistemas semelhantes, 2026-12-02 — 001 research R11) A contagem é pelo
  identificador digitado, **exista a conta ou não**, com a mesma resposta e o mesmo tempo; no
  login por usuário, e-mail e usuário da mesma conta MUST somar no mesmo contador. **Decidido no
  plano da 005 (dono, 2026-12-02):** a conta lembrada usa um **cookie `HttpOnly`** na web e o
  **cofre do sistema** no celular (o token de acesso fica só em memória), e entra um **limite por
  IP** de 20 falhas em 15 min (research R1 e R2). ~~A decidir:~~ onde a "conta lembrada" guarda a sessão — no web, `localStorage`
  pode ser lido por script injetado (opções: só memória, cookie `HttpOnly` ou armazenamento seguro
  no celular) — e se entra um limite por IP contra o bloqueio proposital de contas alheias.
- **FR-012**: A sessão MUST expirar (validade padrão de 24 horas) e o logout MUST invalidá-la no
  servidor.
- **FR-013**: Entradas MUST ser validadas no app (retorno imediato) e no servidor (fonte de
  verdade).
- **FR-014**: A foto de perfil, opcional, MUST poder ser escolhida da **galeria ou tirada com a
  câmera** do aparelho, e pode ser trocada ou removida depois (**(010)**: trocar ou remover pelo perfil, onda 6; a rota já entra na 005). A foto é enviada ao servidor e
  ligada à conta, em formato JPG ou PNG de até 5 MB, redimensionada antes do envio. Decisão do
  usuário em 2026-11-27: é uma exceção ao princípio X da constitution (só dependências de
  animação), e o `/speckit-plan` MUST justificar por escrito o pacote de galeria/câmera
  escolhido.
- **FR-015**: Mensagens de erro MUST NOT expor detalhes técnicos (stack, SQL, nomes internos).
- **FR-016**: No **primeiro login** de uma conta sem endereço (e-mail, nome de usuário, Google ou
  Apple), o app MUST levar ao **cadastro de endereço obrigatório da 014** antes da Home, sem opção
  de pular (decisão do usuário, 2026-12-02).
- **FR-017**: Com uma conta lembrada no aparelho, o app MUST abrir na **tela de boas-vindas**
  (foto ou iniciais, nome, "Entrar" e "Trocar de conta"). "Entrar" MUST ir direto à Home se a
  sessão vale, e MUST abrir a **tela de senha** (mesma foto e nome, só o campo de senha) se a
  sessão venceu. A tela de senha segue as mesmas regras de login (FR-010, FR-011, FR-013). Para
  contas de **Google ou Apple**, "Entrar" com sessão vencida MUST repetir a autorização simulada do
  provedor (FR-006), sem tela de senha.
- **FR-018**: "Sair" (dentro do app) e "Trocar de conta" (na tela de boas-vindas) MUST encerrar a
  sessão no servidor e **esquecer a conta no aparelho**; a próxima abertura MUST mostrar o login
  completo.
- **FR-019**: O aparelho MUST lembrar **só a última conta** que entrou (foto, nome e identificador
  de login, nunca a senha); entrar com outra conta substitui a lembrada.
- **FR-020**: A tela de senha e o login completo MUST ter "Esqueci minha senha". O pedido MUST
  aceitar e-mail ou nome de usuário e responder **sempre a mesma mensagem** ("Se existir uma
  conta, enviamos um código"), sem revelar se a conta existe. Contas só de Google/Apple sem senha
  recebem a orientação de entrar pelo provedor, pelo mesmo canal (caixa ou e-mail).
- **FR-021**: O código de recuperação MUST ter 6 dígitos, valer **15 minutos**, ser de **uso
  único**, aceitar no máximo **5 tentativas** e poder ser pedido de novo só após **60 segundos**
  (o anterior deixa de valer). Ao trocar a senha, todas as sessões da conta MUST ser encerradas.
- **FR-022**: O envio do código MUST ficar atrás de um ponto de extensão no servidor (um
  "carteiro"), com a implementação **simulada** (caixa de entrada de demonstração + terminal do
  servidor) e espaço para a **real** (e-mail de verdade), trocáveis por configuração. As rotas de
  recuperação MUST responder igual nos dois modos e **nunca** devolver o código.
- **FR-023**: A caixa de entrada de demonstração MUST ser lida por uma **rota exclusiva do modo de
  demonstração**, desligada quando o modo real estiver ativo; o app MUST mostrar o aviso "📬 Caixa
  de demonstração" só quando essa rota estiver ligada. Tudo isso, e **como ligar o envio real**,
  MUST estar documentado em `docs/SIMULACOES.md`.
- **FR-024** (segurança de texto — **verificar no `/speckit-plan`**, pedido do usuário em
  2026-12-02): Todo texto digitado no login, no cadastro, na tela de senha e na recuperação
  (e-mail, nome de usuário, nome, senha, código de recuperação) MUST ser tratado como **dado
  não confiável**: validado no servidor (tamanho máximo, formato e caracteres permitidos; a
  validação do app só ajuda o cliente e nunca substitui a do servidor) e MUST NOT ser
  interpretado como comando em nenhuma camada. O plano MUST mostrar como a feature se protege de
  **injeção de SQL** (consultas ao banco sempre parametrizadas, nunca montadas juntando texto),
  além de: login que não pode ser burlado por texto especial, senha e código nunca gravados em
  log, e quebras de linha recusadas no e-mail (contra injeção na mensagem da caixa de
  demonstração), e quais testes com textos maliciosos (ex.: `' OR '1'='1`,
  `<script>alert(1)</script>`, quebras de linha, caracteres de controle e textos gigantes) entram
  na esteira (009).

### Key Entities

- **Usuário**: nome, nome de usuário (único), e-mail (único), senha protegida, foto opcional,
  provedor de origem (senha, Google, Apple), e-mail confirmado (sim/não). ~~tentativas falhas e bloqueio até~~ → ficam na tabela de tentativas (`login_attempts`, chave `user:<id>`), não no usuário (plano, 2026-12-02).
- **Sessão**: token, usuário, data de criação e validade.
- **Conta lembrada** (no aparelho, uma só): nome, foto (ou iniciais), identificador de login
  (e-mail ou nome de usuário), provedor de origem e a sessão atual, se houver. Nunca a senha.
- **Código de recuperação**: conta, código (guardado de forma protegida), validade, usado
  (sim/não), tentativas e data do pedido.
- **Mensagem da caixa de demonstração**: destinatário, assunto, texto com o código e data; existe
  só no modo de demonstração.
- **Identidade externa**: vínculo entre usuário e provedor (Google/Apple) com o identificador
  do provedor.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Um novo cliente cria a conta e chega à Home em menos de 2 minutos.
- **SC-002**: 100% das tentativas com credenciais inválidas mostram a mesma mensagem genérica.
- **SC-003**: A 6ª tentativa errada seguida é sempre bloqueada, e o bloqueio termina em 15
  minutos.
- **SC-004**: Nenhuma senha aparece em texto legível no banco, nas respostas da API ou nos
  registros.
- **SC-005**: Os quatro caminhos de login (e-mail, nome de usuário, Google, Apple) funcionam com
  os dados de demonstração na primeira tentativa.
- **SC-006**: Com uma conta lembrada e sessão válida, o cliente chega à Home com **1 toque** a
  partir da abertura do app.
- **SC-007**: A recuperação de senha pela caixa de demonstração é concluída em menos de 2
  minutos, e 100% dos pedidos de código (conta existente ou não) mostram a mesma mensagem.
- **SC-008**: Com o modo de demonstração desligado, o código de recuperação aparece **0** vezes
  no app e nas respostas da API.

## Assumptions

- Depende da feature 002 (servidor mock com banco).
- Os números de bloqueio (5 tentativas, 15 min) e de sessão (24 h) são padrões de mercado
  adotados e podem ser ajustados no plano.
- A tela de login atual (`lib/scenes/login`) é estendida; a tela de criação de conta é uma cena
  nova.
- ~~Recuperação de senha está fora do escopo.~~ → entrou na clarificação de 2026-12-02 (US6, FR-020 a
  FR-023).
- A animação de transição do login (café fumegante) é da feature 003.
