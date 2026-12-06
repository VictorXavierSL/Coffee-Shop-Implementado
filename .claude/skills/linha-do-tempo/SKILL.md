---
name: linha-do-tempo
description: Linha do tempo do projeto Coffee Shop (Mobile II), com tudo o que foi feito, decidido e o que falta. Use quando o usuário pedir a linha do tempo, o histórico, o "onde paramos", ou quiser registrar um novo passo.
argument-hint: "Vazio para ver a linha do tempo; ou 'adicionar: <o que aconteceu>' para registrar um novo passo"
user-invocable: true
---

# Linha do tempo — Coffee Shop (Mobile II)

## Como usar esta skill

- **Sem argumento:** mostre ao usuário a linha do tempo abaixo, de forma resumida: as etapas,
  as decisões vigentes, o estado atual e o próximo passo. Ofereça detalhar qualquer etapa.
- **`adicionar: <texto>`:** acrescente uma nova entrada ao final de "Etapas", com a data de hoje
  (AAAA-MM-DD). Se houver decisões novas, atualize também "Decisões vigentes" e "Estado atual".
  Não apague entradas antigas; se uma decisão mudar, marque a antiga como ~~substituída~~ e diga
  por qual.
- Antes de afirmar algo do "Estado atual", confira no repositório (git status, arquivos), porque
  esta anotação pode estar desatualizada.
- Regras permanentes do usuário: o **README.md prevalece** sobre o que ele escrever. Sempre que
  houver divergência, pergunte. Dúvidas ou decisões importantes também se perguntam, nunca se
  decidem sozinho.

---

## Etapas

### 2026-11-27 — 1. Repositório trazido para a máquina
- A pasta `C:\Users\joaov\Downloads\projecto` estava vazia (git sem commits).
- O repositório `VictorXavierSL/Designer-Systen-model-viwer-Aulas-Mobile-2` foi ligado como
  `origin`, e o branch `main` foi baixado. O remoto também tem o branch
  `teste/telas-de-estado-e-testes`.
- Conteúdo: app Flutter MVVM (`lib/`), `packages/design_system` (tokens + 18 componentes +
  Sample App) e `packages/core` (modelos, `ApiClient`, servidor mock em memória, repositórios).

### 2026-11-27 — 2. Primeira tentativa de instalar o spec-kit (bloqueada)
- A máquina não tinha Python nem `uv`. O instalador do `uv` via `irm | iex` e o download do
  binário portátil foram bloqueados pelas permissões da sessão.
- O spec-kit 1.4.5 não publica mais zips de template (vêm embutidos no CLI).

### 2026-11-27 — 3. Esboço da constitution
- Criado `docs/CONSTITUTION_ESBOCO.md` a partir do README, `docs/ARQUITETURA.md` e
  `docs/DESIGN_SYSTEM.md`: 7 princípios (camadas, cenas MVVM, tokens, componentes, contrato de
  API, testabilidade, simplicidade).
- Pedido do usuário: o backend é um **servidor mock** e o front recebe todos os dados dele.
  Virou o princípio V (não negociável).

### 2026-11-27 — 4. Separação em dois repositórios
- Primeiro foram criadas pastas locais `coffee-shop-design-system` e `coffee-shop-app`. O app
  chegou a buscar o DS pelo git, mas o usuário esclareceu que o repositório do DS é **só uma
  cópia** e o app continua com `packages/design_system`. Essa mudança foi desfeita.
- Resultado final, enviado ao GitHub:
  - **`VictorXavierSL/Coffee-Shop-Implementado`**: implementação completa (app + core + DS +
    docs + esboço da constitution). O commit inicial do GitHub (README de uma linha) foi
    mesclado mantendo o nosso README.
  - **`VictorXavierSL/Designer-Systen-model-viwer-Aulas-Mobile-2`**: agora só o Design System
    (`lib/`, `example/`, `pubspec.yaml`, `docs/DESIGN_SYSTEM.md`, README avisando que é cópia).
    Commits `7017cb2` e `b77bf0b`, sem reescrever histórico (o app antigo segue no `a2597f5`).
- A pasta `projecto` foi limpa e passou a conter o **Coffee-Shop-Implementado**. As pastas
  auxiliares foram apagadas.

### 2026-11-27 — 5. Análise do código da API
- Linguagem: **Dart**. Contrato `ApiClient.send(ApiRequest) → ApiResponse`; servidor em memória
  `MockApiClient` + `MockDatabase` (latência de 450 ms, JSON serializado); `AuthorizedApiClient`
  (Decorator do token); 10 rotas em `docs/API.md`; 8 testes de contrato.
- Pontos de atenção: `GET /orders/{id}` altera o pedido; dados e sessão só em memória; token
  sem expiração; senha em texto puro; sem cliente HTTP real; contrato só em Markdown.

### 2026-11-27 — 6. Regra de trabalho registrada
- O README prevalece; divergências e dúvidas importantes são perguntadas; esperar o comando do
  usuário quando ele pedir. Gravado também na memória do Claude.

### 2026-11-27 — 7. Spec-kit instalado e configurado para o Claude
- `uv` 0.13.10 instalado via **winget**; `specify-cli` **1.4.5** (versão estável) instalado com
  `uv tool install ... @v1.4.5`.
- `specify init --here --integration claude --script ps` criou `.specify/` (templates, scripts
  PowerShell, memória) e as skills `/speckit-*` em `.claude/skills/`.
- `.gitignore` recebeu `.claude/settings.local.json` e `.env`.

### 2026-11-27 — 8. Protótipo (`prototipo.txt`) e respostas do usuário
O usuário escreveu o protótipo e respondeu 15 perguntas, mais 3 de arquitetura:
1. Backend: servidor mock **separado do app**, com **Postgres** e instruções para rodar.
2. Login: aceitar **e-mail e nome de usuário**, com um exemplo de cada já pronto.
3. Endereços: todos simulados em **Palmas-TO**.
4. Tamanhos: manter P/M/G, cada um com seu **ml**, trocando de um para outro.
5. Dependências: integrações simuladas **sem pacotes extras**, exceto os de animação; a
   integração real fica "a definir".
6. Google/Apple: só **botão que simula**, mas o back pronto para a implementação real.
7. Loja: **Praça dos Girassóis**.
8. Pagamento: esperar a resposta do banco e, se falhar, já pedir o **estorno**. Recomendação
   aceita: pendente → aprovado/recusado → estornado, com chave de idempotência.
9. Resultado do pagamento: **aleatório**, mas com produtos que sempre falham e outros que
   sempre aprovam (aprovar é a prioridade); documentar e explicar como remover.
10. E-mail: validar o formato e **sempre aprovar**, sem código; documentar e explicar como
    remover.
11. Segurança: proteções **mais comuns do mercado**, e uma esteira de testes marcada para
    depois.
12. Animações simples, **separadas e identificadas** para serem trocadas no futuro.
13. Popup da indicação do dia: **aleatório**.
14. Carrinho lateral: aparece **sempre que possível, menos no mapa interativo**, e leva à
    tela completa.
15. Dividir em features e deixar pronto para os outros comandos do spec-kit.
- Arquitetura: servidor em **Dart (shelf)**; o `MockApiClient` em memória fica **só para
  testes**; fluxo de pagamento com estorno aprovado.

### 2026-11-27 — 9. Constitution 1.0.0
- Criada em `.specify/memory/constitution.md` pela skill `speckit-constitution`, com 10
  princípios: I camadas · II cenas MVVM · III tokens/Figma · IV componentes · V servidor mock
  separado como única fonte de dados · VI contrato de API primeiro · VII integrações simuladas,
  documentadas e substituíveis · VIII segurança de mercado · IX testabilidade · X dependências
  mínimas.

### 2026-11-27 — 10. Especificações criadas e clarificadas
- Specs escritas pela skill `speckit-specify`, cada uma com `checklists/requirements.md`.
- Respostas às clarificações: foto de perfil da **galeria/câmera** (exceção ao princípio X, a
  justificar no plano); **qualquer cliente avalia qualquer café** (uma avaliação por café,
  editável); o mapa serve para **acompanhar a entrega e escolher o endereço**.

### 2026-11-27 — 11. Spec do contrato da API e moeda
- Nova spec do contrato, que precisa ficar **evidente no README** (seção "Contrato da API" com
  a tabela de rotas) e ter versão legível por máquina (OpenAPI 3, a confirmar no plano).
- Moeda: **real (R$)**, obrigatório.

### 2026-11-27 — 12. Renumeração e constitution 1.1.0
- As specs foram renumeradas na ordem de implementação (abaixo) e `.specify/feature.json` foi
  apontado para `specs/001-contrato-api`.
- Constitution **1.1.0**: real (R$) obrigatório em app, API, seed e documentação.

### 2026-11-27 — 13. Esta skill criada
- `.claude/skills/linha-do-tempo/SKILL.md`.

### 2026-11-27 — 14. Configuração portátil e commit
- Criado o `CLAUDE.md` com as regras de trabalho, que antes estavam só na memória local do
  Claude e não iam para outra máquina.
- Commit `32bbfdb`, enviado ao Coffee-Shop-Implementado: spec-kit, constitution, specs,
  `prototipo.txt`, esta skill, `CLAUDE.md` e `.gitignore`.
- Ficam fora do git, de propósito: `.claude/settings.local.json` (permissões) e
  `.specify/feature.json` (feature ativa, recriada em cada máquina).

### 2026-11-27 — 15. Branch `dev` e regra de pull request
- Criada a branch **`dev`** a partir da `main` (`0c31b7e`) e enviada ao GitHub.
- Regra nova: todo trabalho acontece na `dev`; **nunca** commitar ou fazer merge direto na
  `main`; quando o usuário pedir, abrir um pull request `dev` → `main`, e o merge fica com ele.
  Registrada no `CLAUDE.md`.

### 2026-11-27 — 16. Prévia visual 01 (não implementada)
- Criada uma página HTML só visual, com 16 telas (atuais + planejadas nas specs), usando os
  tokens do Design System, preços em R$, Palmas-TO e as animações simples planejadas.
- A pedido do usuário, ela virou a skill **`/visual-nao-implementado-01`** e foi para o git
  (`.claude/skills/visual-nao-implementado-01/index.html`).
- Os dados dela são ilustrativos e não são decisões. Mudanças visuais vão para uma nova versão
  (`-02`).

### 2026-11-27 — 17. Spec das inter telas e renumeração
- Nova spec **004 — Inter telas: loading e erros previstos**. Todo loading que bloqueia a tela
  usa o café fumegante (aparece após 300 ms, fica no mínimo 600 ms, e após 15 s vira "fora do
  ar"). Ela traz o catálogo de cada erro previsto (código do contrato → inter tela, texto,
  ação) e a prioridade entre erros.
- Divisão decidida pelo usuário: a **003** fica com o **visual** (componentes e animações) e a
  **004** com o **onde e quando**.
- A 004 entrou logo depois da 003; as antigas 004–008 viraram **005–009**.
- A prévia `visual-nao-implementado-01` não foi alterada: as etiquetas dentro dela seguem a
  numeração antiga (a conversão está no `SKILL.md` dela).

### 2026-11-27 — 18. Pull request pendente e troca de máquina
- O usuário pediu o PR `dev` → `main`. O `gh` 2.106.0 foi instalado (winget) nesta máquina,
  mas falta o login (`gh auth login`), então o **PR ainda não foi aberto**.
- Na `dev`, à frente da `main`: `a22a996`, `422ab54`, `af02628` e este registro.
- O usuário encerrou a sessão para continuar em outra máquina.

### 2026-11-27 — 19. Nova máquina e PR #1 mesclado
- Repositório clonado em outra máquina (branch `dev`), com Flutter 3.47.9. As pastas de
  plataforma (`android/`, `ios/`, `web/`) foram geradas com `flutter create`, sem ir para o git.
- O **PR #1 `dev` → `main`** foi aberto e mesclado pelo usuário (`5a2b5b3`). A `main` agora tem
  o mesmo conteúdo da `dev`.
- No Flutter 3.47, `package:flutter/widgets.dart` não exporta mais `TextInputAction`. O
  `AppTextField` precisa importar `package:flutter/services.dart`. Essa correção foi aplicada
  só localmente e **não foi commitada**, porque o projeto está na fase de specs.
- Spec-kit conferido nesta máquina: arquivos íntegros, `.specify/feature.json` recriado,
  Python 3.13 + PyYAML instalados (só usados por presets). As skills do repositório ficam
  visíveis na pasta-mãe `Downloads\Project` por uma junção em `.claude\skills`, fora do git.

### 2026-11-27 — 20. Resultado do pagamento em tela inteira (clarify da 003) e prévia 02
- `/speckit-clarify` na spec **003**, com nota na **004**. O resultado do pagamento ocupa a
  **tela inteira, como se o celular fosse a xícara**:
  - Aprovado: o café marrom sobe e enche a tela, e um "certo" branco aparece desenhado como
    leite (latte art), com "Compra concluída!" e "Seu pagamento foi confirmado e o pedido já
    está sendo preparado."
  - Recusado/estornado: uma fumaça vermelha sobe e cobre a tela, com um X branco no meio.
  - Não avança sozinho. Dois botões: aprovado = "Acompanhar pedido" + "Voltar ao cardápio";
    recusado = "Tentar outra forma" + "Voltar ao cardápio"; estornado = "Voltar ao carrinho" +
    "Voltar ao cardápio".
  - Entrada e saída são **um movimento contínuo**: depois do toque, o líquido ou a fumaça
    continua subindo e passa pela tela, com a borda de trás ondulada revelando o destino.
  - **Obs:** o destino de "Acompanhar pedido" foi alterado no ponto 38 (vai à tela de
    detalhamento do pedido, 016, e não direto ao mapa).
- A 004 recebeu a nota e as ações novas no catálogo (FR-005), com a linha de pagamento aprovado.
- Criada a prévia **`/visual-nao-implementado-02`** com essas telas e com o café fumegante no
  "processando pagamento". A 01 não foi alterada.

### 2026-11-27 — 21. Spec 010: cadastro de cartões
- `/speckit-specify` criou a **010 — Cadastro de cartões de demonstração**: tela simples, nos
  temas do app, acessada pelo pagamento ("Adicionar cartão") e pelo perfil ("Meus cartões").
- Decisões do usuário: é **só teste**, sem confirmar o cartão (confere apenas o formato); entra
  como **010**, depois de todas, sem renumerar.
- Para não contrariar a 007, o cartão salvo guarda só bandeira, 4 últimos dígitos, nome e
  validade; o CVV é pedido a cada compra. A FR-012 da 007 recebeu essa exceção.
- **Obs:** numeração alterada no ponto 24 (esta spec virou a **011**).

### 2026-11-27 — 22. Spec 011: sons e nova animação de erro
- `/speckit-specify` criou a **011 — Sons das telas de animação e dos botões**: cada tela de
  animação tem um som curto no tema de café; o fora do ar tem som de energia desligando e da
  caneca caindo; os botões têm um clique baixo e agradável. Sons de bases gratuitas, com créditos
  em `docs/CREDITOS.md`, opção "Sons do app" no perfil e respeito ao modo silencioso.
- Decisões do usuário: **exceção ao princípio X** para o pacote de áudio (a justificar no
  plano, como a foto de perfil); número **011**, depois de todas.
- A tela "algo deu errado" passa a mostrar a **xícara caindo e derramando o café**, registrado na
  003 (mesmo identificador `coffee_spilled`).
- **Obs:** alterado nos pontos 24 (esta spec virou a **012**) e 27 (sons macios por local e tipo;
  o som do fora do ar virou xícara caindo + letreiro dando choque).

### 2026-11-27 — 23. Tela de sem internet (clarify da 003 e da 004)
- Nova inter tela **`no_internet`**, separada do fora do ar do servidor: uma xícara cujo vapor
  desenha o Wi-Fi, com os arcos sumindo um a um. Texto "Sem conexão com a internet" /
  "Verifique o Wi-Fi ou os dados móveis."
- Quando a rede volta, o app continua sozinho: o vapor redesenha o Wi-Fi e a tela sai subindo
  como o líquido do pagamento aprovado, revelando a tela que o cliente tentava abrir.
- Prioridade na 004 (FR-008): **sem internet > fora do ar** > sessão expirada > … O catálogo
  separou "aparelho sem internet" de "servidor não responde".
- Som (011): chiado de vapor que se apaga e volta junto com o líquido.
- **Obs:** alterado no ponto 27 (na volta da rede, um "plin" por arco e um "plin" maior; o
  chiado fica só na perda).

### 2026-11-27 — 24. Spec 010: tela de usuário e renumeração
- `/speckit-specify` criou a **010 — Tela de usuário (perfil)**: a foto fica no centro, dentro de
  uma caneca de café vista de cima (iniciais quando não há foto); abaixo, os dados e o
  **histórico de compras** (10 por vez, com detalhe ou acompanhamento do pedido).
  **Obs:** alterado nos pontos 38 e 39 (todo pedido do histórico abre o detalhamento da 016; o
  status "Cancelado" entrou com a 017).
- Pode editar: nome, nome de usuário, foto, endereço de entrega padrão (mapa da 008), e-mail
  (confirmação simulada) e senha (pede a senha atual). Atalhos: Favoritos, Meus cartões, Sons do
  app, tema e Sair.
- Decisão do usuário: entra como **010** porque cartões e sons dependem do perfil. Renumeração:
  ~~010 cadastro de cartões~~ → **011**; ~~011 sons~~ → **012**. As entradas 21–23 acima usam a
  numeração antiga.

### 2026-11-27 — 25. Spec 013: transições de tela (bônus)
- `/speckit-specify` criou a **013 — Animações de transição entre telas**: cada troca de tela tem
  uma animação simples (200–350 ms), com tabela por tipo (avançar/voltar, abas, popups, carrinho
  lateral, produto crescendo até os detalhes) e som curto de transição, seguindo as regras da 012.
- Marcada como **requisito opcional (bônus)**: o projeto fica completo sem ela, e as transições
  especiais da 003 (pagamento e sem internet) têm prioridade.

### 2026-11-27 — 26. Prévia visual 03
- Criada a **`/visual-nao-implementado-03`** (a 02 não foi alterada): xícara caindo no erro,
  tela de sem internet com a volta da rede, grupo "Conta" (perfil com a caneca, cadastro de
  cartão e Meus cartões), grupo "Transições" (013) e botão de sons sintetizados (012), só
  ilustrativos.

### 2026-12-02 — 27. Sons macios, por local e por tipo (clarify da 012) e prévia 04
- Máquina atual sem Python e sem Flutter no PATH; a `dev` foi atualizada até `5ce9480`.
- O usuário achou os sons da prévia 03 **secos**. Decisões:
  - Todos os sons (botões **e** telas de animação) ficam **macios**, com timbre de **café real**
    e eco curto de cafeteria (FR-013 da 012).
  - Os toques se dividem por **local** (família de timbre) **e por tipo de botão** (variação),
    com identificador `tap_<local>_<tipo>` (FR-012 da 012). Locais: `conta` madeira do balcão,
    `catalogo` porcelana, `carrinho` gota de café, `entrega` grãos no saco, `perfil` caneca de
    cerâmica fosca. Tipos: primário, secundário, ícone, adicionar, seleção, stepper +/−, aba,
    voltar, destrutivo (desativado não toca).
  - Telas abertas por mais de um caminho e as inter telas usam a família do local de origem;
    arquivo ausente cai para a família `catalogo` e, depois, para o silêncio.
  - O toque continua abaixo de 0,3 s, e a cauda de eco pode chegar a 0,5 s (SC-004).
- Criada a **`/visual-nao-implementado-04`** (a 03 não foi alterada), com a **mesa de sons**
  (locais × tipos e sons das animações) e os sons novos em todos os botões da página.
- Ajustes pedidos pelo usuário, no mesmo dia:
  - **Fora do ar**: primeiro a **xícara caindo**, depois o **letreiro dando choque** (estalos e
    zumbido elétrico na piscada da luz). Substitui "energia desligando e a caneca caindo".
  - **Sem internet**: na volta da rede, um **"plin" por arco** do Wi-Fi (três, subindo) e um
    **"plin" maior** quando a conexão volta; o chiado de vapor fica só na perda do sinal. Nota
    registrada também na clarificação da 003.
  - Corrigida a prévia 04 para seguir a 013 (US3): botão que troca de tela toca só o som de
    transição. Regra registrada nas edge cases da 012.

### 2026-12-02 — 28. Sincronia entre som e animação, com teste
- Pedido do usuário: as animações devem ser **sincronizadas** com os sons, com teste, e isso
  deve ficar na especificação.
- Diagnóstico na prévia 04: nada estava sincronizado (animações em loop de 2,8–4 s e o som
  tocando uma vez no clique; ex.: no fora do ar, a luz piscava antes de a xícara bater).
- Decisões registradas:
  - **012 FR-014**: cada animação com som tem uma **linha do tempo única** (marcos em ms), usada
    pela animação e pelo som, com tolerância de **±50 ms**. Tabela de marcos de referência para
    `server_down`, `coffee_spilled`, `payment_success`, `payment_failure`, saída do resultado,
    `no_internet` (perda e volta), `coffee_steaming`, `cup_empty` e transições (013).
  - **012 FR-015 e SC-008**: **teste automatizado** de sincronia, que lê os tempos da animação e
    do som de forma independente; ele entra na esteira (**009 FR-006**).
  - **003**: as telas de estado tocam a animação **uma vez** e param no quadro final (só o loading
    fica em loop); no fora do ar, a xícara cai e bate (1000 ms) antes do choque do letreiro.
- Prévia 04 ajustada: animações uma vez, sons presos aos marcos, botão "🔊 Ouvir o som" reinicia
  a animação junto com o som e painel **"Teste de sincronia"** na mesa de sons.
- Teste rodado no Edge headless: **35 de 35 marcos** dentro de ±50 ms. Para provar que o teste
  pega erros, uma cópia com a queda do fora do ar em 2,8 s deu **34 de 35** (❌ "xícara bate":
  2156 ms × 1000 ms).

### 2026-12-02 — 29. Animação do "tentar novamente" nas telas de erro
- Pedido do usuário: animar o "tentar novamente" em **algo deu errado**, **café indisponível** e
  **fora do ar**. No fora do ar, o **letreiro liga**, e a troca de cena usa o **café passando**.
- Esclarecimento do usuário: o café passando é a troca de cena padrão **só destas telas e da
  validação do pagamento**, não do app inteiro (as demais seguem a 013).
- Decisões aprovadas pelo usuário:
  - Recuperação "volta no tempo": a xícara volta ao letreiro e ele liga; o café derramado volta
    para a xícara e ela se levanta; o copo vazio se enche de café. Depois, o café passa.
  - Se falhar de novo, a tela não troca de cena: o letreiro tenta ligar, dá choque e apaga; a
    xícara se levanta, balança e cai de novo. Indisponível não tem falha.
- Registrado: **003** (clarificação e identificadores `*_recover`, `*_retry_fail`,
  `coffee_pass`), **004 FR-014** e ações do catálogo, **012** (marcos e sons na FR-014) e
  **013** (exceção ampliada).
- Prévia 04: botões "Tentar novamente"/"Voltar ao cardápio" animados, "✖ Tentar e falhar de novo"
  e "↺ Ver a tela de erro de novo". O líquido entra quando a recuperação termina (o fim é lido do
  CSS). Teste de sincronia: **64 de 64** marcos.
- Pedido do usuário, no mesmo dia: o café do pagamento aprovado "parece mais líquido" e deve ser
  usado nas demais cenas. O `coffee_pass` passou a ter a mesma onda balançando na frente, a borda
  de trás ondulada e as gotas pingando (antes eram bolinhas paradas). Registrado na 003; teste de
  sincronia continua 64 de 64.

### 2026-12-02 — 30. Texto do fora do ar: "não responde", nunca "desligado"
- Decisão do usuário: a mensagem do servidor fora do ar usa "Nosso servidor não responde" ou
  "Servidor indisponível" e **nunca** diz que o servidor está desligado.
- Texto vigente: "Estamos fora do ar" / "Nosso servidor não responde. Tente novamente em
  instantes." Registrado na **004** (catálogo e nova **FR-015**) e na **003** (US2 e cenário de
  aceitação). Prévia 04 corrigida (dizia "Nosso servidor desligou").

### 2026-12-02 — 31. Pedido de spec de back end cancelado
- `/speckit-specify` pedindo uma spec de back end com base no contrato mock e no front. Como o back
  end já está na **002** (servidor mock + Postgres), o usuário **cancelou** e manteve o que já
  estava definido. Nada foi criado.

### 2026-12-02 — 32. Mapa real com trajetos (008) e constitution 1.2.0
- `/speckit-specify`: usar uma **API de mapa gratuita** para trajetos, com base na Praça dos
  Girassóis. Divergia da 008 (mapa simulado, sem pacotes) e da constitution (VII e X).
- Decisões do usuário: **mudar a própria 008** (sem spec nova) e o **servidor mock** é quem consulta
  o serviço de mapa (o app só exibe o mapa).
- A 008 virou "Mapa de entrega com trajetos reais": ruas reais de Palmas, trajeto pelas ruas com
  distância e tempo, entregador andando sobre o trajeto (movimento ainda simulado), escolha de
  endereço tocando no mapa (o servidor converte o ponto em endereço, valida a área e calcula a
  taxa pela distância), trajetos guardados para poupar o serviço, atribuição visível e o **mapa
  simulado como plano B** (aviso "Mapa simplificado…", nunca a tela de fora do ar).
- **Constitution 1.2.0**: o mapa sai da lista de simulações (VII) e ganha exceção para um pacote de
  mapa gratuito no app (X). A 004 ganhou duas linhas no catálogo (ponto sem trajeto e serviço de
  mapa fora).
- Assumido, a confirmar no plano: coordenadas da loja (-10,1845, -48,3336), área de ~8 km, 5 s
  para cair no plano B, dados do OpenStreetMap como candidato. GPS do aparelho fora do escopo.
- **Obs:** alterado nos pontos 33 (área = município de Palmas) e 38 (o mapa é aberto pelo
  "Acompanhar pedido" da 016, e o entregador se posiciona pelas 5 etapas).

### 2026-12-02 — 33. Spec 014: cadastro de endereço e constitution 1.3.0
- `/speckit-specify` criou a **014 — Cadastro de endereço**: tela com CEP, rua/avenida, setor,
  quadra, lote, complemento e referência (cidade fixa "Palmas - TO"); **obrigatória no primeiro
  login** (sem pular, inclusive Google/Apple); o **carrinho exige** o endereço para finalizar; a
  edição de perfil tem o item **"Endereço"**.
- Três divergências perguntadas antes; decisões do usuário:
  - Área: **município de Palmas inteiro, Taquaralto incluso** (substitui o raio de ~8 km da 008).
  - **Formulário + pino no mapa** da 008 para confirmar o ponto; a 010 passa a usar esta tela.
  - Validação do CEP por **serviço de CEP gratuito real**, só pelo servidor, com plano B simulado
    (faixa de CEPs de Palmas) → **constitution 1.3.0** (VII e X).
- Ajustadas: 004 (seis linhas novas no catálogo), 005 (FR-016, primeiro login), 007 (FR-013,
  carrinho), 008 (área = Palmas, pino em vez de tocar no mapa, mensagens) e 010 (US2 e FR-007).
  `CLAUDE.md` com a 014 na lista.
- Numerada 014 sem renumerar; implementada por partes, junto da 005, 007, 008 e 010. Um endereço
  por cliente; GPS do aparelho fora do escopo. A feature ativa continua `specs/001-contrato-api`.

### 2026-12-02 — 34. Spec 015: tela do Pix
- `/speckit-specify` criou a **015 — Tela do Pix**: depois de "Fazer pedido" com Pix, uma tela com
  valor, **QR Code**, código **"copia e cola"** e botão **"Copiar código"** (um toque, "Código
  copiado!"), tempo restante e etiqueta "Demonstração". Quando o banco simulado confirma ou nega,
  o app vai **sozinho** para a tela de resultado da 003.
- Sem divergência (a 007 já previa o código Pix fictício); sem perguntas. Padrões assumidos, a
  confirmar no plano: prazo de **10 min**, confirmação simulada entre **5 e 15 s**, atalho "Simular
  pagamento agora", Pix expirado na tela `payment_failure` com "Gerar novo Pix", retomada ao
  voltar ao app e código de demonstração **não pagável de verdade**.
- Ajustadas: 007 (US3 aponta para a 015) e 004 (Pix expirado e falha ao copiar). `CLAUDE.md` com a
  015. Numerada 015 sem renumerar; feita junto da 007.

### 2026-12-02 — 35. Clarify da 005: boas-vindas, tela de senha e recuperação de senha
- `/speckit-clarify` na **005** (4 perguntas). Decisões do usuário:
  - Ao abrir o app com uma conta lembrada, aparece **sempre** a tela de **boas-vindas** (foto,
    nome, "Entrar", "Trocar de conta"). Sessão válida → Home com 1 toque; sessão vencida → **tela
    de senha** nova (mesma foto e nome). **Diverge do README** (Launch "vai direto para a Home"):
    o README será atualizado na entrega da 005.
  - O aparelho lembra **só a última conta**; "Sair" (no app) e "Trocar de conta" (na entrada)
    encerram a sessão e esquecem a conta → login completo.
  - Google/Apple com sessão vencida: "Entrar" repete a autorização simulada, sem senha.
  - **"Esqueci minha senha"** com o desenho de uma recuperação real (código de 6 dígitos, 15 min,
    uso único, 5 tentativas, novo pedido após 60 s, mensagem que não revela se a conta existe) e
    **envio de e-mail simulado**: o servidor põe a mensagem numa **caixa de entrada de
    demonstração**, que o app mostra como aviso ("📬 Caixa de demonstração… seu código é …") por
    uma rota só do modo de demonstração; o código também sai no terminal do servidor. Trocar pelo
    e-mail real não muda app nem contrato.
- 005: US5 e US6 novas, FR-017 a FR-023, SC-006 a SC-008, entidades e edge case de sessão
  expirada. 004: 401 leva à tela de senha; duas linhas de erro da recuperação.

### 2026-12-02 — 36. Nova máquina: repositório em `project\meu-app`
- O branch `dev` (`e00717c`) foi baixado em `C:\Users\07115605106\project\meu-app`, que já tinha
  uma instalação limpa do spec-kit (1.4.1.dev0, constitution vazia). Decisão do usuário: ficar
  com as versões do repositório (1.4.5); os 29 arquivos locais foram guardados antes num backup
  temporário.
- A pasta fica dentro de outro repositório git (`project`), que não foi alterado.

### 2026-12-02 — 37. Análise das telas que podem entrar (só sugestão)
- A pedido do usuário, sem alterar nada: as telas que nenhuma spec cobria. Alta: cancelar pedido,
  resultado da busca / "nenhum café encontrado", comprovante do pedido, "Sobre e créditos" (exigida
  pelas licenças do mapa e dos sons). Média: avaliar a entrega, notificações, a loja (horário),
  termos e privacidade. Baixa (bônus): promoções/cupom, fidelidade, personalizar a bebida.
- Destas, viraram specs: o **detalhamento do pedido** (38) e o **cancelar pedido** (39).

### 2026-12-02 — 38. Spec 016: tela de detalhamento do pedido
- `/speckit-specify` criou a **016 — Tela de detalhamento do pedido**, à parte do mapa: lista de
  produtos como nos apps de compra (foto, tamanho com ml, quantidade, preço do momento da compra)
  e resumo em R$ (pagamento com 4 últimos dígitos, endereço, número e data).
- No topo, **5 barras sequenciais**: Pedido confirmado → Preparação → Aguardando entregador →
  Saiu para entrega → Estamos na porta; atualizam sozinhas em até 10 s. Retirada: **3 barras**
  (confirmado → preparação → pronto para retirada).
- Na porta: animação **`delivery_at_door`** (o café passando com uma **motinha**) e **buzininha**,
  com "Seu café está na porta!", uma vez por pedido.
- Botão **"Acompanhar pedido"** leva ao mapa da 008 (que continua sendo tela própria); botão
  **"Chat (em breve)"** desativado (o chat e o painel dos ADMs da loja ainda em validação).
- **Confirmação dupla da entrega** (decisão do usuário): o cliente toca em "Recebi meu café" e o
  entregador confirma do lado dele (simulado no servidor nesta versão). Concluído quando os dois
  confirmam; o entregador marcando "entregue" o cliente vê (outra pessoa pode ter recebido);
  divergência → **"validação humana necessária"** (painel de ADM a definir), e o cliente não vê
  a marcação do entregador. Prazos: entregador sem resposta por 1 h depois do cliente → conclui
  só com o cliente; ninguém confirma em 1 h na porta → entregue.
- Entregador marca **cliente ausente** ou **não atendeu** → cancelado, estornado e o cliente vê o
  motivo; **recusado** na porta (só o entregador marca) → "Pedido recusado. Consulte nossas
  políticas de reembolso." Fila de análise: divergência → não recebido → aguardando confirmação.
- Assumido: só o entregador confirmou e o cliente não confirma em 1 h → concluído; prazos
  encurtáveis no modo de demonstração; ronco baixo de moto junto da buzininha.
- Ajustadas: 001 (estados e rotas), 002 (avanço pelas 5 etapas, prazos, fila), 003 ("Acompanhar
  pedido" vai à 016; `delivery_at_door`), 004 (loading e mensagens), 007 (depois do pagamento vai
  à 016), 008 (FR-017: aberto pela 016, entregador por etapa), 010 (todo pedido do histórico abre
  a 016), 012 (marcos da `delivery_at_door`) e 013 (016 ↔ mapa). `CLAUDE.md` com a 016.

### 2026-12-02 — 39. Spec 017: cancelar pedido
- `/speckit-specify` criou a **017 — Cancelar pedido**, com a 016 como prioridade nas divergências
  (a 016 deixava o cancelamento pelo cliente fora do escopo; agora é definido aqui).
- Botão **"Cancelar pedido"** no detalhamento só enquanto o pedido não está em rota: entrega em
  confirmado, preparação e aguardando entregador; retirada em confirmado e preparação. Janela de
  confirmação com os valores; animação própria **`order_cancelled`** (xícara com carinha triste
  derramando devagar, sem parecer erro) e "Pedido cancelado com sucesso."
- Reembolso **só dos produtos**, calculado pelo servidor: confirmado → 100%; depois que o preparo
  começa → **90%** (taxa de cancelamento de 10%); na entrega, a **taxa de entrega nunca volta**.
  Quando o banco simulado confirma o cancelamento, aparece "Solicitar reembolso de R$ X", pelo
  estorno da 007 (idempotente).
- Aviso antes de "Fazer pedido" (007, FR-014) e texto de **Políticas de cancelamento e
  reembolso**, aberto pelo aviso, pela confirmação e pelo "Pedido recusado" da 016.
- Ajustadas: 001, 002, 003 (`order_cancelled`), 004, 007, 010 (status "Cancelado"), 012 (marcos)
  e 016 (FR-030). `CLAUDE.md` com a 017.

### 2026-12-02 — 40. Clarify da 017: dinheiro só na retirada
- Decisão do usuário: dinheiro **só para retirada na loja**, porque cobrar na porta um pedido que
  pode ser recusado gera transtornos. Ajustadas a 017 (FR-009), a 007 (US3, FR-003 e nova seção de
  clarificações) e a 004.
- **Obs:** substituída no ponto 41.

### 2026-12-02 — 41. Pesquisa sobre pedido não retirado e dinheiro removido
- Pesquisa pedida pelo usuário (pedido preparado que o cliente não busca, pago em dinheiro). Não
  achei discussões de devs sobre esse caso exato; o mercado usa: só pagamento online (ChowNow,
  99Food, Square Online), pré-autorização no cartão (expira rápido e exige cobrar pelo sistema),
  preparar só quando o cliente está chegando, ou anular sem cobrar (prejuízo da loja).
- Decisão do usuário: **retirar o dinheiro das formas de pagamento**. Ficam **Pix, crédito e
  débito**, sempre pagos no app; todo cancelamento tem reembolso e a taxa de 10% sempre pode ser
  aplicada. Ajustadas: 007 (US3, FR-003, premissas), 017 (FR-009, US2) e 004.
- O código atual (modelo do Figma) ainda tem o texto fixo "Dinheiro/Carteira" (cena `order`,
  `MockApiClient`, um teste do core e `docs/API.md`); será trocado na implementação da 001/007.

### 2026-12-02 — 42. Specs 018 a 030 e constitution 1.4.0 → 1.7.0
- Novas specs (commit `4b8b1a3`):
  - **018** comprovante do pedido e NFC-e simulada; **019** avaliação do pedido e dos cafés;
    **020** notificações (sino na Home); **021** termos, privacidade (LGPD) e créditos;
    **022** promoções e cupons; **023** personalizar a bebida (açúcar, leite, adicionais,
    observação).
  - Painel de ADM: **024** base (acesso, início, auditoria), **025** operação (cardápio,
    promoções e cupons, taxas, revisões), **026** pessoas (usuários e avaliações), **027**
    monitoramento (status e dashboard).
  - **028** painel do entregador (só no celular, GPS real, até 3 entregas, "Cliente recebeu",
    "Cliente ausente" com nova tentativa e "Recusado"); **029** chat da entrega (abre em "Saiu
    para entrega", 250 caracteres, guardado 6 meses, ADM só lê); **030** inter telas de perfil
    em análise (café neutro com uma chave mexendo) e bloqueado (café triste atrás das grades,
    com o motivo; nota interna de 0 a 500 caracteres).
- Constitution: **1.4.0** NFC-e simulada e exceção para PDF/XML e salvar arquivos; **1.5.0**
  segurança de texto vira regra global (portão em todo plano com texto de fora); **1.6.0** papéis
  e acesso administrativo; **1.7.0** papel "entregador" e exceção para GPS e abrir o app de
  navegação.

### 2026-12-02 — 43. Ondas de implementação e skill `/ondas-specs`
- A numeração das specs passou a ser só a ordem em que foram escritas. A ordem de implementação
  mora em **`specs/ONDAS.md`**: 8 ondas (1 Base, 2 Conta, 3 Catálogo, 4 Compra, 5 Pedido e
  entrega, 6 Perfil, 7 ADM e entregador, 8 Acabamento), contrato em fatias, notas cruzadas
  implementadas na onda mais tardia das duas specs, e partes A/B/C (ex.: 014-A/B/C, 021-A/B).
- Criada a skill **`/ondas-specs`** (analisar, encaixar spec nova, `onda <N>`, `onde <NNN>`).
  Rodada na revisão: 4 achados, todos corrigidos (fluxos da onda 7 na 009, locais de som do chat
  e da 030 na 012, limite da nota interna da 030, intervalo 001–030 no `ONDAS.md`).

### 2026-12-02 — 44. Implement só com aprovação
- Pedido do usuário: a skill `/ondas-specs` (e o fluxo do spec-kit) **para antes do
  `/speckit-implement`** e pede aprovação, mostrando o que será instalado e rodado. Motivo: a
  máquina não tem administrador, e uma implementação poderia gastar tokens só contornando
  bloqueios. Se algo for bloqueado por permissão, parar e avisar, sem contornar.
- Registrado na skill (seção "Parar antes do implement") e na memória do Claude.

### 2026-12-02 — 45. Revisão do back end atual
- O "servidor" atual é o simulador em memória do `packages/core` (Dart). Bugs achados:
  `GET /orders/{id}` avança o pedido antes de conferir o dono; corpo com tipo errado gera exceção
  mascarada como `network_error`; produto indisponível pode ser pedido.
- Decisão do usuário: adequar o back end às specs com o **servidor separado do app**, para
  simular de verdade o MVVM. Planejar pelo spec-kit; **Docker só como sugestão**; ferramentas
  portáteis na pasta do usuário são permitidas.
- **Constitution 1.7.1**: Postgres local (instalado ou portátil, sem administrador), Docker
  Compose opcional; exceção ao princípio X para o pacote oficial `http` no app.

### 2026-12-02 — 46. Planos e tarefas da onda 1
- `/speckit-plan` e `/speckit-tasks` para a onda 1, com as decisões do usuário:
  - **001 base** (33 tarefas): contrato **1.0.0** em OpenAPI 3.0.3 no pacote novo
    `packages/api_contract`, prefixo `/v1`, dinheiro como número em reais com 2 casas, datas em
    UTC, envelope de erro com `details`, cabeçalho `X-Contract-Version`, 13 rotas, token aleatório
    guardado como SHA-256 e válido por 24 h, corpo até 64 KB; a mesma bateria de testes roda
    contra o simulador e contra o servidor real.
  - **002 base** (42 tarefas): servidor em `server/` (Dart + shelf + Postgres 3 + bcrypt +
    crypto), migrações SQL, `bin/server|migrate|reset`, `tool/pg_local.ps1`/`.sh` para o
    Postgres portátil, `.env.example`; no app, `HttpApiClient` com `API_BASE_URL`/`USE_MOCK_API`.
  - **003** (28 tarefas): as 14 animações em Flutter puro (CustomPainter), seguindo o que foi
    feito na prévia 04, com linhas do tempo da 012 FR-014 e quadro estático quando o aparelho
    pede menos movimento.
  - **004** (22 tarefas): inter telas em `lib/app/inter_screens/`; sem internet × fora do ar
    separados pelo tipo de falha, sem pacote, e volta da rede por `GET /health` a cada 3 s.
  - Preços de demonstração aceitos (ex.: Caffe Mocha R$ 12,90/14,90/17,90); taxa de entrega
    R$ 7,00 cobrada como R$ 5,00; entregador Carlos Lima.

### 2026-12-02 — 47. Análise da onda 1 e correções
- `/speckit-analyze` na onda inteira: 12 achados, todos corrigidos. Decisões do usuário:
  - **D1**: o limite de tentativas de login entra **já na base** (5 senhas erradas → 15 min,
    `429 account_locked` com o tempo restante; e-mail inexistente nunca bloqueia).
  - **F1**: tempo limite das requisições de ~~15 s~~ → **10 s** em todos os documentos.
  - Demais: campos com limite citados nas tarefas, café passando na base da 003, ordem antiga da
    001 riscada, avaliações do seed adiadas às ondas 3 e 5, nome `no_internet_return`,
    `SERVER_DEBUG_DELAY_MS` na 002, justificativa do `crypto`, checagem de desempenho na 003.
- Implement da onda 1 **aguardando aprovação** do usuário.
- Commit `fa87add` na `dev` com os planos da onda 1, a constitution 1.7.1 e os pontos 42 a 47.

### 2026-12-02 — 48. Lições de sistemas semelhantes aplicadas à onda 1
- Pergunta do usuário: o plano considerou debates e artigos sobre falhas de sistemas parecidos?
  Não tinha considerado. Pesquisa feita (OWASP, AWS, guias de idempotência, Postgres portátil no
  Windows, Flutter web) e registrada com fontes em **001 research R11** (L1–L7), **002 research
  S11** e **004 research B8**.
- Decisões do usuário:
  - **Pedido idempotente**: `Idempotency-Key` obrigatório no `POST /orders`; repetir com a mesma
    chave devolve o mesmo pedido (`Idempotent-Replayed: true`); a mesma chave com outro conteúdo →
    `422 idempotency_key_reused` (20º código do servidor). Tabela `idempotency_keys`, gravada na
    mesma transação do pedido, válida por 24 h. Nova **001 FR-016**.
  - **Bloqueio sem revelar contas**: falhas contadas pelo e-mail digitado, exista a conta ou não
    (tabela `login_attempts`, substitui ~~`users.failed_attempts`/`locked_until`~~), com bcrypt
    falso para o tempo ser igual.
  - **Volta da rede**: ~~`GET /health` a cada 3 s~~ → 3 s, 6 s, 12 s e depois 15 s, com ±20 % de
    variação; na web, na hora pelo evento `online`; "Tentar novamente" confere na hora.
- Aplicado sem nova decisão (robustez, dentro das specs): `SELECT … FOR UPDATE` no avanço do
  pedido, `statement_timeout` de 5 s, banco caindo → `503`, `initdb` com UTF-8 e log visível,
  respostas tardias descartadas, toque duplo bloqueado, repetição automática só de leituras, token
  só em memória na onda 1.
- Corrigido de passagem: `$ref` perdido na resposta `429` do `openapi.yaml` e uma linha quebrada
  da tabela de erro no data-model da 001.
- **Para a 005 decidir com o dono**: onde guardar a sessão da "conta lembrada" (no web,
  `localStorage` é legível por script) e se entra limite por IP.
- As tarefas não mudaram de número (só foram detalhadas): onda 1 com **125 tarefas** — 001: 33,
  002: 42, 003: 28, 004: 22. Enviado à `dev` com este registro.

### 2026-12-02 — 49. Máquina `Downloads\projecto` e skill `/ambiente-dev`
- A `dev` desta máquina (`C:\Users\joaov\Downloads\projecto`) foi atualizada até `989c835`
  (commit da skill **`/ambiente-dev`**: listar, verificar, instalar e remover o ambiente).
- Pela `/ambiente-dev`, com confirmação item por item, instalados de forma portátil, sem
  administrador: **Flutter 3.50.1 / Dart 3.14.0** em `%USERPROFILE%\tools\flutter` e
  **PostgreSQL 18.7** em `%USERPROFILE%\tools\pgsql` (dados em `tools\pgdata`), registrados no
  manifesto `tools\coffee-shop-ambiente.json`. Opcionais: nenhum (só web).
- O usuário vai testar pelo **Chrome** e também pelo **celular, via web, pelo link**.
- Pedidos de `/speckit-plan` da onda 2 foram cancelados; o usuário pediu primeiro o implement da
  onda 1. A mudança da regra 1 do `ONDAS.md` ("última forma", planejar à frente) **não** foi
  aplicada.

### 2026-12-02 — 50. Implement da onda 1 (001 base → 002 base → 003 → 004)
- **001 base**: contrato 1.0.0 em `packages/api_contract`; a bateria única de testes passou a
  morar lá (`contract_suite.dart`) e roda contra o simulador, contra o handler do servidor e, por
  HTTP, contra o servidor de pé.
- **002 base**: servidor em `server/` (shelf + Postgres + bcrypt), migrações, seed, reset,
  `tool/pg_local.ps1`; no app, `HttpApiClient`, `ApiConfig` (`API_BASE_URL`/`USE_MOCK_API`; na
  web usa o host da página na porta 8080) e o estado de fora do ar. Quickstart: cenários 1, 3, 4,
  6, 7 e 8 conferidos (pedido `ord_1004` sobreviveu ao reinício; reset em 0,24 s).
- **003**: 14 animações em Flutter puro (`CustomPainter`) com linha do tempo por id e registro
  para trocar o desenho; `StateView` com recuperação animada e volta da rede; componentes novos
  `PaymentResult` (tela inteira, não avança sozinho, saída contínua) e `CoffeePass`; 13 cores
  novas nos tokens; página "Telas de estado" no Sample App; `docs/ASSETS.md`.
- **004**: `lib/app/inter_screens/` (textos num só lugar, catálogo com todos os códigos do
  contrato, loading 300/600 ms, prioridade, uma tela por vez, `InterScreenHost`); sem internet ×
  fora do ar pelo tipo de falha e, na web, por `navigator.onLine` e o evento `online`
  (`dart:js_interop`, sem pacote); consultas ao `GET /health` em 3/6/12/15 s ±20 %; só leituras
  repetem sozinhas; sessão expirada apaga só a sessão (o carrinho fica) e vai ao login; o mixin
  `ServerDownAware` da 002 foi substituído. `docs/INTER_TELAS.md` e coluna "inter tela" no
  `docs/API.md`.
- Decisão do usuário: **silenciar o aviso `deprecated_member_use`** no `analysis_options.yaml`.
- Testes: app 60, `core` 99, `design_system` 34, `api_contract` 17, `server` 115 (com
  Postgres), bateria por HTTP 73 (+4 puladas); `flutter analyze` sem avisos; `flutter build web` ok.
- De passagem: um `flutter create` rodou por engano dentro de `server/` e foi desfeito; o
  `flutter create --platforms=web .` na raiz criou `web/`, `.metadata` e `coffee_shop.iml` (fora
  do git, como no ponto 19). O `dart format` (80 colunas, o projeto não define largura) quebrou
  linhas de algumas telas mexidas.
- Fica para o dono conferir na tela: 002 T042 (cenários 2 e 5), 003 cenários visuais 1–7 e 11,
  004 T022 (cenários 1–7). Nada foi commitado ainda.
- **Perguntas em aberto**: (1) liberar no CORS do servidor os endereços da rede local para o
  acesso pelo celular via link (hoje só `localhost`/`127.0.0.1`, T010 da 002); (2) texto da
  senha errada: "Usuário ou senha incorretos." (FR-005) com o login ainda só por e-mail na
  onda 1; (3) pôr `web/`, `.metadata` e `coffee_shop.iml` no `.gitignore`.

### 2026-12-02 — 51. Prévia 04 vira o padrão visual do projeto
- Respostas às perguntas do ponto 50: o CORS do servidor passou a aceitar os endereços da **rede
  local** (10.x, 172.16–31.x, 192.168.x), para abrir o app pelo celular via link
  (`flutter run -d web-server --web-hostname 0.0.0.0 --web-port 5000`); o dono abriu o app no
  celular. As outras duas perguntas (texto da senha errada e `.gitignore`) seguem em aberto.
- Decisão do dono: o **design, as animações e os sons da prévia 04** são o padrão do projeto, no
  implement atual e em todas as specs e ondas ("está melhor que a usada no implement"). A prévia 04
  vale acima do Figma, e o repositório deve dizer que o **Design System fica no git**. Sons:
  registrados como padrão agora, implementados na onda 8 (012), sem pacote novo por enquanto.
- Feito na onda 1 (comparado com a prévia por imagens geradas nos testes):
  - Tokens: success ~~`#3E9B5B`~~ → `#2E9E6A`, danger ~~`#ED5151`~~ → `#D6453D` (o selo "Promo"
    segue `#ED5151`); `AppSceneColors` (`context.sceneColors`) com as cores fixas das cenas.
  - As **14 animações redesenhadas** a partir do SVG/CSS da prévia (`StateDrawing.viewBox` e
    `keyframes`), com as mesmas linhas do tempo da 012 FR-014 (a sincronia com o som continua).
  - Palco escuro no loading em tela inteira, no fora do ar e no sem internet; botão de contorno
    claro no sem internet; títulos maiores; animação de 220.
  - Resultado do pagamento: café com onda subindo sobre o fundo creme, "certo" de leite sobre a
    crema, fumaça em nuvens com o X, botões **leite** e **vidro** (`ActionButtonFactory.milk` e
    `glass`).
  - `CoffeeArt` (café visto de cima, 4 variantes) no lugar das fotos; banner com o gradiente e a
    xícara da prévia (sem as faixas escuras do Figma); selo da nota à esquerda com vírgula ("4,8");
    Launch com o café fumegante no palco escuro; Login sem o ícone e com a conta de demonstração
    num cartão.
  - Regra 8 no `specs/ONDAS.md`: a prévia decide **como fica**, as specs decidem **o que
    acontece**; onde a prévia está desatualizada (ex.: "Dinheiro"), vale a spec.
- Ficam para as ondas delas (registrado na regra 8): endereço em Palmas na Home, P/M/G com ml,
  saco de grão, carrinho lateral, Google/Apple, mapa, perfil e cartões.
- **Demanda nova (para depois):** levar o design da prévia 04 para o repositório do Design
  System (`Designer-Systen-model-viwer-Aulas-Mobile-2`), que passa a ser o novo Design System.

### 2026-12-02 — 52. Teste de fluxo do login ao pedido e café fumegante no envio
- Pedido do dono: testar o fluxo do login até o pedido e conferir as inter telas, porque "não
  tocou a animação de processando pedido".
- Medido no servidor de demonstração: login 91 ms, cardápio 8 ms, cotação 8 ms, pedido ~17 ms,
  acompanhamento 9 ms (criou 3 pedidos de demonstração da ana@coffee.dev). Por isso o loading não
  aparecia: a 004 (FR-003) só o mostra depois de 300 ms. O "Processando pagamento…" e o resultado
  do pagamento são da 007 (onda 4) e ainda não estão no fluxo.
- Decisão do dono: no **envio do pedido** ("Enviando seu pedido…"), o café fumegante aparece **na
  hora** e fica no mínimo **1,2 s**, mesmo com o servidor rápido (`LoadingGate.placeOrder`). Os
  outros loadings seguem 300/600 ms. Registrado na **004 FR-003** e no `docs/INTER_TELAS.md`.
- Novo `test/flows/login_ate_pedido_test.dart`, com os servidores e repositórios reais e o
  simulador em memória (4 cenários): fluxo feliz com os quatro loadings; servidor rápido (só o
  pedido mostra o café, por 1,2 s); sem internet no cardápio com a volta da rede e fora do ar no
  pedido com "Tentar novamente" (o carrinho fica e o acompanhamento só abre depois do café cobrir);
  sessão expirada no pedido vai ao login sem perder o carrinho.
- Testes: app **64**, `design_system` **43**; `flutter analyze` sem avisos.
- Commit `8b543fd` na `dev` com a onda 1 e os pontos 49 a 52, enviado ao GitHub (só a `dev`).

### 2026-12-02 — 53. Prévia 04 registrada como padrão e preparo da onda 2
- Pergunta do dono: "estamos prontos para rodar a segunda onda?". Faltava fechar o registro da
  prévia 04, porque todo plano é checado contra a constitution, que ainda dizia "Fiel ao Figma".
  Decisão do dono: fechar isso antes da onda 2.
- **Constitution 2.0.0** (MAJOR): princípio III ~~Fiel ao Figma~~ → **Fiel à Prévia 04**. A prévia
  é o padrão do visual, das animações e dos sons; o DS do git é a fonte da verdade do código; a
  prévia decide como fica e as specs o que acontece; `context.sceneColors` ao lado de
  `context.colors`; nova mudança visual = nova prévia `-05`; o Figma fica como referência
  histórica.
- Atualizados: README (abertura, protótipo, tema, componentes, imagens, histórico, créditos),
  `docs/DESIGN_SYSTEM.md` (fonte, danger/success, nova tabela `sceneColors`, `milk`/`glass`,
  `CoffeeArt`), `docs/ASSETS.md`, `CLAUDE.md` (a prévia 04 no lugar da 01) e a linha **"Padrão
  visual"** nas specs 003–030 (grupo da prévia de cada uma, ou "usar os tokens do DS").

### 2026-12-02 — 54. Spec 031: busca de produtos e catálogo por categoria
- `/speckit-specify` criou a **031 — Busca de produtos e catálogo filtrado por tipo**: tocar na
  barra de pesquisa da Home faz a **barra subir até o topo** (300–450 ms, ao contrário na volta,
  com marcos para o som da 012 e "reduzir movimento") e abre a tela de busca; a **listagem de
  produtos** mostra o resultado (nome, descrição e grão, sem acento, 20 por página, "Nenhum café
  encontrado" com "Ver catálogo", últimas 5 buscas no aparelho); a **tela de catálogo** filtra por
  tipo.
- Decisões do dono: o tipo é a **categoria do café**; o catálogo abre pelo botão de filtro da
  Home, pelo "Ver todos" das categorias, pelo "Ver catálogo" da busca e por uma **aba nova
  "Catálogo"** na barra inferior; entra na **onda 3**, depois da 006.
- Ajustadas: 006 (FR-001: a busca abre a 031 e a grade deixa de filtrar pelo texto), 013 (a barra
  subindo é exceção, como as da 003), `specs/ONDAS.md` (onda 3 = 006, 031) e `CLAUDE.md`.

### 2026-12-02 — 55. Onda 2: plano da 005 (autenticação e contas)
- `/speckit-plan` da **005**, primeira da onda 2 (005 → 021-A → 014-A). Decisões do dono:
  - **Conta lembrada**: token de acesso só em memória; **lembrete do aparelho** (30 dias, girado a
    cada uso, reuso detectado) num **cookie `HttpOnly; SameSite=Strict`** na web e no **cofre do
    sistema** no celular (`flutter_secure_storage`). Rotas `/auth/remembered` e `/auth/resume`;
    "Sair" e "Trocar de conta" esquecem o aparelho.
  - **Limite por IP**: 20 falhas de login em 15 min → `429 too_many_attempts` por 15 min (também
    para recuperação e cadastro).
- **Constitution 2.1.0**: exceções no princípio X para `image_picker` (foto, decisão de
  2026-11-27) e `flutter_secure_storage`.
- Plano: contrato **1.1.0** (login por e-mail ou usuário, cadastro com confirmação simulada,
  Google/Apple simulados, recuperação com caixa de demonstração, foto até 5 MB conferida pelos
  bytes), migração `002_auth.sql`, contas novas Bia Google e Caio Apple, 4 cenas novas
  (boas-vindas, senha, criar conta, recuperar senha), `PostLoginRouter` para a 021-A e a 014-A
  encaixarem o aceite e o endereço. A mensagem de senha errada passa a "Usuário ou senha
  incorretos." (fecha a pergunta do ponto 50).
- Corrigido na spec: a premissa "Recuperação de senha está fora do escopo" (já substituída pela
  US6).

### 2026-12-02 — 56. `/ondas-specs analisar` depois da 031 e do plano da 005
- As 31 specs estão coerentes com o `ONDAS.md`: todas têm a linha "Onda", sem ciclo, sem
  dependência para frente; a constitution 2.1.0 cobre os pacotes da 005. Nenhuma onda mudou.
- 8 tabelas atualizadas (aprovado pelo dono): 004 FR-002 (loadings da busca, do catálogo, da
  boas-vindas e da recuperação) e FR-005 (busca vazia, categoria vazia, limite por IP, foto
  recusada); 012 FR-012 (locais `conta` e `catalogo`) e FR-014 (marcos da `search_bar_rise`, id
  registrado na 031); 009 FR-001 e FR-007; 001 FR-005; 002 FR-003 (Bia Google e Caio Apple no
  seed); 021 FR-005 (o que fica no aparelho: lembrete e últimas buscas).

### 2026-12-02 — 57. Implement da onda 2 (005 → 021-A → 014-A), em andamento, sem commit
- Antes, planos e tarefas das três (005: 74, 021-A: 32, 014-A: 21 tarefas) e `/speckit-analyze`
  da onda. As correções F1, F2, U1, E1–E5, U2, I1 e I2 foram aplicadas nos artefatos. CEP:
  **ViaCEP** (decisão do dono), com plano B pela faixa de Palmas.
- **Feito:**
  - **Servidor** (`server/`):
    - Migrações `002_auth`, `003_legal` e `004_address`.
    - Validação nova (login por e-mail ou usuário, senha 8–72 com letra e número, endereço).
    - Limite por conta (5 → 15 min) e por IP: login 20/15 min, recuperação 10/15 min, cadastro
      10/h, CEP 30/min.
    - Sessões e lembrete do aparelho: cookie `cs_remember` na web, corpo no celular. O token gira
      a cada uso e o reuso detectado esquece o aparelho.
    - Google/Apple simulados (Bia e Caio).
    - Recuperação com código de 6 dígitos e caixa de demonstração.
    - Foto até 5 MB, conferida pelos bytes.
    - Termos, Privacidade e Créditos 1.0, aceite e o portão `403 terms_acceptance_required`.
    - CEP com cache.
    - Seed com Ana, Bia, Caio e Davi (sem endereço).
    - Contrato e servidor na versão **1.1.0**.
  - **Correção de upgrade**: base criada na onda 1 → o servidor a restaura ao seed atual uma vez
    (`SeedBase.upgradeIfOutdated`). Sem isso, todos ficavam barrados no 403 dos termos.
  - **api_contract**: grupos contas, termos e endereço na bateria (97 testes no simulador e no
    servidor).
  - **core**:
    - Modelos novos (`AuthResult`, `RememberedAccount`, `LegalVersions`, `DeliveryAddress`,
      `CepResult`…).
    - `RememberVault` e `AuthRepository` com login, cadastro, external, remembered, resume,
      recuperação e foto.
    - `LegalRepository` e `AddressRepository`.
    - Simulador espelhando o servidor.
    - Validadores `identifier`, `username`, `name` e `newPassword`.
  - **Design System**: componentes `Avatar`, `PasswordRules`, `ProviderButton` (Google/Apple),
    `CodeInput` e `StudyFooter`; campos `identifier` e `number`; página "Conta" no Sample App.
  - **App**:
    - `PostLoginRouter` (termos → endereço → Home).
    - Cenas novas: `legal_document`, `terms_acceptance`, `address_form`, `register`,
      `password_recovery`, `password`, `welcome`.
    - Login reescrito: e-mail ou usuário, Google/Apple com folha simulada, "Esqueci minha senha",
      "Criar conta" e rodapé com Termos, Privacidade e Créditos.
    - Launch com conta lembrada → boas-vindas.
    - Ganchos `installSessionHooks`: 401 com conta lembrada → senha por cima; 403 de termos →
      aceite por cima.
    - `SecureStorageVault` no celular.
- **Testes (todos passando):** app **87** (novo `test/scenes/onda2_scenes_test.dart`), `core`
  **119**, `design_system` **43**, `api_contract` **17**, `server` **162**; `flutter analyze` sem
  avisos.
- Bateria por HTTP contra o servidor de pé: **passou inteira na 1ª rodada**. As rodadas seguintes
  dão `429 too_many_attempts`, porque o limite por IP funciona e cada rodada faz dezenas de
  logins. Para repetir: esperar 15 min ou rodar com `CONTRACT_DEMO_KEY`, e o reset limpa
  `ip_attempts`. O dono recusou ler a chave do `server/.env` por comando; falta decidir como
  passá-la.
- **Falta:**
  1. Decidir com o dono como rodar a bateria HTTP repetida (chave do reset ou esperar).
  2. Teste no navegador e no celular: login por usuário, cadastro com foto, Google/Apple,
     recuperação pela caixa, boas-vindas, aceite e endereço com o ViaCEP.
  3. Docs: `docs/API.md` (rotas 1.1.0), `docs/SIMULACOES.md` (Google/Apple, e-mail, caixa,
     plano B do CEP), `docs/INTER_TELAS.md`, `docs/ARQUITETURA.md`, `docs/DESIGN_SYSTEM.md`
     (5 componentes novos).
  4. README: contas Ana/Bia/Caio/Davi, variáveis novas do `.env`, ViaCEP, conta lembrada,
     upgrade da base e a abertura (boas-vindas no lugar do "vai direto para a Home", ponto 35).
  5. Marcar `[X]` nos três `tasks.md` (005, 021-A, 014-A) e conferir as tarefas que faltarem.
  6. Commit na `dev` só quando o dono pedir.
- Servidor de demonstração (:8080) e app web (:5000) ficaram rodando nesta sessão.

### 2026-12-03 — 58. Fim do implement da onda 2 (005, 021-A, 014-A), sem commit
- Máquina de volta a `C:\Users\07115605106\project\meu-app`; `dev` atualizada até `3d67cad`.
  `/ambiente-dev` instalou, com a aprovação do dono: Flutter 3.50.1 / Dart 3.14.0 e PostgreSQL
  18.7 portáteis, e o specify-cli 1.4.5.
- **Correção da onda 1:** o teste de avanço concorrente do pedido falhava às vezes, porque a
  resposta era lida depois do commit. Agora o `advance` monta a resposta dentro da transação.
- **Divergências entre código e specs, corrigidas no código:**
  - 005 FR-023: o aviso "Caixa de demonstração" só aparece com a rota ligada.
  - 005 FR-021: "Pedir outro código" só depois de 60 s, com contagem.
  - 014 US1: "Sair da conta" no endereço do primeiro acesso.
  - 021-A US3: "Agora não" no aceite de versão nova ("Sair" no primeiro acesso).
  - 005 FR-017: sessão vencida de conta Google/Apple repete a folha do provedor, sem tela de senha
    (na boas-vindas e no 401 no meio do uso).
  - 021-A T012: o documento legal mostra subtítulos e itens (texto puro, nunca HTML) e a data de
    vigência em UTC (antes saía um dia antes).
  - 021-A US1: `409 terms_outdated` no cadastro desmarca o aceite e mostra a mensagem.
  - 021-A T013: o rodapé "Projeto de estudo" faltava na boas-vindas.
- **Testes novos:**
  - App: ViewModels de recuperação, endereço, aceite, boas-vindas, senha, documento legal e
    cadastro; fluxos `conta_test`, `sessao_expirada_test`, `termos_versao_nova_test` e
    `primeiro_login_endereco_test`.
  - Core: modelos da onda 2 (leitura tolerante) e corpo binário; `withCredentials` da web num
    teste que só roda no navegador.
  - Servidor: CEP (`cep_provider_test`), CORS com credenciais e log sem segredos, recuperação de
    senha (60 s, 5 tentativas, `MAILER=smtp`), barreira dos termos, endereço, tempo igual para
    conta existente e inexistente (±100 ms), textos maliciosos em todos os campos da 005 e a foto
    fora do limite global de 64 KB.
- **Docs** (sem emojis, pedido do dono): `API.md` reescrito para a 1.1.0 (com as rotas
  `/demo/inbox` e `/demo/legal/{type}/publish`), `SIMULACOES.md`, `INTER_TELAS.md`,
  `ARQUITETURA.md`, `DESIGN_SYSTEM.md` e o README (telas novas, contas Ana/Bia/Caio/Davi,
  variáveis novas do `.env`, ViaCEP e plano B, tabela do contrato 1.1.0, seção de termos).
- **Testes (todos passando):** app **150**, `core` **129**, `design_system` **43**,
  `api_contract` **17**, `server` **200**; `flutter analyze` e `dart analyze` sem avisos.
- **Tarefas:** 005 73/74, 021-A 31/32, 014-A 20/21. Ficam abertas só as de conferir o
  quickstart na tela com o dono (005 T073, 021-A T031, 014-A T020). Os testes do
  `PostLoginRouter` ficaram em `onda2_scenes_test.dart`, e o T029 da 005 em `wave2_test.dart`.
- **Falta:** a bateria por HTTP repetida (a chave `DEMO_RESET_KEY` está vazia nesta máquina), a
  conferência na tela e o commit, quando o dono pedir.

### 2026-12-03 — 59. GIFs das animações no README (para o fim do projeto)
- Pergunta do dono: dá para a animação rodar no README do GitHub? O GitHub não roda Flutter nem
  JavaScript no README; a animação precisa virar imagem ou vídeo. Opções vistas: GIF, SVG
  animado, vídeo MP4 (com som, mas sem tocar sozinho) e link para uma página no GitHub Pages.
- **Decisão do dono:** **GIF**, feito **no final do projeto** (depois da onda 8).
- Sugestão registrada, a combinar na hora: GIFs curtos, um por animação ou uma grade, gravados
  do Sample App (página "Telas de estado") ou gerados por um script que salva os quadros, para
  refazer quando um desenho mudar. Sem som (GIF não tem). Onde e como entram no README será
  combinado com o dono antes (o README é a fonte de verdade).

### 2026-12-03 — 60. Onda 3 implementada (006 e 031), sem commit
- Ciclo completo com aprovação do dono ("pode iniciar a onda 3 inteira"): plano da 031, tarefas
  da 006 e da 031, /speckit-analyze sem nada crítico e o implement.
- Decisão D-A do dono: histórico de buscas no `flutter_secure_storage` (o mesmo da conta
  lembrada), chave `coffee.search_history`; na web e com o simulador, em memória.
- **Pedido do dono sobre testes:** durante as ondas, nada de testes de ponta a ponta; ficam só os
  que mostram que o app não quebrou. Os robustos vão para a **onda 7** (constitution PATCH
  **2.1.1**; tarefas de teste robusto marcadas como adiadas). Obs.: ONDAS.md e a constitution
  ainda põem a esteira (009) na onda 8; a confirmar com o dono se a 009 muda de onda.
- Contrato **1.2.0**: grão e perfil no produto, ml nos tamanhos, notas calculadas das avaliações,
  `GET /products/{id}/reviews`, favoritos na conta (`/me/favorites`), `GET /me/recommendation`
  (`RECOMMENDATION_CHANCE`, padrão 0,25), `GET /catalog/products` e `GET /catalog/popular`.
  Migrações `005_catalog` e `006_search`; seed com 5 grãos, 5 clientes de demonstração que não
  entram e 19 avaliações.
- Design System: ilustrações `BeanGlyph` e `BeanBagArt` (com registro), componentes `BeanScale`,
  `BeanCard`, `RatingSummary`, `ReviewTile`, `RecommendationDialog`, `ProductListTile`,
  `SearchBar` e `SearchHistoryList`; chip de tamanho com ml; barra inferior com 5 abas; linha do
  tempo `search_bar_rise` (380 ms).
- App: detalhes com grão, índices e avaliações; cenas novas `favorites`, `search` e `catalog`;
  Home com a barra que abre a busca, "Ver todos", filtro e aba levando ao catálogo e o popup da
  indicação do dia.
- Testes: app 162, core 168, design_system 48, api_contract 21, servidor 232 (com Postgres),
  analisadores limpos. Docs (`API.md`, `API_CHANGELOG.md`, `SIMULACOES.md`, `ASSETS.md`,
  `DESIGN_SYSTEM.md`, `ARQUITETURA.md`, `INTER_TELAS.md`) e README atualizados.
- Falta: o dono conferir na tela (quickstart da 006 e da 031) e pedir o commit.
- Commit `109bff8` na `dev`. O PR `dev` → `main` não foi aberto: a máquina não tem login do
  GitHub nem o `gh` (o push também falhou).

### 2026-12-03 — 61. Barra inferior fixa e esmaecer entre as abas
- Ponto levantado pelo dono ao testar: a barra de navegação ficava ancorada só na Home (Catálogo
  e Favoritos abriam por cima, sem a barra, deslizando). Como ela serve para navegar, deve ficar
  fixa e a troca de aba deve ter a transição.
- **Decisão do dono:** corrigir já na onda 3. Início, Catálogo e Favoritos viraram abas da mesma
  tela; a barra fica parada e só o conteúdo esmaece (220 ms; direto com "reduzir movimento").
  Sacola e Notificações seguem como antes. "Ver catálogo" da busca volta e abre a aba.
- Registrado na 013 (FR-002, "Trocar de aba": esmaecer só do conteúdo, barra fixa), em
  `docs/ARQUITETURA.md` e no README. Testes do app: 163.
- Commit `33530ff` na `dev`, enviado ao GitHub com o login pelo navegador (Git Credential
  Manager). O PR `dev` → `main` fica para o dono abrir pelo link de comparação.

### 2026-12-03 — 62. Onda 4 planejada (007, 015, 023, 011-A, 022-A), sem implement
- Pedido do dono: seguir o `specs/ONDAS.md` na onda 4 e **parar antes de implementar**.
- `plan.md`, `research.md`, `data-model.md`, `contracts/`, `quickstart.md` e `tasks.md` das cinco
  specs; as partes B (011-B e 022-B) ficam para a onda 6 e vão estender estes planos.
- **Decisões do dono:**
  - **Carrinho no servidor**, por conta (007 FR-002): rotas `/me/cart`; o `CartStore` vira espelho.
  - **QR do Pix pelo pacote `qr` só no servidor**: o app desenha a matriz. Constitution **MINOR
    2.2.0** (princípio X).
- Contrato **1.3.0** (MINOR) em cinco fatias: carrinho, pagamento com cartão salvo + CVV,
  `expectedTotal`/`409 total_changed`, Pix (`/orders/{id}/pix`, código impagável com chave
  `pix@coffeeshop.invalid`, `PixSettler` de 1 s), personalização (`PUT /me/cart/items/{lineId}`),
  cadastro de cartão (`POST /me/cards`), promoções e cupons (`/me/coupons`, `/me/cart/coupon`,
  reserva do cupom na criação do pedido, `BEMVINDO10`). Migrações `007` a `010`.
- Cenários de pagamento no seed: Caffe Mocha e Americano sempre aprovam, Mocha Fusi sempre
  recusa, Caffe Panna sempre estorna; demais com 80%.
- Notas cruzadas para a onda 5: aviso de cancelamento (017), "Acompanhar pedido" → detalhamento
  (016), resumo da personalização e código do cupom no detalhamento e nos documentos (016, 018),
  notificação do Pix (020). Sons: onda 8.
- **A confirmar com o dono:** cartão só por cartão salvo (D-B da 007); lista "Seus cupons" na
  folha de cupom antes do "Meus cupons" (R2 da 022-A); `LEVE2` como 50% nos cafés da promoção;
  aba Sacola abre o painel lateral (prévia 04; muda o diagrama do README "Home → sacola →
  Pedido"); tempo limite de 20 s só no envio do pedido com cartão (R12 da 007; o banco tem até
  15 s e o app vira "fora do ar" em 10 s); a esteira (009) ir para a onda 7.
- Achado de manutenção: o ponto 60 desta linha do tempo tinha perdido os acentos graves e três
  palavras (escape de crase do PowerShell); reescrito.

### 2026-12-03 — 63. Planos da onda 4 commitados
- A pedido do dono, os artefatos da onda 4 (planos, pesquisas, modelos, contratos, quickstarts e
  tarefas das cinco specs), a constitution 2.2.0 e os pontos 62 e 63 foram commitados na `dev`,
  sem push. Nada foi implementado.
- Os itens "a confirmar" do ponto 62 continuam aguardando o dono, antes do implement.

### 2026-12-03 — 64. Volta a esta máquina e respostas do dono para a onda 4
- Máquina: `C:\Users\joaov\Downloads\projecto` (Postgres portátil por `server/tool/pg_local.ps1`).
  A `dev` foi atualizada até `5404ee2` (planos da onda 4).
- **Respostas do dono aos itens "a confirmar" do ponto 62:**
  - Cartão **só pelo cartão salvo** + código de segurança (D-B da 007).
  - Tempo limite de **20 s só no envio do pedido com cartão** (R12 da 007).
  - **Aba Sacola abre o pedido completo**; o painel lateral abre pelo **ícone da sacola no topo**
    (inclusive na Home) (D-C da 007).
  - Folha de cupom com o **campo + "Seus cupons"** (R2 da 022-A).
  - `LEVE2` = **50% nos cafés da promoção** (Caffe Mocha e Flat White), também com 1 unidade.
  - A esteira (009) vai para o **fim da onda 7**.
- O dono aprovou o implement da onda inteira (007 → 015 → 023 → 011-A → 022-A), parando no fim
  para conferir, sem commit.

### 2026-12-03 — 65. Onda 4 implementada (007, 015, 023, 011-A, 022-A), sem commit
- Contrato **1.3.0** completo nas cinco fatias (52 operações no `openapi.yaml`); servidor e
  simulador passam na mesma bateria (175 casos cada).
- Migrações `007` a `010`; o pacote `qr` só no servidor.
- 007: carrinho na conta, painel lateral, pagamento no banco simulado com cartão salvo + CVV,
  `expectedTotal`/`409 total_changed`. 015: tela do Pix com QR, copia e cola, prazo e
  `PixSettler`. 023: personalização (açúcar, leite, adicionais, observação), "Editar" no carrinho.
  011-A: "Adicionar cartão" com a imagem do cartão tomando forma (Luhn, bandeira, validade; só o
  mascarado é gravado; repetido conferido com a conta travada, sem índice único novo). 022-A:
  banner → Promoções (salvar cupom, ver cafés), "Adicionar cupom" no pedido (um por pedido,
  revalidado em toda resposta, reservado no pedido e consumido só na aprovação), `BEMVINDO10` na
  conta nova, bloqueio de 15 min após 10 códigos inválidos.
- Design System: `ExtraStepperRow`, `CardPreview`, `PromotionCard`, `CouponSheet`; tipos de cartão
  no `AppTextField`; `couponLabel` no painel lateral; `StateViewFactory.empty` aceita a animação.
- Suítes verdes: app 212, `core` 235, `design_system` 58, `api_contract` 23, servidor 318;
  analisador sem avisos.
- Docs: README (telas, rotas, cupons e cartões de teste, diagrama, histórico), `docs/API.md`,
  `API_CHANGELOG.md`, `INTER_TELAS.md`, `DESIGN_SYSTEM.md`, `ARQUITETURA.md`, `SIMULACOES.md`.
- Adiado como previsto nas tarefas: textos maliciosos e corrida real de pedidos (onda 7), código do
  cupom no detalhamento e nos documentos (onda 5), "Meus cupons" e "Meus cartões" (onda 6).

### 2026-12-03 — 66. Teste no celular da onda 4, correções da navegação e commit
- O dono testou a onda 4 no celular (servidor em `:8080` e app web em `:5000` pela rede local).
  Ao subir, o servidor aplicou as migrações `005` a `010` e restaurou a base ao seed atual.
- **Erros achados pelo dono e corrigidos:**
  - **Barra inferior não voltava**: Home → Catálogo → Início deixava o Catálogo na tela. As abas
    ficam empilhadas e o esmaecer da aba que saía estava dentro do `TickerMode` desligado, então a
    opacidade ficava presa em 1 por cima da outra (os toques passavam, a imagem não). O esmaecer
    saiu de dentro do `TickerMode` (`home_view.dart`).
  - **"Voltar ao cardápio" voltava em Favoritos**: voltava à Home mantendo a aba aberta antes.
    Agora `AppNavigator.backToMenu()` volta à raiz e avisa a Home (`menuRequests`), que mostra a
    aba Início. Vale também para o "Ver cardápio" da sacola vazia e o "Voltar ao cardápio" das
    telas de erro do pedido.
- Criar e fechar telas conferido: cada aba é criada na primeira visita e mantida; Favoritos é
  recriado a cada visita e o Catálogo a cada filtro novo (a versão antiga é descartada); as telas
  abertas por cima são fechadas ao voltar.
- Novo teste de fluxo `test/flows/navegacao_abas_test.dart` (app real sobre o simulador, tela de
  celular): troca de abas medindo a opacidade real, "Ver cardápio" dos Favoritos e "Voltar ao
  cardápio" com a pilha só com a Home. Sem a correção, falha com "CatalogView continua desenhada
  por cima". Para isso, `AppDependencies.simulate` liga o simulador nos testes.
- Testes do app: **215**; analisador sem avisos.
- A pedido do dono, a onda 4 (pontos 64 a 66) foi commitada na `dev`.

---

### 2026-12-03 — 67. Onda 5 planejada (008, 014-B, 016, 017, 018, 019, 020), sem commit
- Pedido do dono: planejar a onda 5 pelo `specs/ONDAS.md`, parar antes do implement e listar o que
  precisa dele. Cada parte tem plan, research, data-model, contrato (fatias do **1.4.0**),
  quickstart e tasks; a 014-B foi acrescentada como "Parte B" nos arquivos da 014.
- Migrações planejadas: `011_map` (008), `012_order_detail` (016), `013_cancellation` (017),
  `014_invoices` (018), `015_ratings` (019), `016_notifications` (020); a 014-B não cria tabela.
- Decisões técnicas: estados do pedido só acrescentados (MINOR); confirmação dupla e prazos no
  servidor (`DeliveryClosing`, `DeliverySweeper`); marcações do entregador e decisão do ADM por
  operações de demonstração até a onda 7; `RefundPolicy` única (016 e 017); reembolso em dois
  passos; NFC-e simulada por trás do `FiscalIssuer`; avaliação só de quem recebeu; notificações
  criadas pelo servidor, consulta a cada 5 s.
- Análise cruzada da onda: três correções (colunas de `refunds` e schema `Refund` movidos para a
  016; estados novos no mapa da 008; o servidor não tem o pacote `characters`, virou pergunta).
- **A confirmar com o dono (9)**: 008 A-1 `flutter_map`/`latlong2`, A-2 serviços do
  OpenStreetMap/OSRM, A-3 taxa de entrega; 016 A-1 cupom e reembolso no cancelamento; 018 A-1
  `pdf`, A-2 `share_plus`; 019 A-1 avaliar pedido com divergência escondida, A-2 `characters`;
  **020 A-1 divergência com o README** (sino na barra superior × aba "Notificações" da barra
  inferior).

### 2026-12-03 — 68. Onda 5 implementada (008, 014-B, 016, 017, 018, 019, 020), sem commit
- Respostas do dono aos 9 itens do ponto 67: todos **aprovados como propostos** (registrado em
  "A confirmar com o dono — RESPONDIDO" de cada plano). 020 A-1: a **aba "Notificações" da barra
  inferior** abre a lista e mostra o contador, sem sino em cima (fiel ao README).
- Implementado nas duas pontas (servidor e simulador do `core`), com o contrato **1.4.0** fechado
  em fatias e a mesma bateria de contrato verde nos dois. Migrações `011_map` a `016_notifications`.
- 018: o pacote `pdf` conflita com o `qr` do Pix (015). Ficou um **gerador de PDF próprio** no
  servidor (`simple_pdf.dart`), documentado no README e no `docs/SIMULACOES.md`, com o caminho
  para trocar. `share_plus` no app (018 A-2).
- 019: pacote `characters` no servidor e no `core` (A-2), para contar o comentário como o cliente
  vê. Comentário inválido responde `400 validation_error` (o código que já existia); o rascunho
  do contrato falava em `422 validation_failed`, que não existe, e foi corrigido nas fatias 019 e
  020. "Avaliar este café" nos detalhes, selo "Comprou este café", componente `RatingForm`.
- 020: notificações criadas pelo servidor na transação de cada evento (a marcação escondida do
  entregador nunca vira aviso), uma por pedido e tipo; aviso do Pix a 2 minutos no `PixSettler` e
  pela demonstração `POST /demo/pix/{orderId}/expiring`. No app, `NotificationPoller` (5 s, a Home
  o segura, "Sair"/sessão expirada param), aviso curto no topo pelo `NotificationBannerHost` e
  `ScreenTracker` (não aparece na Home, na lista, na tela do mesmo assunto; espera o resultado do
  pagamento). Componentes `NotificationTile`, `NotificationBanner` e o contador "9+".
- Simplificação a revisar: "espera o fim da animação em tela inteira" ficou como "espera a pessoa
  sair do resultado do pagamento"; a tela do pedido cancelado (017) não segura o aviso.
- Adiado como planejado: testes robustos e esteira (onda 7), sons (onda 8), eventos do Painel do
  entregador, do ADM e do chat (onda 7).
- Suítes: app 250, `core` 289, Design System 65, `api_contract` 23, servidor 391 (bateria de
  contrato no servidor e no simulador); `flutter analyze` sem avisos; `flutter build web` OK.
- **Sem commit**, a pedido do dono.


### 2026-12-03 — 69. Correções da onda 5 pelo teste do dono e onda 6 planejada, sem commit
- Teste do dono no celular (prints fora do repositório): tela vermelha ao atualizar o mapa e
  "Não foi possível baixar o arquivo" no comprovante. Causas e correções:
  - O aviso curto (020) fica no `builder` do `MaterialApp`, acima do Navigator, sem `Overlay`; o
    tooltip do "fechar" quebrava a tela. Tirado o tooltip (rótulo "Fechar aviso" pelo `Semantics`);
    teste novo `test/app/notification_banner_host_test.dart` (falha com o tooltip, passa sem).
  - Download pelo navegador (018): faltava `@JS('Blob')` em `lib/app/file_saver/web_download_web.dart`
    ("_Blob is not a constructor"). Conferido num Chrome sem janela, antes (erro) e depois (OK).
  - Ponta a ponta da onda 5 contra o servidor (roteiro fora do repositório, como a Ana pelo
    celular): **36 de 36** (mapa em cada etapa, porta, recebido, notificações em ordem,
    comprovante/PDF/XML, avaliações, cancelamento com reembolso, aviso do Pix, contador).
  - O dono conferiu no celular: funcionando.
- Onda 6 planejada (plan + research + data-model + contratos + quickstart + tasks), contrato
  **1.5.0**:
  - **010** (plano novo): cenas `profile` e `profile_edit`, `ProfileMug` no DS, `PATCH /me`,
    `PUT /me/email`, `PUT /me/password` (encerra as outras sessões), `GET /me/orders` (cursor, 10
    por vez); migração `017_profile` (só índice). 18 tarefas.
  - **011-B**: cena `my_cards`, `DELETE /me/cards/{id}`. 6 tarefas.
  - **014-C**: `address_form` no modo edição pelo perfil; sem contrato novo. 3 tarefas.
  - **021-B**: seção de termos no perfil, `POST /me/data-export` (JSON, 1 por hora),
    `GET /me/deletion` e `POST /me/delete` (anonimiza pedidos, notas e avaliações; apaga o resto;
    tudo ou nada); migração `018_account_deletion`. 10 tarefas.
  - **022-B**: cena `my_coupons` (Disponíveis, Usados e expirados, "Vence hoje", "Usar");
    `GET /me/coupons` ganha `history` e `expiresToday`. 6 tarefas.
- Decisões do dono: o perfil abre pela **foto no topo da Home** (no lugar do botão Sair; tema e
  Sair viram atalhos do perfil; barra inferior com 5 abas) e "Baixar meus dados" é **um único JSON
  formatado**.
- Análise cruzada (feita à mão, sem a skill): sem conflito entre as partes; a única pendência é a
  **B-1 da 021-B** (Política versão 2, que pede novo aceite a contas fora do seed).
- **Como continuar**: (1) o dono responde a B-1 e aprova a onda 6; (2) `.specify/feature.json` já
  aponta para `specs/010-tela-usuario`; (3) `/speckit-implement` na ordem 010 → 011-B → 014-C →
  021-B → 022-B, contrato primeiro (T001 da 010), cada parte com a bateria no simulador e no
  servidor; (4) ao fim, docs, README, suítes e ponto novo aqui. Onda 5 e estas correções continuam
  **sem commit**.

### 2026-12-03 — 70. Onda 5 commitada; onda 6 aprovada e em implementação
- Commit `7c92ca8` na `dev` (onda 5 + correções do mapa e do download), **não enviado** ao GitHub.
  Os planos da onda 6 ficaram fora dele (entram com a implementação da onda 6).
- Respostas do dono: **B-1 aprovada** (Política versão 2; contas de demonstração já vêm com o
  aceite, só as criadas depois aceitam de novo) e **onda 6 aprovada**.
- Regra do dono para esta implementação: se o contexto chegar a 90%, parar, atualizar esta linha
  do tempo (feito, falta, como continuar) e aguardar.
- Progresso da implementação (atualizado ao longo do trabalho): ver "Andamento da onda 6" abaixo.

#### Andamento da onda 6
- 010: T001–T005 feitos (contrato 1.5.0 com a fatia 010 e bateria "perfil 1.5.0" com 6 testes; migração `017_profile`; servidor com `profile_routes.dart` e `order_history.dart`; bateria verde no servidor). T006–T007 feitos: `User.hasPassword`, `OrderSummary`, `OrderHistoryPage`, `ProfileRepository` (update, changeEmail, changePassword, history); simulador com as mesmas regras (`mock_accounts.dart` perfil, `MockDatabase.orderHistory`/`revokeOtherSessions`); versão 1.5.0 no servidor (`config.dart`) e no simulador; teste `packages/core/test/profile_repository_test.dart`; core 298 verdes. T008 feito: DS com `ProfileMug` (+ `profile_mug_painter.dart`), `OrderHistoryTile`, `ShortcutRow` e teste `profile_components_test.dart` (DS 68 verdes); o `AvatarButton` virou o `AvatarComponent` existente com toque na Home. Faltam no T008: seção no Sample App e `docs/ASSETS.md` (`profile_mug`). T009–T015 feitos: cenas `lib/scenes/profile/` (caneca, dados, histórico com rolagem infinita, erro só no histórico, vazio com "Ver cardápio", atalhos Favoritos/Tema/Sair; `accountShortcuts` e `privacyShortcuts` para 011-B, 022-B e 021-B) e `lib/scenes/profile_edit/` (nome e usuário com descarte, foto, endereço pela `address_form`, e-mail e senha na mesma tela em seções, não em folhas); Home com a foto no topo (`openProfile`, `ProfileExit`), tema e Sair fora do topo; `profileRepository` no `AppDependencies`; app 251 verdes. T016–T018 feitos: `test/scenes/profile_view_model_test.dart` (6), docs (API, API_CHANGELOG 1.5.0, ARQUITETURA, DESIGN_SYSTEM, SIMULACOES, ASSETS `profile_mug`), README (Perfil, Home com a foto, rotas, 1.5.0, histórico), Sample App (seção "Perfil (010)"); suítes: app 257, core 298, DS 68, api_contract 23, analyze limpo. **010 concluída (18/18).**
- 011-B concluída (6/6): contrato `DELETE /me/cards/{id}` + bateria "meus cartões 1.5.0"; servidor `CardRoutes.remove`; simulador `removeCard`; `CardRepository.remove`; DS `SavedCardTile`; cena `lib/scenes/my_cards/` ligada ao atalho do perfil (`profile_factory.dart`); teste `my_cards_view_model_test.dart`; docs e README.
- 014-C concluída (3/3): regra "endereço pelo perfil 1.5.0" na bateria (servidor e simulador verdes), teste do modo edição em `address_form_view_model_test.dart`, docs e README. A `address_form` já abria preenchida pela sessão.
- 021-B concluída (10/10, T084 adiada para a onda 7): contrato (84 operações), bateria "meus dados e excluir conta 1.5.0", migração `018_account_deletion.sql`, `privacy_routes.dart`, `mock_privacy.dart`, `PrivacyRepository`, cenas `data_export` e `account_deletion` ligadas aos atalhos "Termos, privacidade e dados" do perfil (Termos, Política, Créditos, Baixar meus dados, Excluir conta), teste `privacy_view_models_test.dart` (3), **Política de Privacidade 2.0** (servidor `LegalTexts.privacyVersion` e simulador; seed com o aceite das contas demo; testes passaram a usar `privacyVersion: 2.0`), docs e README.
- 022-B concluída (6/6): `history` e `expiresToday` em `GET /me/coupons` (servidor `coupon_routes.dart`, simulador `mock_coupons.dart`, `CouponRepository.mine`), DS `CouponTile` (teste e Sample App), cena `lib/scenes/my_coupons/` no atalho do perfil, teste `my_coupons_view_model_test.dart`, docs e README.
- **Onda 6 implementada (2026-12-03)**, sem commit (aguardando o dono). Suítes: servidor 402, core 303, app 263, DS 70, api_contract 23, analyze limpo (app e Sample App). Correções de testes no caminho: aceite do Bruno de teste e testes de integração com `privacyVersion 2.0`; `middlewares_test` com 1.5.0.
- Próximo: o dono testa (servidor :8080 e app :5000 reiniciados com a 1.5.0); depois, se ele pedir, commit da onda 6 na `dev`; então onda 7 (024–030 e a esteira 009).


### 2026-12-03 — 71. Onda 6 implementada (010, 011-B, 014-C, 021-B, 022-B), sem commit
- Contrato **1.5.0** (aditivo, 84 operações), com bateria por spec contra o servidor e o simulador.
- **010 Perfil**: aberto pela foto no topo da Home; caneca com a foto, dados, histórico de compras
  (10 por vez) e atalhos (tema e Sair saíram do topo da Home). "Editar perfil": nome, usuário, foto,
  endereço, e-mail e senha (trocar a senha encerra as outras sessões; Google/Apple: "Criar senha").
- **011-B Meus cartões**: listar, adicionar (tela da 011-A) e remover (`DELETE /me/cards/{id}`).
- **014-C**: endereço pelo "Editar perfil", já preenchido; pedidos antigos não mudam.
- **021-B**: Termos, Política e Créditos no perfil; **Baixar meus dados** (um JSON formatado, senha,
  1 por hora); **Excluir conta** (prévia do que apaga e guarda, senha ou "EXCLUIR", recusa com pedido
  em andamento, abrir mão do reembolso, volta ao login). Migração `018_account_deletion` (pedidos,
  notas e avaliações ficam sem dono, "Cliente"). **Política de Privacidade 2.0** (B-1).
- **022-B Meus cupons**: Disponíveis ("Vence hoje", "Usar" aplica no carrinho e abre o pedido) e
  Usados e expirados (90 dias).
- Suítes: servidor 402, core 303, app 263, DS 70, api_contract 23; `flutter analyze` limpo.
- Pendências conhecidas: regras 8 e 10 da 021-B e "último ADM" sem teste automático; T084 da 021-B
  na onda 7. Servidor :8080 e app :5000 reiniciados com a 1.5.0 para o teste do dono.
- `specs/ONDAS.md` ganhou o **checklist das ondas** (concluídas e o estado das outras).


### 2026-12-03 — 72. Onda 6 testada pelo dono, commitada e enviada
- O dono testou a onda 6 na tela: o envio da foto do perfil e as demais telas (perfil, edição,
  Meus cartões, endereço, privacidade e Meus cupons) funcionaram.
- Commit `feat: onda 6 (010, 011-B, 014-C, 021-B, 022-B) com contrato 1.5.0` na `dev` e **push**
  da `dev` ao GitHub (leva junto a onda 5, `7c92ca8`, que estava só local). A `main` não foi tocada.
- `specs/ONDAS.md`: onda 6 marcada como concluída no checklist.


### 2026-12-03 — 73. Onda 7: planejamento em andamento
- Pedido do dono: iniciar o planejamento da onda 7 (024–030 e a esteira 009 no fim). Planejar uma
  spec por vez, na ordem 024 → 025 → 026 → 027 → 028 → 029 → 030 → 009, e parar para aprovação no
  fim. Regra dos 90% de contexto continua valendo.
- Contrato da onda: **1.6.0** (não confundir com o "portão de acesso 1.6.0" da constitution).

#### Andamento do planejamento da onda 7
- 024 planejada: `plan.md`, `research.md` (R1–R8), `data-model.md` (migração `019_admin_base`),
  `contracts/adm-base-1.6.0.md` (regras 1–8), `tasks.md` (T001–T017). Respostas do dono: **A-1** senha a
  cada ação sensível; **A-2** `admin` / `admin@coffee.dev` / `123456`; **A-3 (pedido novo)**: as
  funções de demonstração saem das telas do cliente e vão para a aba **Demonstração** do ADM, com
  botões que forçam cada inter tela de erro (spec 024 ganhou US4 e FR-013; tarefas T018–T020;
  regras 9–10 no contrato). Exceções: `/demo/inbox` (recuperação de senha) e `/demo/reset` (chave
  das suítes).
- **Divergência resolvida (025 × README)**: a taxa de entrega continua pela distância; o ADM
  configura base até 3 km, valor por km e teto (spec 025 ajustada: clarify, US3, FR-005, Assumptions).
  README ganhou a entrada "onda 7 em planejamento" com as decisões.
- 025 planejada: `plan.md`, `research.md` (R1–R8), `data-model.md` (migração
  `020_admin_operation`: status do produto, custo por tamanho e adicional, compatibilidade por
  tipo e tamanho, custo do momento da compra, nota da revisão), `contracts/adm-operation-1.6.0.md`
  (regras 1–10), `tasks.md` (T001–T016). Sem pendências com o dono.
- 026 planejada: `plan.md`, `research.md` (R1–R7), `data-model.md` (migração `021_admin_people`:
  `users.status` com `under_review` para a 030, motivo, `last_login_at`; destaque e motivo nas
  avaliações, mantendo o `hidden` da 019), `contracts/adm-people-1.6.0.md` (regras 1–9), `tasks.md`
  (T001–T014). Pendência com o dono: **P-1** (entregador de demonstração `carlos` /
  `carlos@coffee.dev` / `123456`).
- 027 planejada: `plan.md`, `research.md` (R1–R7, fórmulas do lucro), `data-model.md` (migração
  `022_admin_monitoring`: bairro no pedido, centro dos bairros, erros e saúde de 24 h),
  `contracts/adm-monitoring-1.6.0.md` (regras 1–7), `tasks.md` (T001–T011). Gráficos no DS sem
  dependência nova. Sem pendências com o dono.
- 028 planejada: `plan.md`, `research.md` (R1–R8), `data-model.md` (migração `023_courier`),
  `contracts/courier-1.6.0.md` (regras 1–11), `tasks.md` (T001–T015). Pacotes `geolocator` e
  `url_launcher` (exceção 1.7.0 da constitution). Código único `staff_password_only` para ADM e
  entregador (024 ajustada). A pendência P-1 da 026 saiu: a 028 já define a conta `entregador`.
  Pendências com o dono: **E-1** (Política 3.0 citando a localização do entregador, com o aceite das
  contas demo no seed) e **E-2** (teste do painel no celular Android).
- 029 planejada: `plan.md`, `research.md` (R1–R7; consulta a cada 2 s, sem pacote novo),
  `data-model.md` (migração `024_chat`), `contracts/chat-1.6.0.md` (regras 1–9), `tasks.md`
  (T001–T011). Sem pendência nova (a Política 3.0 da E-1 também cita a guarda de 6 meses).
- 030 planejada: `plan.md`, `research.md` (R1–R5, marcos das animações), `data-model.md`
  (migração `025_account_review`: `review_note` separado do motivo), `contracts/account-state-1.6.0.md`
  (regras 1–6), `tasks.md` (T001–T009). Sem pendências.
- 009 planejada: `plan.md` (comando único `tool/esteira.ps1`/`.sh`, relatório com fluxo e passo,
  textos maliciosos em todo campo, matriz de acesso negado, fluxos de ponta a ponta por grupo,
  GitHub Actions com Postgres) e `tasks.md` (T001–T015). Sem rotas novas no contrato.
- Conferência cruzada (analyze): migrações 019–025 em ordem; código único `staff_password_only`;
  lacuna corrigida (decisões do "Cliente ausente" na revisão viraram a T016 da 028); `review_note`
  separado do motivo da suspensão (026 × 030).
- **Onda 7 planejada (2026-12-04).** Respostas do dono: **E-1** Política 3.0 com o aceite das contas
  demo no seed; **E-2** o painel do entregador abre **também no navegador**, com a posição simulada
  (spec 028 ajustada: clarify, FR-002, edge case; plan, research R8 e T010); **G-1** ponta a ponta
  pelas ViewModels contra o servidor real; **G-2** GitHub Actions a cada push na `dev` e em PR para a
  `main`. README atualizado. Falta só a **aprovação** para `/speckit-implement` na ordem 024 → 025 →
  026 → 027 → 028 → 029 → 030 → 009. `.specify/feature.json` aponta para `specs/024-adm-base`.


### 2026-12-04 — 74. Planos da onda 7 enviados; fim da sessão
- Commit `3a452ae` (planos da onda 7, 024–030 e 009) enviado à `dev`. O PR `dev` → `main` **não foi
  aberto**: o `gh` desta máquina não está logado (`gh auth login`); o dono preferiu só subir para a
  `dev`. Quando abrir, o PR leva as ondas 5 e 6 e os planos da onda 7.
- Estimativa dada ao dono para implementar a onda 7: 10–15 h de trabalho, 5–7 sessões, em 4 blocos:
  A (024 + 030), B (025 + 026 + 027), C (028 + 029), D (009), com teste do dono ao fim de cada bloco.
- O dono cogitou remover o GPS da 028 e voltou atrás: **fica com GPS** (celular com GPS real,
  navegador com a posição simulada). A edição da spec foi desfeita; o git já estava certo.
- Servidor (:8080) e app (:5000) desligados no fim da sessão.
- **Para continuar**: o dono aprovar a implementação; começar pelo bloco A com
  `/speckit-implement` na 024 (`.specify/feature.json` já aponta para `specs/024-adm-base`). Subir o
  servidor com `cd server && dart run bin/server.dart` e o app com
  `flutter run -d web-server --web-hostname 0.0.0.0 --web-port 5000`.

### 2026-12-04 — 75. Onda 7, bloco A implementado (024 + 030), sem commit
- Máquina `C:\Users\07115605106\project\meu-app` atualizada com a `dev` e configurada (Postgres
  portátil rodando; o `pg_local.ps1` foi bloqueado pela política de execução do PowerShell, e o
  status foi conferido direto pelo `pg_ctl`).
- **024 — Painel de ADM (base)**, contrato 1.6.0, 20/20 tarefas:
  - Servidor: `server/lib/src/admin/` (`AdminGuard`: papel lido do banco em toda chamada, `403
    forbidden` "Acesso negado." e registro em `access_denials`; `AdminRoutes`: dashboard, pedidos,
    detalhe, registro e `/admin/demo`; `AuditLog`); migração `019_admin_base` (`audit_log` só de
    acréscimo por gatilho). `/demo/*` exige ADM (menos `inbox` e `nfce`; `reset` e
    `legal/*/publish` aceitam a chave ou o ADM) e as operações agem como o dono do pedido,
    auditadas como `demo.<op>`. Conta ADM só com senha (`403 staff_password_only` em external,
    remembered e resume; sem senha, recebe o código para criar a sua) e nunca lembrada.
  - Seed: `admin` / `admin@coffee.dev` / `123456` e pedidos de hoje `ord_0951`–`ord_0953`.
  - Core: `AdminRepository` (as operações de demonstração saíram do `OrderRepository`),
    `admin_models.dart`, simulador `mock_admin.dart`.
  - DS: `StatTile`, `AdminMenuTile`, `AuditEntryTile` (teste e Sample App).
  - App: `PostLoginRouter` manda o ADM para `admin_home`; cenas `admin_home` (índices a cada 30 s),
    `admin_orders`, `admin_order_detail`, `admin_audit` e `admin_demo` (operações e "Forçar: <inter
    tela>"); o login mostra "Contas ADM entram só com senha."; o cliente perdeu "Atualizar status"
    e "Simular pagamento agora".
- **030 — Perfil em análise e bloqueado**, 8/9 tarefas:
  - Pergunta ao dono: a 030 depende da 026 (bloco B). **Resposta: fazer a 030 agora, sem a parte
    do ADM**; a T007 ("Colocar em análise" e "Encerrar análise" na ficha do usuário) vai para o
    bloco B, com a 026.
  - Servidor: `AccountState` confere `users.status` no login (depois das credenciais) e em toda
    chamada (`403 account_under_review` / `account_suspended` com o motivo) e encerra as sessões e
    os aparelhos lembrados; migração `025_account_review` (as colunas de situação nascem aqui; a
    `021_admin_people` da 026 não deve recriá-las, nota no data-model da 026).
  - Seed: `cliente_analise` e `cliente_bloqueado` (motivo "Uso indevido de cupons"), senha `123456`.
  - DS: animações `account_review`, `account_review_retry` e `account_blocked` (marcos no
    `docs/ASSETS.md`). App: cena `account_state` (tela inteira, sem volta), aberta pelo login, pela
    Launch e no meio do uso; o app esquece a sessão e a conta lembrada.
- Suítes verdes: servidor 422, core 321, app 274, DS 79, api_contract 23; `flutter analyze` e `dart
  analyze` limpos. Docs: API, API_CHANGELOG 1.6.0, ARQUITETURA, DESIGN_SYSTEM, SIMULACOES,
  INTER_TELAS, ASSETS e README.
- **Desvios a confirmar com o dono:**
  1. `/demo/nfce` continua aberta (o cliente a abre pelo QR da nota), fora da lista literal da 024
     FR-013.
  2. O Pix de demonstração continua com o resultado sorteado: o contrato não deixa o ADM escolher
     aprovado ou negado.
  3. "Emitir a nota" não tem botão na aba Demonstração: a NFC-e sai sozinha na aprovação.
  4. "Forçar: sessão expirada" mostra só o aviso, para não encerrar a sessão do ADM.
  5. Na 030, "Tentar de novo" só aparece quando a tela vem do login (fora dele o app não tem as
     credenciais para entrar de novo).
  6. O `403 account_*` em "qualquer rota" foi documentado no contrato só em `GET /me` e nas rotas de
     entrada; as outras rotas não listam esse 403 no `openapi.yaml`.
- Nada foi commitado.
- **Para continuar**: o dono testa o bloco A (servidor `cd server && dart run bin/server.dart`, que
  aplica as migrações 019 e 025 e restaura o seed; app `flutter run -d web-server --web-hostname
  0.0.0.0 --web-port 5000`; contas `admin`, `cliente_analise`, `cliente_bloqueado`), responde os
  desvios e pede o commit. Depois, bloco B (025 + 026 + 027 + a T007 da 030), com
  `.specify/feature.json` apontando para `specs/025-adm-operacao`.

### 2026-12-04 — 76. Gateway de pagamento, inter telas forçadas para todos e painel compacto, sem commit
- **Bloco de confirmação do gateway** (pedido do dono: o sistema deve estar pronto para virar real;
  só o pagamento, sem voltar nas outras simulações). Arquivo novo
  `server/lib/src/payments/gateway_confirmation.dart` (`GatewayConfirmation`): recebe `reference`
  (cartão: `attemptId`; Pix: `txid`), `amountCents` e `method` e devolve aprovado ou recusado. Guarda
  o endpoint que seria o do gateway real (`POST https://gateway-de-pagamento.exemplo/v1/confirmations`,
  fictício), mas só sorteia a resposta (`PAYMENT_APPROVAL_RATE`). Respostas do dono: vale para
  **cartão e Pix**; os **cafés de cenário continuam** antes do bloco (`PaymentScenario.forced`).
  `SimulatedPaymentGateway` e `SimulatedPixGateway` usam o bloco. O formato da API não mudou.
  - Pedido do dono: documentar **no contrato, não direto no README**. Feito em `docs/API.md`
    ("Bloco de confirmação do gateway de pagamento (simulado)"), no `openapi.yaml` (`POST /orders`)
    e no `API_CHANGELOG`.
- **Inter telas forçadas** (pedido do dono ao testar: "o ADM pode forçar para todos, mas nunca pra
  ele mesmo"; diverge da 024 US4/FR-013, perguntado antes):
  - `POST /demo/inter-screens` (só ADM, auditado como `demo.interscreens`) com `screen`
    (`no_internet`, `server_down`, `unexpected_error`, `product_unavailable`, `order_not_found`,
    `not_found`). Migração `026_demo_inter_screens`.
  - Cada conta que não é ADM recebe o envio uma vez, em até 2 minutos, no campo `demoInterScreen` de
    `GET /me/notifications/unread-count`. O app (`NotificationPoller.interScreens` e
    `ForcedInterScreenHost` no `builder` do `MaterialApp`) mostra a inter tela por cima da tela atual.
  - Botões "Forçar para todos: <inter tela>" na aba Demonstração; o ADM vê só a confirmação. A sessão
    expirada saiu da lista (tiraria todo mundo da conta). Decisões minhas, a confirmar: validade de
    2 minutos e a sessão expirada fora.
  - Atualizados: spec 024 (cenário 4 e FR-013 riscados e substituídos), nota cruzada na 028 (o painel
    do entregador deve manter a consulta do contador), contrato, `docs/API.md`, `API_CHANGELOG` e README.
- **Início do Painel de ADM compacto** (desenho do dono): largura máxima de 480, índices 2 x 2 com
  altura fixa de 112 e o menu logo abaixo (`admin_home_view.dart`). No README.
- Testes verdes: servidor 423, core 321, app 275, api_contract 23; analisadores limpos. Servidor
  (:8080) e app (:5000) reiniciados com a migração 026.
- **O que falta da onda 7:**
  - Bloco A: o dono testar, responder os 6 desvios do ponto 75 e pedir o commit (tudo desde o ponto
    75 está sem commit, inclusive este ponto).
  - Bloco B (42 tarefas): 025 operação (16), 026 pessoas (14, com a T007 da 030), 027
    monitoramento (11).
  - Bloco C (27 tarefas): 028 painel do entregador (16; também deve receber as inter telas
    forçadas), 029 chat da entrega (11).
  - Bloco D: 009 esteira (15 tarefas, testes robustos e ponta a ponta).
- ~~**Perguntas em aberto com o dono:**~~ → respondidas no ponto 81. (1) link no README para a seção do gateway no contrato ou nada;
  (2) atualizar o `docs/SIMULACOES.md` com o bloco do gateway; (3) a mensagem de início do servidor
  ainda cita só "Ana, Bia, Caio e Davi".

### 2026-12-04 — 77. Bloco A enviado; bloco B (025) em implementação, sem commit
- O dono pediu o commit do bloco A: `528800c` na `dev`, enviado ao GitHub pelo login do navegador
  (Git Credential Manager só no comando, sem mudar a configuração do git). As perguntas do ponto 76
  continuam abertas.
- Pedido do dono: "continue a implementar o que falta". Bloco B começou pela **025**
  (`.specify/feature.json` → `specs/025-adm-operacao`).

#### Andamento da 025
- **Feito (servidor, T001–T007):**
  - Migração `020_admin_operation` (`products.status`, custos em `product_sizes` e `extras`,
    `coupon_categories`, `coupon_sizes`, `order_items.unit_cost/extras_cost`, decisão com nota em
    `delivery_reviews`, `product_images`, `closed_by = 'admin'`). Seed: status e custos de
    demonstração (35 % do tamanho, 30 % do adicional) e o **CAFE10 já usado** por `u_r1` (fica travado).
  - Rotas em `server/lib/src/admin/`: `menu_admin_routes.dart` (produtos, foto em
    `/v1/product-images/{id}`, categorias, adicionais), `coupon_admin_routes.dart` (promoções e
    cupons, compatibilidade por tipo, tamanho e produto, trava do cupom usado),
    `fee_admin_routes.dart` (senha a cada salvamento), `review_admin_routes.dart` (fila, detalhe,
    decisão com nota, primeira vale), `admin_text.dart` (portão de texto). `CouponService` com tipo e
    tamanho; catálogo esconde o arquivado; o pedido grava o custo do momento da compra.
  - Contrato: fatia 025 no `openapi.yaml` e bateria "adm operação 1.6.0 (025)" (6 testes, verde no
    servidor). Desvio: produto indisponível no carrinho continua `422 product_unavailable` (da 1.3.0),
    não o `409` do texto da 025.
  - Lições: comentário `--` dentro do SQL e parâmetro usado com dois tipos quebram o driver; rota com
    parâmetro opcional precisa de lambda no `shelf_router`.
- **Feito (T008):** simulador `mock_admin_operation.dart` (mesmas regras; `MockCoupons` com tipo e
  tamanho; `MockDelivery` com motivo, entrada e decisão do ADM; CAFE10 usado no seed), modelos
  `admin_operation_models.dart` e `AdminOperationRepository` (exportados no `core`), `put` com
  cabeçalhos; bateria verde no simulador (247) e `core` 329. Tarefas T001–T008 marcadas.
- Suítes depois do T008: servidor (bateria 025 verde), `core` 329, app 275, `api_contract` 23 (contagens
  do `response_validator_test` atualizadas: 115 operações, 12 rotas `/demo/*`); analisadores limpos.
- **Como continuar:** `.specify/feature.json` já aponta para `specs/025-adm-operacao`; seguir pelo
  T009 no `tasks.md` (as T001–T008 estão marcadas). Nada commitado desde o `528800c`.
- **Falta:** T009 (DS), T010–T015 (cenas e textos), T016 (docs, `info` do openapi, README).
  Depois 026 (+ T007 da 030) e 027.

### 2026-12-04 — 78. 025 (servidor e simulador) commitada e enviada
- A pedido do dono, o que foi feito da 025 (T001–T008, ponto 77) foi commitado na `dev` e enviado ao
  GitHub (login pelo navegador, como no ponto 77). A `main` não foi tocada.
- **Para continuar:** `/speckit-implement` na 025 a partir do T009 (Design System), depois T010–T016;
  em seguida 026 (+ T007 da 030) e 027. Perguntas do ponto 76 e desvios do ponto 75 continuam
  abertos.

### 2026-12-04 — 79. 025 concluída (T009–T016), sem commit
- **Design System (T009)**: `AdminProductTile`, `PriceCostRow` (margem e "Este tamanho dá
  prejuízo."), `ReviewQueueTile`, `CompatibilityPicker` e o campo `money` no `AppTextField`; teste e
  seção "Painel de ADM: operação (025)" no Sample App.
- **App (T010–T013)**: 10 cenas novas (`admin_menu_items`, `admin_product_form`, `admin_categories`,
  `admin_extras`, `admin_promotions`, `admin_coupons`, `admin_coupon_form`, `admin_fees`,
  `admin_reviews`, `admin_review_detail`), com o comum em `lib/app/admin_scene.dart` (erros, senha,
  janela de edição, `AdminPage`). Menu do início com Revisões, Cardápio, Promoções e cupons e Taxas;
  o índice "Análises humanas" abre a fila.
- **Lacuna do T008 completada**: o simulador e o `AdminOperationRepository` não tinham a foto do
  produto (`PUT /admin/products/{id}/image`, `GET /product-images/{id}`); acrescentada.
- **T014**: o simulador passou a usar as taxas do ADM no carrinho, na cotação, no pedido e na política
  de cancelamento (`{{taxa}}`), como o servidor já fazia; `Formatters.percent` evita "15.0%".
- **Corrigido no caminho**: cupom travado mandava o fim como "fim do dia" e o servidor recusava como
  "estender"; pedido que saiu da fila caía na inter tela genérica em vez do aviso próprio.
- ~~**Desvio a confirmar com o dono**: o formulário do produto não tem grão, índices de sabor nem "aceita
  leite" (FR-002)~~ → resolvido no ponto 80 (o dono pediu para acrescentar).
- Suítes: app 285, core 332, DS 84, api_contract 23; a suíte do servidor foi interrompida a pedido do dono (o código do servidor não mudou nesta etapa); analisadores limpos. Docs:
  API, API_CHANGELOG, SIMULACOES, DESIGN_SYSTEM, ARQUITETURA, `info` do openapi e README.
- **Para continuar:** o dono confere a 025 na tela (conta `admin` / `123456`) e pede o commit; depois
  026 (+ T007 da 030) e 027, com `.specify/feature.json` → `specs/026-adm-pessoas`.

### 2026-12-04 — 80. Grão, índices e leite no cardápio do ADM (em andamento, sem commit)
- Respostas do dono: (1) **acrescentar agora** grão, índices de sabor e "aceita leite" ao formulário
  do produto (025 FR-002); (2) depois, **commit e push da 025 na `dev`** e seguir para a 026
  (+ T007 da 030) e a 027.
- Sem migração: as colunas já existem (`bean_id`, `bitterness`, `sweetness`, `acidity`, `body` de 0 a
  5 em meios pontos, `has_milk`).
- **Feito:**
  - Contrato (`openapi.yaml`): rota nova `GET /admin/beans` (`AdminBeanList` de `Bean`);
    `AdminProduct` e `AdminProductInput` ganham `beanId` (nulo), `profile` (`SensoryProfile`, nulo) e
    `hasMilk`.
  - Servidor (`menu_admin_routes.dart` e `server.dart`): leitura, validação (grão existente; índices
    de 0 a 5 em meios pontos; `hasMilk` booleano), gravação (`_writeTaste`) e a rota `beans`.
    `dart analyze` limpo.
  - Simulador: `MockAdminOperation` com os mesmos campos, `beans()` e a rota; o leite passou de
    conjunto fixo para `MockCustomization.milkProducts` (começa pelo seed, o ADM muda).
  - Core: `AdminProduct.beanId/profile/hasMilk` e `AdminOperationRepository.beans()`. Analisador limpo.
- **Falta:**
  ~~1 a 5~~ → feitos depois do commit `1962e32` (o dono pediu o commit com esta parte em andamento):
  - App: `admin_product_form` com a seção "Grão e sabor" (grão em chips, tocar de novo tira; "Aceita
    leite"; "Tem índices de sabor" abre os 4 campos de 0 a 5 em meios pontos).
  - Correção: produto do seed com índice nulo quebrava a leitura do cardápio do ADM (simulador e
    servidor); agora cada índice pode ser nulo, como o `SensoryIndex` do contrato.
  - Testes: caso novo na bateria "adm operação 1.6.0" (grãos, gravação vista pelo cliente, índice 5,3
    → 400) e no `admin_operation_view_models_test.dart`; `response_validator_test` com 116 operações.
  - Docs: `docs/API.md`, `API_CHANGELOG` e README (linha da tela e rota `/admin/beans`).
  - Suítes: app 286, core 333 (bateria no simulador), api_contract 23; servidor 430 (com Postgres); analisadores limpos.
  6. ~~Falta: commit e push na `dev`~~ → commit `b17bc35`, enviado com o `1962e32`. Falta seguir para a
     026 (+ T007 da 030) e a 027, com `.specify/feature.json` → `specs/026-adm-pessoas`.

### 2026-12-04 — 81. Respostas do dono aos desvios do ponto 75 e às perguntas do ponto 76
- Questionário respondido pelo dono; todas as respostas foram as recomendadas:
  - `/demo/nfce` **continua aberta** (QR da nota); resposta do Pix de demonstração **continua
    sorteada**; **sem botão** "emitir a nota" (a NFC-e sai na aprovação). Registrado na 024 FR-013.
  - 030: "Tentar de novo" **só vindo do login**; `403 account_*` com **nota geral** no início do
    `openapi.yaml` (e no README), sem repetir em cada rota. Registrado nas clarificações da 030.
  - Inter telas forçadas: **2 minutos** de validade e **sem a sessão expirada** (confirmado).
  - Gateway: seção nova "Bloco de confirmação do gateway" no `docs/SIMULACOES.md` e **link no
    README** (seção do contrato), sem repetir o conteúdo.
  - A mensagem de início do servidor passou a listar todas as contas de demonstração.
- O item 6 do ponto 75 ("Forçar: sessão expirada" só com aviso) já tinha saído no ponto 76.
- **Sem pendências de perguntas.** Falta só a implementação: 026 (14) + T007 da 030, 027 (11), 028
  (16), 029 (11) e 009 (15), e o dono testar a 025 na tela.
- Commit `32511d9` (respostas e docs), enviado. O dono pediu para seguir com a implementação.

### 2026-12-04 — 82. 026 implementada (com a T007 da 030), sem commit
- `.specify/feature.json` → `specs/026-adm-pessoas`. Checklist 16/16.
- **Feito:** T002, migração `021_admin_people.sql` (`users.last_login_at`; em `product_reviews`:
  `featured`, `block_reason`, `moderated_by`, `moderated_at` e índice único parcial do destaque).
- **Reaproveitar:** `AdminGuard.reauth` (senha a cada ação), `PasswordRecovery.request(identifier)`,
  `RateLimiter.accountClear('user:<id>')` (desbloquear), `AccountState` (030, já recusa conta
  suspensa e em análise e encerra as sessões), `_state` da `privacy_routes.dart` (pedido em andamento),
  `last_admin` como na 021-B.
- **Feito também (servidor, T001 e T003–T006):** fatia 026 no `openapi.yaml` (16 operações; `featured` na avaliação pública; `response_validator_test` com 132); bateria "adm pessoas 1.6.0 (026)" com 7 testes, **verde no servidor**; `user_admin_routes.dart` (lista com curinga como texto, ficha mínima, recuperação, desbloquear, suspender/reativar, papéis com `last_admin` e `codeSent`, e a análise da 030: `POST /admin/users/{id}/review` e `/review/end`), `courier_admin_routes.dart` (contadores em 0 até a 028), `rating_admin_routes.dart` (bloquear, desbloquear, destacar 1 por café, excluir); destaque no topo de `GET /products/{id}/reviews`; `last_login_at` gravado no `SessionService.create`. Correção: `/admin/beans` (ponto 80) não estava na lista de caminhos conhecidos e ficava sem o portão de ADM; agora está.
- **Feito também (T007):** simulador `mock_admin_people.dart` (mesmas regras; `MockDatabase.unlock/isLocked`, `MockAccounts.endSessions`, `MockRatings.orderRatingsList/removeOrderRating`, destaque no topo da lista pública, `lastLoginAt`), bateria da 026 **verde no simulador**; core `admin_people_models.dart` e `AdminPeopleRepository` (com `startReview`/`endReview` da 030) e `admin_people_repository_test.dart`.
- **Feito também (T008):** DS `StatusBadge`, `UserRowTile`, `RatingModerationTile` (um arquivo cada), teste e Sample App.
- **Feito também (T009–T012 e 030 T007):** cenas `admin_users` (lista de usuários e, com `couriers: true`, a de entregadores; busca com espera curta, filtros, "Ver mais"), `admin_user_detail` (ficha, contadores do entregador, histórico; ações: recuperação, desbloquear, suspender com motivo, reativar, **Colocar em análise** e **Encerrar análise** (030 T007, tarefa marcada), papéis; senha a cada ação), `admin_ratings` (filtros, bloquear com motivo, desbloquear, destacar, excluir; lembrete da política); menu do início com Usuários, Entregadores e Avaliações; rótulos novos no `AdminFormat.action`; "Em destaque" no `Review` e no `ReviewTile` (o "Oculta pela moderação" já existia da 019). **Desvio**: entregadores usam as mesmas cenas de usuários (modo `couriers`), em vez de `admin_couriers` e `admin_courier_detail` separadas.
- **Feito também (T013–T014):** `admin_people_view_models_test.dart` (6 testes); docs `API.md` (seção da 026), `API_CHANGELOG`, `DESIGN_SYSTEM`, README e `info` do contrato.
- **026 concluída (14/14) e 030 completa (9/9), sem commit.** Suítes: servidor 437 (com Postgres), app 292, core 341, DS 88, api_contract 23; analisadores limpos.
- **Para continuar:** o dono confere a 026 na tela (conta `admin` / `123456`: Usuários, Entregadores, Avaliações; a ficha da Ana tem "Colocar em análise") e pede o commit; depois a 027 (monitoramento), com `.specify/feature.json` → `specs/027-adm-monitoramento`.

### 2026-12-04 — 83. 025 e 026 testadas pelo dono; 026 commitada
- O dono testou na tela a 025 (cardápio, promoções e cupons, taxas, revisões, grão e sabor) e a 026
  (usuários, entregadores, avaliações e a análise da 030): aprovadas.
- Desvio da 026 aceito no teste: os entregadores usam as mesmas telas de usuários (modo
  `couriers`), em vez de cenas separadas.
- Commit da 026 (com a T007 da 030) na `dev`, a pedido do dono.
- **Bloco B:** falta só a **027** (monitoramento, 11 tarefas), com `.specify/feature.json` →
  `specs/027-adm-monitoramento`. Depois, blocos C (028, 029) e D (009).

### 2026-12-04 — 84. 027 implementada (fecha o bloco B), sem commit
- Máquina `C:\Users\joaov\Downloads\projecto`: `dev` atualizada até `a612839`; o dono pediu para seguir
  as próximas etapas. `.specify/feature.json` → `specs/027-adm-monitoramento`. Checklist 16/16; 11/11 tarefas.
- **Servidor**: migração `022_admin_monitoring` (`orders.address_district` gravado na criação,
  `orders.cancelled_stage`, `district_centers`, `error_events`, `health_samples`; itens antigos ganham o
  custo do tamanho de hoje); `dashboard_routes.dart` (resumo, série, rankings e regiões, somas em
  centavos); `status_routes.dart` (verificação a cada 30 s ligada no `bin/server.dart`); `metrics.dart`
  (tempo de resposta, pedidos por minuto e o código de cada erro, sem dados pessoais). O `MapService` e
  a rota de CEP avisam o status do resultado de cada consulta real.
- **Contrato**: fatia 027 no `openapi.yaml` (136 operações) e bateria "adm monitoramento 1.6.0 (027)"
  com 7 regras, verde no servidor e no simulador na primeira rodada.
- **Core**: `mock_admin_monitoring.dart`, `admin_monitoring_models.dart`, `AdminMonitoringRepository`.
- **DS**: `MoneySummaryCard`, `BarChart` (CustomPainter, números em texto), `RankingList`, `HealthRow`;
  teste e Sample App.
- **App**: cenas `admin_dashboard`, `admin_regions` (mapa por centro de bairro; sem imagens, mapa
  simplificado) e `admin_status` (30 s); "Vendas do dia" abre o dashboard no Hoje; menu com Dashboard e
  Status do servidor.
- **Desvios aprovados pelo dono** (questionário, todas as respostas recomendadas; registrados no `tasks.md` da 027): centro do bairro não é
  geocodificado (só os bairros conhecidos; os outros ficam só na lista); "mais bem avaliados" usa todas
  as avaliações visíveis, não só as do período; mapa e CEP no status mostram o último resultado real (sem
  chamar os serviços públicos a cada 30 s); campos a mais (`cancelled_stage`, `tileUrl` nas regiões,
  `history24h`).
- Suítes: servidor 444, core 350, app 296, DS 92, api_contract 23; analisadores limpos. Docs: API,
  API_CHANGELOG, ARQUITETURA, DESIGN_SYSTEM, README e `specs/ONDAS.md` (bloco B concluído).
- **Para continuar**: o dono testa a 027 (conta `admin` / `123456`: Dashboard, Regiões, Status; o
  servidor aplica a migração 022 ao subir) e pede o commit. Depois, bloco C
  (028 + 029), com `.specify/feature.json` → `specs/028-painel-entregador`.

### 2026-12-04 — 85. 027 testada pelo dono e commitada; bloco B fechado
- O dono testou a 027 no Chrome (Dashboard, Regiões e Status): tudo certo. Ao subir, o servidor
  desta máquina aplicou as migrações 019–026 e restaurou a base ao seed atual.
- Commit da 027 na `dev`, enviado ao GitHub. A `main` não foi tocada.
- **Próximo:** bloco C (028 painel do entregador, 029 chat da entrega), com `.specify/feature.json` →
  `specs/028-painel-entregador`.

### 2026-12-04 — 86. Bloco C: 028 (painel do entregador) em implementação, sem commit
- Pedido do dono: "vamos para frente". `.specify/feature.json` → `specs/028-painel-entregador`.
  Checklist 16/16.
- **Feito (T001–T009 marcadas):**
  - **Servidor**:
    - Migração `023_courier` (`orders.courier_id`, `picked_at`, `trip_started_at`, `assigned_by`;
      tabelas `delivery_marks` e `courier_positions`; motivo `absent` e as decisões `wait_retry` e
      `cancel_refund` na revisão).
    - Seed com a conta `entregador` / `entregador@coffee.dev` / `123456` ("Carlos Lima", papel
      entregador, termos aceitos) e os pedidos `ord_0961` (Bia) e `ord_0962` (Caio) aguardando
      entregador. Base sem o entregador é restaurada ao subir.
    - `server/lib/src/courier/`: `courier_routes.dart` com disponíveis, pegar atômico (limite de 3),
      devolver, iniciar a viagem (com o aviso ao cliente), entregas, histórico, GPS e marcações
      idempotentes pelo `markId`, e `position_guard.dart` (retângulo de Palmas e até 150 km/h).
    - Designar e redesignar pelo ADM em `POST /admin/orders/{id}/courier`, com auditoria
      `courier.assign`; o detalhe do ADM ganhou `assignedCourier`.
    - O mapa do cliente usa o ponto do GPS com menos de 30 s (`courier.source: gps | simulated`).
    - O trajeto do GPS é apagado 24 h depois da conclusão (na varredura das entregas).
    - Contadores reais do entregador na ficha do ADM (026).
    - Mensagem de início do servidor com a conta `entregador`.
  - **"Cliente ausente" (R6 e T016)**: não cancela. A revisão entra com o motivo `absent` (grupo 2), ou
    `divergence` se o cliente já confirmou. Decisões do ADM: `wait_retry`, `confirm_delivery`,
    `cancel_refund` e `refund_all`, com rótulos na fila (DS) e no detalhe da revisão.
  - **Contrato**:
    - Fatia 028 no `openapi.yaml`: 145 operações, tag "Entregador" e resposta `Conflict028`.
    - Bateria "entregador 1.6.0 (028)" com as regras 1–11 e a T016 (8 testes), **verde no servidor e
      no simulador**.
  - **Core**: `mock_courier.dart` (simulador com as mesmas regras), `courier_models.dart`,
    `CourierRepository`, `AdminRepository.assignCourier`, `AdminOrder` com o entregador e o teste
    `courier_repository_test.dart`.
  - **App**:
    - Pacotes `geolocator` e `url_launcher` (exceção 1.7.0) atrás de `LocationSource` e
      `NavigationLauncher` (`lib/app/location/`). No navegador não pede a localização (posição
      simulada).
    - Fila das marcações sem internet em `lib/app/pending_marks.dart` (id UUID e hora do toque).
  - **DS**: `BigActionButton`, `DeliveryCard`, `OutcomeSheet` (teste e Sample App); "Cliente ausente"
    no `ReviewQueueTile`.
- **Falta**:
  1. T010 e T011: cenas `courier_home` (Disponíveis, Minhas entregas, Iniciar viagem, Devolver, selo
     "Posição simulada", GPS a cada 10 s) e `courier_delivery` (mapa simplificado com destino e
     posição, "Abrir no app de navegação", "Cheguei", as três opções com "Confirmar: <opção>?",
     "Tentar de novo").
  2. `PostLoginRouter` mandar o papel entregador ao painel; `courier`, `pendingMarks`,
     `LocationSource` e `NavigationLauncher` no `AppDependencies`.
  3. T012: ligar a fila das marcações às telas e marcar a tarefa.
  4. T013: "Designar entregador" no `admin_order_detail`, escolhendo entre os entregadores da 026.
  5. T014: testes das ViewModels (GPS negado, sem rede, limite, ausente). T016: marcar a tarefa.
  6. T015: docs (API, SIMULACOES com o GPS real e o plano B, README com a conta `entregador` e as
     permissões de Android e iOS, que não ficam no git) e a **Política de Privacidade 3.0** (E-1),
     com o aceite das contas de demonstração no seed. Por último, as suítes.
- **Para continuar**: seguir pela lista "Falta"; depois, o dono testa o painel no navegador (conta
  `entregador` / `123456`) e no celular, e pede o commit. Em seguida vem a 029 (chat da entrega).

### 2026-12-04 — 87. 028 concluída (16/16), sem commit
- Itens da lista "Falta" do ponto 86, todos feitos:
  - Cenas `courier_home` e `courier_delivery`. O mapa da entrega é o **simplificado**, e o caminho de
    verdade fica com "Abrir no app de navegação".
  - `PostLoginRouter` manda o entregador ao painel.
  - Fila das marcações ligada às telas.
  - "Designar entregador" no detalhe do pedido do ADM.
  - Testes das ViewModels: `courier_view_models_test.dart`, com 5 testes.
  - Códigos novos no catálogo de erros do app. Aviso do login: "Contas ADM e de entregador entram só
    com senha."; a mensagem do erro usa o `details.role`.
- **Política de Privacidade 3.0** (E-1): localização do entregador, trajeto apagado em 24 h e chat
  guardado por 6 meses. As contas de demonstração já aceitaram; os testes passaram a usar a 3.0.
- **Ajuste do seed:** os pedidos esperando entregador eram da Bia e do Caio e bloqueavam a exclusão da
  conta Google nos testes. Passaram a ser dos clientes de demonstração Pedro (`u_r4`) e Luana
  (`u_r5`), nos mesmos endereços. O `ord_0962` virou Americano, para não mudar o "mais pedidos", e a
  taxa de entrega é R$ 5,00 com desconto, como no `ord_1001`.
- Docs: API, API_CHANGELOG, SIMULACOES (GPS real e plano B), ARQUITETURA, DESIGN_SYSTEM e README
  (tela, conta `entregador`, permissões de Android e iOS, rotas, histórico). `specs/ONDAS.md`
  atualizado.
- Suítes: servidor 452, core 359, app 301, DS 95, api_contract 23; analisadores limpos. Uma falha
  intermitente no `core` (021-B e 026, uma vez cada) não se repetiu em duas rodadas seguidas.
- **Respondido pelo dono (2026-12-04): os dois itens ficam assim** (anotado no `tasks.md` da 028):
  1. O mapa da entrega no painel é o simplificado, sem as imagens e o trajeto pelas ruas.
  2. A fila das marcações sem internet fica só em memória enquanto o app está aberto.
- **Para continuar**: o dono testa (servidor e app reiniciados; conta `entregador` / `123456`; o ADM
  designa pelo detalhe do pedido), responde os 2 itens e pede o commit. Depois vem a 029 (chat), com
  `.specify/feature.json` → `specs/029-chat-entrega`.

### 2026-12-04 — 88. 028 testada pelo dono e commitada
- O dono testou o painel do entregador e a designação pelo ADM: tudo certo. Commit da 028 na `dev`,
  enviado ao GitHub; a `main` não foi tocada.
- **Próximo:** 029 (chat da entrega), com `.specify/feature.json` → `specs/029-chat-entrega`.

### 2026-12-04 — 89. 029 implementada (11/11), fecha o bloco C, sem commit
- O dono pediu para seguir. `.specify/feature.json` → `specs/029-chat-entrega`; checklist 16/16.
- **Servidor**:
  - Migração `024_chat`: só a tabela `chat_messages`. O estado vem do status do pedido e a guarda de
    6 meses conta de `orders.closed_at`.
  - `server/lib/src/chat/chat_routes.dart`: cliente e entregador da vez leem e enviam, de "Saiu para
    entrega" até a porta. Texto de até 250 caracteres, limpo e tratado como texto; até 10 por minuto;
    o mesmo `clientMessageId` não duplica. Cada mensagem gera o aviso `chat_message` da 020 para o
    outro lado, só com o número do pedido.
  - ADM: `GET /admin/chats` (busca) e `GET /admin/chats/{orderId}` (só leitura, registro `chat.read`;
    o filtro do registro aceita `chat`).
  - A varredura das entregas apaga as conversas encerradas há mais de 6 meses.
- **Contrato**: fatia 029 no `openapi.yaml` (151 operações, tag "Chat"). Bateria "chat 1.6.0 (029)"
  com 5 testes cobrindo as regras 1–9, verde no servidor e no simulador.
- **Core**: `mock_chat.dart`, `chat_models.dart`, `ChatRepository` e o teste do repositório.
- **DS**: `ChatBubble`, `ChatComposer` (contador N/250) e `QuickReplies` (teste e Sample App).
- **App**:
  - Cena `order_chat`, a mesma para o cliente e o entregador: consulta a cada 2 s, "Enviando…",
    "Não enviada" com "Tentar de novo", respostas rápidas, "Conversa encerrada".
  - "Chat com o entregador" no detalhamento (antes "Chat (em breve)") e "Chat com o cliente" na
    entrega do entregador.
  - O aviso `chat_message` abre a conversa; o painel do entregador passou a segurar o
    `NotificationPoller`.
  - ADM: tela **Chats** (uma busca por número, @usuário ou entregador), `admin_chat_detail` e o atalho
    "Ver chat do pedido" na revisão.
  - Códigos novos no catálogo de erros.
- Desvios registrados no `tasks.md` da 029: sem a tabela `chats`; o "Recebi" já encerra o chat (R3 à
  risca); uma busca só na tela Chats.
- Docs: API, API_CHANGELOG, ARQUITETURA, DESIGN_SYSTEM, README; `specs/ONDAS.md` com o bloco C
  concluído.
- Suítes: servidor 457, core 365, app 304, DS 98, api_contract 23; analisadores limpos.
- **Para continuar**: o dono testa o chat (cliente `ana`, entregador `entregador`, ADM `admin`; o
  servidor aplica a migração 024 ao subir) e pede o commit. Depois vem o bloco D, a esteira **009**,
  com `.specify/feature.json` → `specs/009-esteira-testes-fluxos`.

### 2026-12-04 — 90. 029 testada e commitada; onda 7 concluída; esteira vai para a onda 9
- O dono testou o chat: funcionou. Commit da 029 na `dev`, enviado ao GitHub.
- **Decisão do dono**, por causa do tempo curto: a esteira (**009**) sai do fim da onda 7 e ganha uma
  **onda 9** própria, depois da onda 8. Respostas do questionário (as recomendadas):
  - os testes robustos adiados das ondas 3 a 7 vão junto para a onda 9;
  - o teste de sincronia de som (009 FR-006) fica na onda 8, com a 012.
- A **onda 7 fica concluída** com 024–030. Atualizados: `specs/ONDAS.md` (regra 6, tabela,
  checklist, histórico), `CLAUDE.md`, a linha "Onda" da spec 009 e o README. A constitution não cita a
  onda da esteira, então não mudou.
- **Próximo:** onda 8 (012 sons; 013 bônus, opcional), ciclo plan → tasks → analyze, parando para
  aprovação antes do implement.

### 2026-12-04 — 91. Onda 8 planejada (012 e 013), sem implement e sem commit
- Pedido do dono: planejar a onda 8. Plano, pesquisa, modelo, contrato interno, quickstart e tarefas da
  **012** (15 tarefas) e da **013** (8 tarefas, bônus).
- **Decisões do dono no plano da 012:**
  - **D-1**: os sons são **gerados pelo projeto** a partir das receitas da prévia 04 (script Dart em
    `packages/design_system/tool/sounds/`, criação própria, CC0), em vez de baixados de bases
    gratuitas. FR-004 da 012 ajustada.
  - **D-2**: pacote **`audioplayers`** (MIT), só no app, atrás da porta `AppSounds` do Design System.
    **Constitution 2.3.0** (MINOR): exceção no princípio X, e o `flutter_secure_storage` guarda também
    a preferência "Sons do app" (na web, `localStorage`).
- **012**:
  - 70 toques (`tap_<local>_<tipo>`, 7 locais × 10 tipos) e cerca de 22 sons de tela, em WAV.
  - `assets/sounds/manifest.json` com os eventos de cada som, para o teste de sincronia (FR-015 / 009
    FR-006): manifest × `AnimationTimeline`, ±50 ms.
  - `SoundZone(local)` em cada Factory; os botões do DS tocam o seu tipo; "Sons do app" no perfil.
  - Receitas novas para as famílias `adm` e `entregador` e para as telas que a prévia não tem
    (`order_cancelled`, `account_review`, `account_blocked`, `delivery_at_door`, `search_bar_rise`,
    `notification_in`).
- **013**:
  - `AppTransitions` no DS (`push`, `pop`, `tab_fade`, `sheet_up`, `fade_scale`, `product_hero`),
    300 ms, igual ao som (012 FR-014).
  - O builder vai no `pageTransitionsTheme`, e nenhuma tela muda; no iOS fica o Cupertino, para manter
    o gesto de voltar.
  - `Hero` da foto do produto; som `transition` (o "whoosh" da prévia) por um `NavigatorObserver`, com
    um som por ação (corta o toque recente).
  - `AppTransitions.enabled` desliga tudo (FR-009).
- Conferência cruzada: a duração das transições foi alinhada ao som (300 ms); o "um som por ação" da
  012 é feito pela 013.
- **Para continuar**: o dono aprova a implementação (012 → 013); `.specify/feature.json` já aponta
  para `specs/012-sons-interface`. Os planos ainda não foram commitados.


### 2026-12-04 — 92. Onda 8 implementada (012 15/15, 013 8/8), sem commit
- Pedido do dono: "pode iniciar a implementação da onda 8", usando o que já foi escolhido na prévia 04.
- **012 sons**:
  - Gerador em Dart (`packages/design_system/tool/sounds/`) com as receitas da mesa de sons da prévia
    04 (osciladores, ruído filtrado, eco de cafeteria, passa-baixa, compressor). Ele gera 70 toques
    (7 locais × 10 tipos; famílias novas `adm` = colher no pires e `entregador` = grãos mais fortes) e
    24 sons de tela em `packages/design_system/assets/sounds/`, com o `manifest.json` (CC0, créditos em
    `docs/CREDITOS.md`).
  - Porta `AppSounds` no DS (`NoSounds` padrão, `RuledSounds` com 45 ms entre toques e o arquivo
    ausente indo para `catalogo` e depois para o silêncio), `SoundZone` por cena (55 Factories) e
    componentes tocando o seu tipo. O `StateAnimationView` pede o som no mesmo frame da animação, e o
    resultado do pagamento toca a saída.
  - App: `AudioplayersSounds` (exceção 2.3.0) e "Sons do app" no Perfil (cofre no celular,
    `localStorage` na web, ligado por padrão). O aviso da 020 toca `notification_in` e a busca toca
    `search_bar_rise`.
  - Teste de sincronia (009 FR-006): o manifest contra a `AnimationTimeline`, com ±50 ms; um atraso
    proposital faz o teste falhar.
- **013 transições (bônus)**:
  - `AppTransitions` no DS, com avançar e voltar no tema (Cupertino no iOS), `sheet_up` nas
    confirmações, `fade_scale` no `resetTo` e `Hero` da foto do produto (Home e catálogo → Detalhes).
  - `TransitionSoundObserver` com o som `transition` e um som por ação (corta o toque recente). As
    rotas com som próprio ficam `silent:`.
  - Tudo respeita "reduzir movimento" e pode ser desligado (`AppTransitions.enabled`).
- Suítes verdes: servidor 457, core 365, app 309, DS 108, contrato 23.
- Docs: README (seções Sons e Transições, histórico, créditos), `ASSETS.md`, `ARQUITETURA.md`,
  `DESIGN_SYSTEM.md` e `CREDITOS.md`; notas da implementação no `tasks.md` da 012.
- **Para continuar**: o dono testa (sons ligados no celular, "Sons do app" no Perfil, transições) e
  pede o commit (planos e implementação da onda 8 juntos). Depois vem a onda 9 (esteira, 009).

### 2026-12-04 — 93. Botão de ligar removido do acompanhamento do pedido
- Pedido do dono: o botão de ligar no card do entregador (tela de acompanhar pedido) não faz parte do
  escopo. Nenhuma spec nem o README o previam; ele só mostrava "Ligando para…".
- Removidos o botão (`StatusCardFactory.courier` sem `onCall`), o `callCourier` da ViewModel e o uso no
  Sample App. O contato com o entregador continua pelo chat da entrega (029). Suítes do app e do DS
  verdes; sem commit (vai junto com a onda 8).

### 2026-12-04 — 94. README reorganizado e guia de arquitetura e processo
- Pedido do dono: deixar o README o mais profissional possível, com toda a documentação e a linha do
  tempo, e criar na raiz um `.md` que explique a arquitetura, o MVVM, os fluxos e o processo com o
  spec-kit.
- **README** reorganizado sem perder nenhuma decisão:
  - Seções novas: selos, sumário, "Sobre o projeto" (entregas, números e situação das ondas),
    "Processo de desenvolvimento", "Documentação" (índice de todos os documentos) e "Linha do tempo"
    (resumo por fase, com os pontos).
  - O histórico virou **"Histórico de decisões"**, agrupado por onda e do mais novo ao mais antigo,
    com o texto de cada entrada mantido.
  - Corrigidos trechos desatualizados: visão geral (59 cenas, 73 componentes), estrutura de pastas,
    lista de componentes, mapa de navegação (o "Acompanhar pedido" vai ao detalhamento; ADM,
    entregador e chat), versão impressa pelo servidor (1.6.0) e a nota dos testes (onda 9; contagem
    por suíte).
- **`ARQUITETURA_E_PROCESSO.md`** (raiz; o nome evita confundir com o `docs/ARQUITETURA.md`, que
  segue como referência por onda):
  - Camadas e regras de dependência.
  - MVVM nas cenas, com o exemplo completo da cena de Login, e nos componentes do DS.
  - Fluxos: sequência de uma ação, navegação por perfil, compra, sons e transições, e o pipeline do
    servidor.
  - Contrato primeiro e o processo com o spec-kit: peças, ciclo, artefatos, ondas, regras, skills e
    a onda 8 como exemplo.
- Sem commit (vai junto com a onda 8, quando o dono aprovar).

### 2026-12-04 — 95. Som no navegador do iPhone e cuidado com o desempenho
- Teste do dono num iPhone (Chrome, que usa o WebKit): algumas travadas e nenhum som. Causa do som: o
  `audioplayers` da web começa o áudio em etapas assíncronas, fora do toque, e o iOS bloqueia.
- O dono escolheu corrigir **só o som** (sem o medidor de quadros proposto) e pediu cuidado com o
  **desempenho em aparelhos intermediários**.
- Feito: `WebAudioSounds` na web (Web Audio sem pacote, liberado no primeiro toque). Nada é carregado
  na abertura; depois do primeiro toque e só com "Sons do app" ligado, os arquivos são decodificados
  um por vez, com uma pausa de 40 ms entre eles, toques primeiro, e o som pedido antes de ficar pronto
  sobe na fila. O app instalado segue com o `audioplayers`. Analyze limpo, app 309 testes verdes;
  versão web recompilada. Sem commit.
- Observação: no iPhone, a chave do silencioso cala o som da web (FR-008).

### 2026-12-06 — 96. Onda 8 na `main`; onda 9 planejada (009), sem implement e sem commit
- A onda 8 e os pontos 93 a 95 foram commitados (`4d9354a`) e levados à `main` pelo PR #3
  (`229dbb7`), mesclado pelo dono.
- Pedido do dono: planejar a onda 9 pelo `specs/ONDAS.md`. O plano da 009 (escrito para o fim da onda
  7) foi refeito: `plan.md`, `research.md` (R1–R10), `quickstart.md` e `tasks.md` (**27 tarefas**).
  Sem rota nova e sem mudança de dados.
- Esteira: `tool/esteira.ps1`/`.sh`, banco próprio `coffee_esteira`, chave de reset gerada por rodada
  (o `server/.env` nunca é lido pelo script), 10 etapas, relatório com "Fluxo X, passo Y", GitHub
  Actions com `postgres:18`.
- Textos maliciosos e acesso negado **lidos do `openapi.yaml`**: campo ou rota nova sem regra faz o
  teste falhar. Ponta a ponta em `test/e2e/` do app, em sete grupos.
- Triagem dos testes adiados das ondas 3 a 7: os robustos viram as tarefas T008 a T014; os já
  entregues por outras ondas (chat, GPS, sons, ADM...) só são conferidos e fechados (T003).
- **Respostas do dono (todas as recomendadas)**: A-1 prazos longos sem `TEST_CLOCK` (datas recuadas
  no banco de teste); A-2 mapa e CEP reais só à mão; A-3 QR do Pix sem pacote decodificador; A-4 as
  10 execuções do SC-003 por `-Repetir 10` e um workflow manual. Falta só aprovar o implement.
- Ajustes: premissa da spec 009 (onda 9), checklist do `ONDAS.md` (onda 8 concluída, onda 9
  planejada), `.specify/feature.json` → `specs/009-esteira-testes-fluxos`.

### 2026-12-06 — 97. Onda 10: spec 032 (desempenho e review de código)
- Pedido do dono, antes do implement da onda 9: uma onda a mais para **testes de desempenho e review
  de código**. Respostas do dono:
  - **Onda 10**, depois da esteira, para que as correções passem por ela;
  - **uma spec só** (o dono corrigiu a escolha de duas specs logo depois);
  - medir **servidor** (tempo e carga), **app** (fluidez em aparelhos intermediários), **web**
    (abertura e tamanho), **banco** (consultas lentas e índices), **vários navegadores** (Chrome, Edge,
    Firefox, Safari do iPhone) e **mais de um usuário ao mesmo tempo**;
  - review por pacote: **relatório primeiro**, o dono aprova o que corrigir, cada correção com teste.
- `/speckit-specify` criou a **032 — Testes de desempenho e review de código**
  (`specs/032-desempenho-review`): 6 histórias, FR-001 a FR-012, metas SC-001 a SC-007 (50 pessoas ao
  mesmo tempo, leituras < 0,5 s e gravações < 1 s nos 95%; 0 inconsistências; 1 quadro atrasado em
  100; web < 5 s na 1ª abertura e < 2 s depois; consultas < 100 ms com 10× o volume). Meta não atingida
  vira achado, não bloqueia a onda. Safari do iPhone à mão; o resto automatizado. Checklist 16/16.
- Atualizados: `specs/ONDAS.md` (tabela, checklist e encaixe), `CLAUDE.md` e README (10 ondas, 32
  specs, histórico). `.specify/feature.json` → `specs/032-desempenho-review`.
- **Próximo**: implementar a onda 9 (aprovação pendente); o plano da 032 só depois dela.

### 2026-12-06 — 98. Onda 9 implementada (009, 26 de 27), sem commit
- Pedido do dono: "vamos implementar a onda 9". `/speckit-implement` na 009.
- **Esteira**: `tool/esteira.ps1` e `tool/esteira.sh` (etapas analise, design_system, core,
  api_contract, servidor, maliciosos, acesso, contrato_http, app, e2e; manual `servico-real`),
  banco `coffee_esteira`, porta livre, chave de reset nova por rodada, relatório em
  `build/esteira/` (`relatorio.md` e `.json`, com "Fluxo X, passo Y"). Variáveis documentadas em
  `docs/SIMULACOES.md`. Workflow `.github/workflows/esteira.yml` (push na `dev`, PR para a `main`,
  manual com repetições; Postgres 18 descartável; relatório como artefato e no resumo).
- **Ponta a ponta** (`test/e2e/`): 50 fluxos (catálogo, compra, pedido, perfil, ADM e entregador,
  inter telas), com os repositórios reais do app contra o servidor de teste.
- **Portões lidos do `openapi.yaml`**: textos maliciosos em todos os 187 campos de texto
  (`server/test/support/field_rules.dart`: recusa, guarda literal, busca, neutraliza) e acesso negado
  em todas as rotas (`access_matrix.dart`: sem login, papel errado, conta em análise ou bloqueada,
  dado de outro cliente). Campo ou rota sem regra faz a esteira falhar.
- **Testes robustos**: idempotência (100 reenvios), corridas do Pix e dos cupons, preço igual em
  detalhe, carrinho e pedido, concorrência no pedido, prazos longos recuando datas no banco (A-1),
  QR do Pix pelo CRC e pelos quadrados de posição (A-3). Os **25 testes adiados** das ondas 3 a 7
  foram marcados como feitos nas specs de origem.
- **Defeitos achados e corrigidos**: (1) deadlock ao consumir cupons em pedidos simultâneos
  (`CouponService.consume`, ordem das travas); (2) `500` em "Gerar novo Pix" repetido ao mesmo tempo
  (`PixService.lockLatest` agora confere se a cobrança travada ainda é a mais nova); (3) `500` com
  caractere de controle na busca de usuários do ADM (agora `400`); (4) app: o campo da busca ganhava
  o foco no início da subida da barra, e não no fim (a primeira montagem da rota é fora da tela);
  (5) achado no `-Repetir 10`: o reset da demonstração às vezes dava `500` (deadlock 40P01 entre o
  `TRUNCATE` e a emissão das notas do seed, que roda sozinha logo depois); agora tenta de novo
  (`SeedBase.reset`, teste `demo_reset_race_test.dart`). Também afeta o botão de restaurar do ADM.
  Também: a bateria por HTTP usava a própria Ana como "outro cliente" (agora Davi); e dois defeitos
  do próprio script da esteira (redirecionamento no `cmd` e nome de log repetido).
- Aceito por projeto, documentado nas regras dos campos: código de cupom normalizado, extras
  desconhecidos ignorados, "esqueci a senha" sempre `202`, `../../etc/passwd` no endereço é texto.
- "Sessão vencida" de ponta a ponta: pela troca de senha em outro aparelho; o caso das 24 h fica nos
  testes do servidor e do simulador.
- **Falta**: T025, conferir o workflow no GitHub (exige push, pede o OK do dono). Nada commitado.

## Decisões vigentes

| Tema | Decisão |
|---|---|
| Fonte de verdade | README.md; divergência ou dúvida importante → perguntar |
| Branches | Trabalho na `dev`; para a `main` só por PR, e o merge é do usuário |
| Repositórios | Coffee-Shop-Implementado = app completo; Designer-Systen-… = cópia só do DS |
| Backend | Servidor mock separado em `server/`, Dart (shelf) + Postgres ~~(Docker Compose)~~ → **local, instalado ou portátil sem administrador**; Docker só sugestão (constitution 1.7.1, ponto 45) |
| Ordem de implementação | `specs/ONDAS.md` (8 ondas); a numeração é só a ordem de escrita (ponto 43) |
| Implement | Só com aprovação explícita do usuário; parar e avisar em bloqueio de permissão (ponto 44) |
| Avisos do analyzer | `deprecated_member_use` silenciado no `analysis_options.yaml` (decisão do dono, ponto 50) |
| Inter telas | `lib/app/inter_screens/`: catálogo com todo código do contrato, uma tela por vez pela prioridade; sessão expirada mantém o carrinho (ponto 50); loading 300/600 ms, menos o envio do pedido: na hora e no mínimo 1,2 s (ponto 52) |
| Mock em memória | `MockApiClient` só para testes |
| Testes nas ondas | Só os que mostram que o app não quebrou; ponta a ponta e robustos na onda 7 (pedido do dono, ponto 60) |
| Histórico de buscas | Só no aparelho, `flutter_secure_storage` (D-A, ponto 60); memória na web |
| Contrato | Primeiro o contrato; evidente no README; detalhe em `docs/API.md`; ~~OpenAPI a confirmar~~ → **OpenAPI 3.0.3**, ~~versão 1.0.0~~ → ~~1.1.0 (onda 2, ponto 58)~~ → ~~1.2.0 (onda 3, ponto 60)~~ → ~~1.3.0 (onda 4, ponto 65)~~ → **1.4.0** (onda 5, ponto 68), em `packages/api_contract`, prefixo `/v1`, dinheiro em reais com 2 casas (ponto 46) |
| Login | E-mail **ou** nome de usuário; bloqueio após 5 erros por 15 min (`429 account_locked`), somando e-mail e usuário da mesma conta, exista a conta ou não; limite por IP (login 20/15 min, recuperação 10/15 min, cadastro 10/h, `429 too_many_attempts`); sessão de 24 h; hash; conta lembrada no aparelho com boas-vindas (pontos 48, 57 e 58) |
| Pedido | `POST /orders` idempotente por `Idempotency-Key` (ponto 48) |
| Tempo limite | ~~15 s~~ → **10 s** para virar "fora do ar" (ponto 47) |
| Sem internet × fora do ar | Pelo tipo de falha, sem pacote; volta da rede por `GET /health` ~~a cada 3 s~~ → 3, 6, 12 e 15 s com ±20 % e evento `online` (pontos 46 e 48) |
| Google/Apple | Simulado com botão; ponto de extensão pronto no servidor |
| Confirmação de e-mail | Valida o formato e aprova sempre (documentado em `docs/SIMULACOES.md`) |
| Foto de perfil | Galeria/câmera, opcional; exceção ao princípio X a justificar no plano |
| Pagamento | ~~Pix, crédito, débito, dinheiro~~ → **Pix, crédito e débito**, sempre no app (sem dinheiro); pendente → aprovado/recusado → estornado; idempotência. **Obs:** alterado nos pontos 40 e 41 |
| Detalhamento do pedido | Tela própria (016): 5 barras (3 na retirada), lista de produtos, "Acompanhar pedido" → mapa, "Chat (em breve)" desativado, motinha + buzininha na porta |
| Confirmação de entrega | Dupla (cliente "Recebi meu café" + entregador); divergência → validação humana; prazos de 1 h; ausente/não atendeu/recusado → cancelado com estorno (016) |
| Cancelamento pelo cliente | Até antes de sair (entrega) ou de ficar pronto (retirada); reembolso só dos produtos: 100% antes do preparo, 90% depois; taxa de entrega não volta (017) |
| Cenários de pagamento | Produtos "sempre aprova", "sempre recusa" e "sempre estorna" (este último no plano da 007, ponto 62); demais com 80% de aprovação |
| Carrinho | **No servidor, por conta** (`/me/cart`); o `CartStore` do app é espelho (decisão do dono, ponto 62) |
| Cartão no pedido | Só o cartão salvo + código de segurança (nunca guardado); "Adicionar cartão" cadastra um cartão de demonstração (011-A); 20 s só no envio do pedido com cartão (pontos 64 e 65) |
| Sacola | Aba Sacola = pedido completo; ícone da sacola no topo (Home inclusa) = painel lateral (ponto 64) |
| Cupons | Um por pedido; folha com o campo + "Seus cupons"; `LEVE2` = 50% no Caffe Mocha e no Flat White; desconto só nos produtos, total nunca abaixo de R$ 1,00; reservado no pedido e consumido na aprovação (pontos 64 e 65) |
| Esteira (009) | ~~No fim da onda 7 (ponto 64)~~ → **onda 9** própria, com os testes robustos adiados; o teste de sincronia de som fica na onda 8 (ponto 90) |
| Notificações | Criadas pelo servidor nos eventos do pedido; aba "Notificações" da barra inferior com o contador ("9+") abre a lista, sem sino em cima (020 A-1, ponto 68); consulta a cada 5 s; aviso curto no topo fora da Home |
| PDF do comprovante e da nota | Gerador próprio no servidor (`simple_pdf.dart`): o pacote `pdf` conflita com o `qr` (ponto 68) |
| Erro de validação | Sempre `400 validation_error` (o `422 validation_failed` dos rascunhos da 019 e da 020 foi corrigido, ponto 68) |
| QR do Pix | Pacote `qr` só no servidor; o app desenha a matriz (constitution 2.2.0, ponto 62) |
| Moeda | Real (R$), obrigatório |
| Dados de demonstração | Palmas-TO; loja na Praça dos Girassóis |
| Endereço do cliente | Formulário da 014 (CEP, quadra, lote) + pino no mapa; obrigatório no 1º login e para finalizar; aceita o município de Palmas inteiro (Taquaralto incluso); CEP validado por serviço gratuito real no servidor, com plano B |
| Tamanhos | P/M/G na tela (códigos S/M/L na API), cada um com ml e preço |
| Grão | Nome, origem, saco de grão; amargor, doçura, acidez e corpo de 0 a 5 em grãos claro → escuro |
| Avaliações | ~~Qualquer cliente avalia qualquer café~~ → **só quem comprou** (019, 2026-12-02); uma por café, editável, comentário até 250 caracteres |
| Popup do dia | Aleatório, ~~50%~~ → **25%** (chance vinda do servidor, `RECOMMENDATION_CHANCE`; o app sorteia), baseado nos pedidos ou no mais consumido (plano da 006, 2026-12-03) |
| Avaliações na vitrine | Média e total **calculados** das avaliações gravadas (seed com 3 a 6 por café, de clientes de demonstração que compraram); o "Avaliar" só entra com a 019, na onda 5 (plano da 006, 2026-12-03) |
| Carrinho lateral | Em todas as telas de compra, menos no mapa (e durante a animação da porta, 016) |
| Mapa | ~~Desenhado no app, sem pacote~~ → serviço de mapa **real e gratuito** consultado pelo servidor, trajeto pelas ruas, base na Praça dos Girassóis; o desenhado vira plano B (008, 2026-12-02) |
| Dependências | Só de animação (exceções: foto de perfil, áudio, mapa gratuito 1.2.0, salvar arquivos 1.4.0, GPS e navegação do entregador 1.7.0, `http` 1.7.1, `image_picker` e `flutter_secure_storage` 2.1.0/2.1.1; no servidor, `qr` 2.2.0; na onda 5, `flutter_map` e `latlong2` (008), `share_plus` (018) e `characters` no servidor e no `core` (019), ponto 68) |
| Segurança e acesso | Todo texto de fora é não confiável (1.5.0); papéis cliente/adm/entregador conferidos no servidor (1.6.0/1.7.0) |
| Animações | Separadas e identificadas (`docs/ASSETS.md`); Flutter puro (`CustomPainter`), id + linha do tempo + registro para trocar (ponto 50) |
| Resultado do pagamento | Tela inteira (celular = xícara): café + "certo" em latte art, ou fumaça vermelha + X; dois botões; saída contínua (o líquido passa) |
| Sons | Macios, timbre de café real e eco curto; toques `tap_<local>_<tipo>` (5 locais × 10 tipos), spec 012 |
| Texto do fora do ar | "Nosso servidor não responde" / "Servidor indisponível"; nunca "desligado" (004 FR-015) |
| Prévia visual vigente | `visual-nao-implementado-04` (constitution **2.0.0**, ponto 53), agora **padrão do projeto** (visual, animações e sons) acima do Figma; o DS fica no git; a prévia decide como fica, as specs o que acontece (`ONDAS.md` regra 8, ponto 51) |
| Onda 7, ordem dos blocos | A (024 + 030 sem a parte do ADM), B (025 + 026 + 027 + a T007 da 030), C (028 + 029), D (009); teste do dono ao fim de cada bloco (ponto 75) |
| Conta ADM | Só com senha, nunca lembrada; `403 forbidden` nas rotas de ADM volta ao login; `/demo/*` só com a sessão de ADM (ponto 75) |
| Gateway de pagamento | Resultado do cartão e do Pix pelo bloco de confirmação simulado (`gateway_confirmation.dart`, endpoint fictício, só sorteia); cafés de cenário antes dele; documentado no contrato, não direto no README (ponto 76) |
| Forçar inter tela | ~~Mostrada só no app do ADM~~ → o ADM envia, aparece para todos os clientes e entregadores, nunca para o ADM (`POST /demo/inter-screens`, ponto 76) |
| Início do Painel de ADM | Compacto: largura máxima de 480, índices 2 x 2 baixos e menu abaixo (ponto 76) |
| CORS do servidor | `localhost`, `127.0.0.1` e a rede local (10.x, 172.16–31.x, 192.168.x), para o celular via link (ponto 51) |

## Specs

A numeração é a ordem em que foram escritas; a **ordem de implementação** está em
`specs/ONDAS.md` (ponto 43).

| # | Pasta | Feature |
|---|---|---|
| 001 | `specs/001-contrato-api` | Contrato da API evidente e único |
| 002 | `specs/002-servidor-mock-postgres` | Servidor mock separado com banco + aviso de fora do ar |
| 003 | `specs/003-telas-estado-animacoes` | Telas de estado e animações substituíveis (o **visual**) |
| 004 | `specs/004-inter-telas-loading-erros` | Inter telas: loading (café fumegante) e catálogo de erros previstos (**onde e quando**) |
| 005 | `specs/005-autenticacao-contas` | Login, cadastro, Google/Apple, foto, segurança |
| 006 | `specs/006-catalogo-detalhes-produto` | Home, grão e índices, ml, avaliações, favoritos, indicação do dia |
| 007 | `specs/007-carrinho-pagamento` | Carrinho lateral e completo, pagamento simulado com estorno |
| 008 | `specs/008-mapa-entrega` | Mapa real gratuito com trajetos pelas ruas de Palmas (plano B: mapa simulado) |
| 009 | `specs/009-esteira-testes-fluxos` | Esteira de testes dos fluxos (planejada para depois) |
| 010 | `specs/010-tela-usuario` | Tela de usuário: foto dentro de uma caneca, dados editáveis e histórico de compras |
| 011 | `specs/011-cadastro-cartoes` | Cadastro de cartões só de demonstração (sem confirmar), pelo pagamento e por "Meus cartões" |
| 012 | `specs/012-sons-interface` | Sons das telas de animação (tema café) e dos botões, com créditos das bases gratuitas |
| 013 | `specs/013-transicoes-telas` | Transições entre telas com som (**bônus, opcional**) |
| 014 | `specs/014-cadastro-endereco` | Cadastro de endereço (CEP, quadra, lote + pino), obrigatório no 1º login e para finalizar; só Palmas-TO; feito junto da 005/007/008/010 |
| 015 | `specs/015-tela-pix` | Tela do Pix: QR Code, código copia e cola com botão de copiar, prazo de 10 min, vai sozinha ao resultado; simulado; feita junto da 007 |
| 016 | `specs/016-detalhe-pedido` | Detalhamento do pedido: 5 barras, produtos, motinha na porta, confirmação dupla da entrega; feita junto da 007 e da 008 |
| 017 | `specs/017-cancelar-pedido` | Cancelar pedido antes de sair, com reembolso só dos produtos (10% após o preparo); feita junto da 016 |
| 018 | `specs/018-comprovante-nota-fiscal` | Comprovante do pedido e NFC-e simulada |
| 019 | `specs/019-avaliacao-pedido` | Avaliação do pedido e dos cafés |
| 020 | `specs/020-notificacoes` | Notificações no app (aba "Notificações" da barra inferior, 020 A-1) |
| 021 | `specs/021-termos-privacidade` | Termos de uso, privacidade (LGPD) e créditos |
| 022 | `specs/022-promocoes-cupons` | Promoções e cupons de desconto |
| 023 | `specs/023-personalizar-bebida` | Personalizar a bebida (açúcar, leite, adicionais, observação) |
| 024 | `specs/024-adm-base` | Painel de ADM: acesso, início e auditoria |
| 025 | `specs/025-adm-operacao` | Painel de ADM: cardápio, promoções, taxas e revisões |
| 026 | `specs/026-adm-pessoas` | Painel de ADM: usuários e avaliações |
| 027 | `specs/027-adm-monitoramento` | Painel de ADM: status do servidor e dashboard |
| 028 | `specs/028-painel-entregador` | Painel do entregador (só no celular, GPS real) |
| 029 | `specs/029-chat-entrega` | Chat entre cliente e entregador (ADM só lê) |
| 030 | `specs/030-telas-conta-analise-bloqueio` | Inter telas de perfil em análise e bloqueado |
| 031 | `specs/031-busca-catalogo` | Busca de produtos (barra subindo) e catálogo filtrado por categoria; onda 3 |
| 032 | `specs/032-desempenho-review` | Testes de desempenho (servidor, app, web, banco, navegadores, vários usuários) e review de código com aprovação do dono; onda 10 |



## Estado atual (em 2026-12-06)

- **Onda 9 implementada** (ponto 98): esteira 009, 26 de 27 tarefas (`-Repetir 10`: 10 de 10 rodadas passaram, 125 min); falta conferir no GitHub (T025). Sem commit. Ondas 1 a 8 concluídas e na `main`. Próxima: onda 10 (032).

- **Onda 7, bloco A implementado** (ponto 75): 024 completa e 030 sem a T007 (fica para o bloco B); contrato 1.6.0; commitado e enviado (`528800c`, ponto 77), junto com o gateway, as inter telas forçadas e o painel compacto (ponto 76).
- **Bloco B concluído:** 025 (pontos 79 e 80) e 026 com a T007 da 030 (ponto 82) testadas e commitadas (ponto 83); **027 implementada** (ponto 84), testada e commitada (ponto 85). **Bloco C em andamento**: 028 concluída, testada e commitada (pontos 86 a 88); **029** testada e commitada (pontos 89 e 90). **Onda 7 concluída**; a esteira (009) foi para a onda 9 (ponto 90). Onda 8 planejada (ponto 91) e **implementada** (ponto 92), aguardando o teste do dono e o commit.
- Feature ativa: `specs/013-transicoes-telas` (onda 8 implementada; a próxima é a onda 9, esteira 009).

- Branch de trabalho: `dev`. ~~PR `dev` → `main` pendente~~ → PR #1 mesclado (`5a2b5b3`).
- Máquinas: `C:\Users\07115605106\project\meu-app` (ponto 58) e `C:\Users\joaov\Downloads\projecto`
  (ponto 64), com Flutter, PostgreSQL e specify-cli em `%USERPROFILE%\tools`.
- Feature ativa: `specs/010-tela-usuario` (onda 6 implementada; a próxima é a onda 7) (`.specify/feature.json`, fora do git).
- **Onda 7 planejada** (ponto 73): 024–030 e 009, contrato 1.6.0; respostas dadas, aguardando a aprovação.
- **Onda 6 implementada** (ponto 71): 010, 011-B, 014-C, 021-B, 022-B, contrato 1.5.0; testada pelo dono, commitada e enviada (ponto 72).
- **Onda 5 implementada** (ponto 68): 008, 014-B, 016, 017, 018, 019 e 020, contrato 1.4.0; commitada (`7c92ca8`, ponto 70) e enviada (ponto 72).
- **Onda 4 implementada** (ponto 65), testada no celular pelo dono e corrigida (ponto 66);
  commitada na `dev`.
- **Onda 3 implementada** (ponto 60) e commitada (`109bff8`, `33530ff`, enviados).
- **Onda 2 implementada** (pontos 57 e 58) e commitada (`f432596`).
- **Onda 1 implementada** (ponto 50) e ajustada ao padrão da prévia 04 (pontos 51 e 52),
  commitada e enviada na `dev` (`8b543fd`): 001 33/33, 002 41/42 (T042 aguarda a conferência na tela), 003 28/28,
  004 21/22 (T022 aguarda a conferência na tela).
- Prévia 04 registrada como padrão (constitution 2.0.0, ponto 53).
- Perguntas do ponto 50 em aberto: texto da senha errada e `.gitignore` das pastas de plataforma.

## Próximos passos

1. O dono confere na tela os cenários pendentes (002, 003 e 004) e responde as duas perguntas.
2. Levar o design da prévia 04 para o repositório do Design System (demanda do ponto 51).
3. PR `dev` → `main`, se o dono pedir.
4. ~~Onda 2: ciclo plan → tasks → analyze → aprovação → implement~~ → ~~terminar a onda 2 pela
   lista "Falta" do ponto 57~~ → feito (ponto 58). Falta: o dono conferir a onda 2 na tela,
   decidir a chave da bateria por HTTP e pedir o commit na `dev`.
5. ~~Onda 3 (006 e 031): ciclo plan → tasks → analyze → aprovação → implement~~ → feito (ponto
   60). Falta: o dono conferir na tela e pedir o commit; confirmar se a esteira (009) vai para a
   onda 7.
6. ~~Onda 4: plan → tasks → analyze~~ → feito (ponto 62) → ~~implement~~ → feito (ponto 65).
   Commitada (ponto 66).
7. Onda 5: ~~plan → tasks → analyze~~ → feito (ponto 67) → ~~implement~~ → feito (ponto 68).
   Conferida pelo dono, corrigida (ponto 69) e commitada (`7c92ca8`, ponto 70).
8. Onda 6 (perfil: 010, 011-B, 014-C, 021-B, 022-B): ~~plan → tasks → analyze~~ → feito (ponto 69) → ~~implement~~ → feito (ponto 71). Testada, commitada e enviada (ponto 72).
9. Onda 7 (ADM e entregador: 024–030, esteira 009 no fim): ~~plan → tasks → analyze~~ → feito (ponto 73). Respostas dadas (ponto 73), planos enviados (ponto 74). ~~Falta: aprovação; depois implement pelo bloco A (024 + 030)~~ → bloco A feito (ponto 75). Falta: o dono testar o bloco A (com os ajustes do ponto 76), responder os desvios e as perguntas do ponto 76 e pedir o commit; depois os blocos B, C e D.
10. **No final do projeto** (depois da onda 8): GIFs das animações no README (ponto 59).
