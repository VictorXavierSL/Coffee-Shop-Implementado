# Feature Specification: Sons das Telas de Animação e dos Botões

**Feature Branch**: `012-sons-interface` (sem branch git; diretório `specs/012-sons-interface`)

**Created**: 2026-11-27

**Status**: Draft

**Onda**: 8 — ver [ONDAS.md](../ONDAS.md)

**Padrão visual**: prévia 04, grupo 0 (mesa de sons) e os sons das telas de animação — ver [ONDAS.md](../ONDAS.md), regra 8

**Input**: User description: "Cada tela de animação deve ter um som, de uma base gratuita
(colocando os créditos no repositório), e cada botão deve ter um som baixo e cativante. Os sons
devem seguir o tema de café (menos os botões e o fora do ar, que terá um som de energia caindo
para a tela e da caneca caindo). Para a tela de 'algo deu errado', colocar uma animação da xícara
caindo e derramando o café."

> **Ordem de implementação:** vem depois de todas (001 → 011 → **012**). Os sons são acrescentados
> sobre as telas e animações prontas da 003 e sobre os botões do Design System.
>
> **Mudança visual na 003:** a animação de "algo deu errado" (`coffee_spilled`) passa a ser a
> **xícara caindo e derramando o café**. O visual continua definido na 003 (registrado lá); esta
> spec define o som que acompanha cada animação.

## Clarifications

### Session 2026-12-02

- Q: Os sons da prévia 03 ficaram secos. Como devem soar? → A: **Macios**, com timbre de **café
  real** (porcelana, colher, gota, grãos, madeira do balcão) e um eco curto de cafeteria. Vale
  para os botões **e** para as telas de animação.
- Q: Os botões têm um som só? → A: Não. Os sons se dividem por **local e por tipo de botão**:
  cada local do app tem uma família de timbre, e cada tipo de botão tem a sua variação dentro da
  família (FR-012).
- Q: Qual a ordem do som do fora do ar? → A: Primeiro a **xícara caindo** do letreiro; depois o
  **letreiro dando choque** (estalos e zumbido elétrico, junto com a piscada da luz). Substitui o
  "energia desligando e, em seguida, a caneca caindo".
- Q: Como soa a volta da internet? → A: Um **"plin" para cada arco** do Wi-Fi que volta (três
  "plins" subindo, um por etapa do sinal chegando) e, quando a conexão volta, um **"plin" maior**.
  O chiado de vapor continua só na perda do sinal, enquanto os arcos somem.
- Q: Som e animação precisam estar sincronizados? → A: Sim, **obrigatório**, e com **teste**.
  Cada animação com som tem uma linha do tempo de marcos (FR-014), e um teste automatizado
  confere que cada som acontece no marco da animação (FR-015). Para isso, as telas de estado
  tocam a animação **uma vez** e param no quadro final (só o loading fica em loop).
- Q: E o "tentar novamente" das telas de erro? → A: Tem animação e som próprios, também
  sincronizados: recuperação (letreiro ligando, café voltando para a xícara, copo enchendo) e,
  quando ela termina, o café passa pela tela; ou a falha, sem trocar de cena (003 e 004 FR-014).

### Session 2026-12-04 (`/speckit-plan`, onda 8)

- Q: De onde vêm os arquivos de som? → A: **Gerados pelo projeto** a partir das receitas da prévia
  04 (padrão do som desde a constitution 2.0.0), não baixados de bases gratuitas. FR-004 ajustada.
- Q: Qual pacote de áudio (FR-011)? → A: **`audioplayers`** (MIT), só no app, atrás da porta
  `AppSounds` do Design System (constitution 2.3.0).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Cada tela de animação tem o seu som (Priority: P1)

Quando uma tela de animação aparece, um som curto acompanha o que acontece na tela: café sendo
servido, xícara caindo, fumaça subindo. Os sons seguem o tema de café, exceto o do fora do ar.

**Why this priority**: é o pedido principal e dá identidade às telas de estado.

**Independent Test**: provocar cada tela de animação (com os cenários de demonstração da 007 e o
servidor parado) e ouvir o som certo, sincronizado com a animação.

**Acceptance Scenarios**:

1. **Given** cada tela de animação da tabela de sons (FR-002), **When** ela aparece, **Then** toca
   o som indicado, começando junto com a animação, e cada parte do som cai no seu marco da
   linha do tempo (FR-014), com no máximo 50 ms de diferença.
2. **Given** o fora do ar, **When** a tela aparece, **Then** toca o som da xícara caindo do
   letreiro e, em seguida, o do letreiro dando choque, junto com a piscada da luz.
3. **Given** o erro inesperado, **When** a tela aparece, **Then** a xícara cai e derrama o café, e
   os sons de queda e de líquido derramando acompanham a animação.
4. **Given** a animação de loading (café fumegante) em espera longa, **When** o som termina,
   **Then** ele não fica repetindo durante toda a espera.

---

### User Story 2 - Botões com som macio, por local e por tipo (Priority: P2)

Cada toque em um botão produz um som curto, baixo e macio, que confirma o toque sem chamar
atenção demais. O cliente reconhece **onde está** pelo timbre (porcelana no catálogo, gota no
carrinho…) e **o que fez** pela variação (confirmar, voltar, adicionar, remover…).

**Why this priority**: dá retorno ao toque; o app funciona sem isso.

**Independent Test**: tocar em cada tipo de botão (FR-012) em pelo menos dois locais diferentes
e conferir que o timbre muda com o local e a variação muda com o tipo, sempre em volume menor
que o das telas de animação.

**Acceptance Scenarios**:

1. **Given** qualquer botão ativo, **When** o cliente toca nele, **Then** ouve o som do seu tipo,
   na família do local, uma vez por toque.
2. **Given** o mesmo tipo de botão (ex.: primário) no catálogo e no carrinho, **When** o cliente
   toca em cada um, **Then** os dois têm a mesma variação (ex.: duas notas subindo) com timbres
   diferentes (porcelana × gota).
3. **Given** o "+" e o "−" da quantidade, **When** o cliente toca em cada um, **Then** o "+" sobe
   e o "−" desce.
4. **Given** um botão desativado, **When** o cliente toca nele, **Then** nenhum som toca.
5. **Given** toques rápidos seguidos, **When** eles acontecem, **Then** os sons não se acumulam
   nem ficam altos.

---

### User Story 3 - Controlar ou silenciar os sons (Priority: P2)

O cliente desliga os sons no perfil, e o app respeita o modo silencioso do aparelho.

**Why this priority**: som inesperado incomoda; o controle precisa existir desde o início.

**Independent Test**: desligar os sons no perfil, reabrir o app e conferir que nenhuma tela toca
som; com o aparelho no silencioso, conferir o mesmo.

**Acceptance Scenarios**:

1. **Given** a opção "Sons do app" desligada, **When** qualquer animação ou botão é usado,
   **Then** nada toca, e a escolha continua valendo depois de reabrir o app.
2. **Given** o aparelho no modo silencioso, **When** o app está aberto, **Then** nenhum som toca.
3. **Given** uma música ou outro áudio tocando no aparelho, **When** um som do app toca, **Then**
   o outro áudio não é interrompido.

---

### User Story 4 - Créditos e troca dos sons (Priority: P3)

Quem abre o repositório encontra os créditos de cada som (autor, base, licença e link) e
consegue trocar um som só substituindo o arquivo, sem mexer nas telas.

**Why this priority**: os créditos são exigidos pelas licenças das bases gratuitas.

**Independent Test**: conferir que todo arquivo de som tem crédito em `docs/CREDITOS.md` e trocar
um som seguindo `docs/ASSETS.md`.

**Acceptance Scenarios**:

1. **Given** os arquivos de som do app, **When** a pessoa abre `docs/CREDITOS.md`, **Then** cada
   um tem autor, base de origem, licença e link.
2. **Given** um som novo com o mesmo identificador, **When** ele substitui o antigo, **Then** o app
   passa a tocar o novo em todas as telas que o usam.

### Edge Cases

- Arquivo de som ausente ou corrompido: a animação continua normalmente, sem som e sem erro.
- Duas telas de animação seguidas (ex.: loading → resultado do pagamento): o som anterior para
  antes do próximo começar.
- O app vai para segundo plano: os sons param.
- Com "reduzir movimento" ativado, as telas mostram a imagem estática (003) e tocam só o som
  final, curto.
- O cliente toca em um botão que leva a uma tela de animação: o som do botão toca e logo depois
  o da animação, sem sobrepor alto.
- Telas abertas por mais de um caminho (ex.: cadastro de cartão, pelo pagamento ou pelo perfil)
  e as inter telas da 004 usam a família do **local de onde foram abertas**.
- Com a 013 implementada, um botão que troca de tela toca só o som de transição, e não o de toque
  (um som por ação, 013 US3). Sem a 013, ele toca o som de toque do seu tipo (ex.: `voltar`, `aba`).
- Falta o arquivo de uma combinação local × tipo: toca o mesmo tipo na família padrão
  (`catalogo`); se esse também faltar, fica em silêncio (FR-009).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Toda tela de animação da spec 003 MUST ter um som próprio, sincronizado com a
  animação, com duração de no máximo 3 segundos e sem repetição contínua.
- **FR-002**: Os sons MUST seguir esta tabela; os identificadores seguem os das animações (003):

  | Tela (animação) | Som | Tema de café |
  |---|---|---|
  | Loading / login (`coffee_steaming`) | Café sendo servido na xícara, suave | Sim |
  | Erro inesperado (`coffee_spilled`) | Xícara caindo, batida e café derramando | Sim |
  | Não encontrado / indisponível (`cup_empty`) | Colher batendo numa xícara vazia | Sim |
  | Fora do ar (`server_down`) | A xícara caindo do letreiro e, em seguida, o letreiro dando choque (estalos e zumbido elétrico curtos, na piscada da luz) | Em parte (a xícara) |
  | Sem internet (`no_internet`) | Perda: chiado de vapor suave que se apaga conforme os arcos do Wi-Fi somem. Volta: um "plin" por arco que reaparece (três, subindo) e um "plin" maior quando a conexão volta; depois, o som do líquido passando pela tela | Sim |
  | Pagamento aprovado (`payment_success`) | Café enchendo e um tilintar curto de xícara | Sim |
  | Pagamento recusado / estornado (`payment_failure`) | Chiado de vapor (fumaça) e um tom grave curto | Sim |
  | Toque em botão | Varia por local e por tipo (FR-012) | Sim (timbre de café) |
  | Aviso curto de notificação (020, `notification_in`) | Duas notas macias de colher na xícara, baixinhas, abaixo do volume das telas de animação | Sim |

- **FR-003**: Todo botão ativo do Design System MUST tocar o som do seu tipo, na família do local
  em que está (FR-012), uma vez por toque, em volume menor que o das telas de animação; botões
  desativados MUST NOT tocar som.
- **FR-004**: ~~Os sons MUST vir de bases gratuitas com licença que permita o uso no projeto, de
  preferência sem exigência de atribuição, ou com atribuição atendida.~~ → Os sons MUST ser
  **gerados pelo projeto** a partir das receitas da prévia 04 (criação própria, CC0), por um script
  que pode ser rodado de novo; um som de base gratuita pode substituir qualquer um, com o mesmo id e
  o crédito em `docs/CREDITOS.md` (decisão do dono, 2026-12-04).
- **FR-005**: Os créditos de cada som (arquivo, autor, base de origem, licença e link) MUST ficar
  em `docs/CREDITOS.md`, citado no README.
- **FR-006**: Cada som MUST ser um recurso separado e identificado, guardado junto das animações e
  listado em `docs/ASSETS.md` com instruções de troca, para ser substituído sem alterar telas.
- **FR-007**: O perfil MUST ter a opção "Sons do app" (ligada por padrão), salva no aparelho, que
  desliga todos os sons.
- **FR-008**: O app MUST respeitar o modo silencioso do aparelho e MUST NOT interromper outro
  áudio que esteja tocando.
- **FR-009**: A falta ou falha de um som MUST NOT impedir a animação nem gerar mensagem de erro.
- **FR-010**: A tela de erro inesperado MUST mostrar a xícara caindo e derramando o café (visual
  registrado na spec 003), e o som MUST acompanhar a queda e o derramamento.
- **FR-012**: Os sons de toque MUST ser divididos por **local** (família de timbre) e por **tipo
  de botão** (variação dentro da família). Identificador: `tap_<local>_<tipo>`.

  | Local (`<local>`) | Telas | Família de timbre (café real) |
  |---|---|---|
  | `conta` | Launch, onboarding, login, boas-vindas, tela de senha e recuperação de senha (005), criar conta, aceite dos termos (021), telas de perfil em análise e bloqueado (030) | Madeira do balcão, batida suave |
  | `catalogo` | Home, busca e catálogo (031), detalhes com a personalização (023), favoritos, popup do dia, notificações (020), Promoções (022) | Porcelana da xícara |
  | `carrinho` | Carrinho lateral e completo, pagamento, cupom (022), tela do Pix (015) | Gota de café |
  | `entrega` | Mapa, escolha de endereço, cadastro de endereço (014), acompanhamento, detalhamento do pedido (016), cancelar (017), comprovante e nota (018), avaliação (019), chat do cliente (029) | Grãos de café no saco |
  | `perfil` | Tela de usuário, Meus cartões, Meus cupons (022), Sons do app, Termos, privacidade e créditos, baixar dados e excluir conta (021) | Caneca de cerâmica fosca, abafada |
  | `adm` | Painel de ADM e todas as telas de ADM (024–027), Chats (029) e análise de conta (030) | Colher no pires, discreta e sóbria |
  | `entregador` | Painel do entregador (028) e chat do entregador (029) | Grãos de café no saco, mais fortes e curtos (para ouvir na rua) |

  | Tipo (`<tipo>`) | Exemplos | Variação |
  |---|---|---|
  | `primario` | "Entrar", "Fazer pedido", "Adicionar" | Nota cheia, duas notas subindo |
  | `secundario` | Contorno, "Voltar ao cardápio", itens de lista | Nota única, mais baixa |
  | `icone` | ♡, sacola, ícones da barra superior | Toque curto e mais agudo |
  | `adicionar` | "+" do produto | "Plop" de gota + brilho no timbre do local |
  | `selecao` | Chips, P/M/G, forma de pagamento | Tique leve |
  | `stepper_mais` / `stepper_menos` | "+" e "−" da quantidade | Nota que sobe / nota que desce |
  | `aba` | Barra de navegação e abas | Sopro curto de vapor com nota leve |
  | `voltar` | "‹" e "Voltar" | Duas notas descendo |
  | `destrutivo` | Remover, Sair, Cancelar pedido | Nota grave e suave |
  | (desativado) | Qualquer botão desativado | Nenhum som |

- **FR-013**: Todo som do app (botões e telas de animação) MUST soar **macio**: entrada suave, sem
  estalo no início (ataque de pelo menos 3 ms), sem agudos estridentes, uma cauda curta de eco de
  ambiente (cafeteria pequena) e volume sem picos. Os sons de toque podem ser derivados do mesmo
  som-base da família, mudando altura, duração e volume.
- **FR-014**: Som e animação MUST ser **sincronizados**. Cada animação com som MUST ter uma
  **linha do tempo única** (marcos com o tempo em ms desde o início da animação), definida em um
  só lugar e usada tanto pela animação quanto pelo som; mudar um tempo muda os dois juntos. A
  animação e o som MUST começar no mesmo instante, e cada som MUST cair no seu marco com
  tolerância de **±50 ms**. As telas de estado MUST tocar a animação uma vez e parar no quadro
  final (o loading `coffee_steaming` é a única em loop, e o som dele toca só no início).
  Linhas do tempo de referência (as da prévia `visual-nao-implementado-04`; o plano pode ajustar
  os tempos, desde que animação e som mudem juntos):

  | Animação | Marcos (ms) → som |
  |---|---|
  | `server_down` | 0 a xícara começa a cair (ar passando) · 1000 a xícara bate no chão (batida) · 1350, 1460, 1540, 1710, 1780 e 1970 o letreiro pisca (uma rajada de choque por piscada) · 2010 o letreiro apaga ("fzzz" final, até 2400) |
  | `coffee_spilled` | 0 a xícara começa a cair · 1152 bate (batida) · 1440 tomba (tilintar) · 1620 as gotas saltam (gotas) · 1728 o café começa a derramar (líquido) · 2592 a poça fica completa (o som termina) |
  | `payment_success` | 0 o café começa a subir (enchendo) · 1500 a tela fica cheia (fim do enchendo) · 1750 o "certo" de leite começa a ser desenhado (tilintar) |
  | `payment_failure` | 0 a fumaça sobe (chiado) · 1750 1º traço do X (tom grave) · 1950 2º traço do X (tom grave mais leve) |
  | Saída do resultado | 0 o líquido/fumaça começa a passar · 800 a tela de destino aparece (o som termina) |
  | `no_internet` (perda) | 0 a tela aparece (chiado) · 1000, 1600 e 2200 cada arco termina de sumir (o chiado baixa um degrau; some no último) |
  | `no_internet_return` (volta da rede; antes "`no_internet` (volta)") | 0, 200 e 400 cada arco começa a voltar (um "plin" cada) · 900 Wi-Fi completo ("plin" maior) · 1250 o líquido começa a passar · 3150 a tela de destino aparece |
  | `coffee_steaming` | 0 a tela aparece (café servido, uma vez) |
  | `cup_empty` | Imagem estática: o som (colher, 0 e 260) toca quando a tela aparece |
  | Transições (013) | 0 começa · 300 termina (o som dura o mesmo que a transição) |
  | `server_down_recover` (tentar, deu certo) | 0 a xícara começa a subir (ar subindo) · 700 volta ao letreiro (tilintar) · 750, 850 e 920 o letreiro pisca ao ligar (estalo leve de lâmpada) · 1000 aceso (zumbido quente + "plin") · 1300 o café começa a passar · 3200 tela revelada |
  | `server_down_retry_fail` (tentar, falhou) | 300 e 400 o letreiro tenta ligar (estalo leve) · 600, 700 e 760 choque (rajada de choque) · 900 apaga ("fzzz") |
  | `coffee_spilled_recover` (tentar, deu certo) | 0 o café volta para a xícara (líquido ao contrário) · 500 a poça some · 1000 a xícara fica de pé (tilintar) · 1000 o café começa a passar · 2900 tela revelada |
  | `coffee_spilled_retry_fail` (tentar, falhou) | 560 a xícara fica de pé · 800 e 992 balança (porcelana tremendo) · 1200 tomba e o café derrama · 1600 cai de novo (batida) |
  | `cup_empty_recover` (voltar ao cardápio) | 0 o café começa a encher o copo (enchendo) · 900 copo cheio (tilintar) · 900 o café começa a passar · 2800 tela revelada |
  | `coffee_pass` (café passando) | Começa quando a animação de recuperação termina e dura 1900 ms (líquido passando) |
  | `order_cancelled` (017: café derramando triste) | 0 a xícara com carinha triste começa a inclinar (porcelana rangendo baixinho) · 600 tomba (tilintar suave) · 800 o café começa a derramar devagar (líquido lento) · 1800 a poça fica completa (nota descendente suave, triste, sem soar como erro) · 2000 aparece "Pedido cancelado com sucesso." |
  | `account_review` (030: café neutro, chave mexendo) | 0 a chave entra na xícara (tilintar baixo) · 400–2000 duas voltas lentas (colher macia, ritmada) · 2000 a chave para · 2200 aparece o texto |
  | `account_blocked` (030: café atrás das grades) | 0 o café aparece · 500 as grades descem (metal suave) · 1000 as grades batem embaixo (batida abafada) · 1200 o rosto fica triste (nota descendente curta) · 1500 aparece o texto |
  | `delivery_at_door` (016: café passando com a motinha) | 0 o café e a motinha começam a passar (líquido passando, mais o ronco baixo da moto) · 750 e 950 a motinha cruza o meio da tela (buzininha "bi-bi", macia) · 1900 o café termina de passar e aparece "Seu café está na porta!" (o som termina) |
  | `search_bar_rise` (031: barra de pesquisa subindo ao topo) | 0 a barra começa a subir (deslize macio de porcelana) · 300–450 a barra chega ao topo e o teclado abre (toque leve) · na volta, o mesmo ao contrário |

- **FR-015**: A sincronia MUST ter **teste automatizado**: para cada linha da FR-014, o teste lê
  os tempos da animação (atraso, duração e keyframes) e os instantes agendados pelo som, de forma
  independente, e falha se algum marco passar de ±50 ms ou se faltar um som para um marco (ou
  sobrar). No app, isso roda na esteira de testes (009) com relógio controlado; na prévia 04, o
  painel "Teste de sincronia" faz a mesma conferência no navegador.
- **FR-011**: Esta feature é uma **exceção ao princípio X** da constitution (só dependências de
  animação), decidida pelo usuário em 2026-11-27: o `/speckit-plan` MUST justificar por escrito o
  pacote de áudio escolhido.

### Key Entities

- **Recurso de som**: identificador (o mesmo da animação, ou `tap_<local>_<tipo>` para toques),
  arquivo, duração, volume relativo, autor, base de origem, licença e link.
- **Família de timbre**: local do app, material de café que dá o timbre e som-base de onde as
  variações por tipo podem ser derivadas.
- **Preferência de som**: ligado ou desligado, guardada no aparelho.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: 100% das telas de animação tocam o som da tabela (FR-002) ao aparecer.
- **SC-002**: 100% dos arquivos de som têm crédito completo em `docs/CREDITOS.md`.
- **SC-003**: Com "Sons do app" desligado ou o aparelho no silencioso, 0 sons tocam.
- **SC-004**: Nenhum som passa de 3 segundos; o som de toque dura menos de 0,3 segundo, sem
  contar a cauda de eco, que termina em até 0,5 segundo.
- **SC-005**: Trocar um som exige alterar 0 arquivos de tela.
- **SC-006**: Em teste com usuários, 80% acham o som de toque agradável, macio e não incômodo.
- **SC-007**: 100% dos tipos de botão da FR-012 têm som nos 5 locais (ou seguem a regra de
  arquivo ausente), e em teste com usuários 70% distinguem pelo som um primário de um destrutivo.
- **SC-008**: 100% dos marcos da FR-014 passam no teste de sincronia (diferença ≤ 50 ms), e um
  atraso proposital em qualquer animação faz o teste falhar.

## Assumptions

- Depende da 003 (animações) e das telas de todas as ondas (a opção "Sons do app" fica na tela de
  usuário, 010). Fica na **onda 8**: as animações nascem nas ondas 1–7 já com os marcos da FR-014,
  e esta spec liga o som em todas as telas de uma vez (ver `specs/ONDAS.md`, regra 5).
- Bases gratuitas sugeridas: sons com licença de domínio público (CC0) ou livres de uso, como
  Freesound (filtro CC0), Pixabay e Kenney; a escolha final fica para o plano.
- Volume de referência: toque de botão em cerca de 30% do volume das telas de animação.
- Vibração (retorno tátil) e música de fundo estão fora do escopo.
- Nas bases gratuitas, buscar sons de café reais (porcelana, colher, gota, grãos, madeira) e,
  se preciso, suavizá-los (filtro de agudos, entrada suave, eco curto) antes de pôr no app.
- A prévia `visual-nao-implementado-04` sintetiza no navegador a ideia da FR-012 e da FR-013,
  só como referência de escuta.
- O som de "não encontrado" e o de pagamento recusado foram propostos para manter o tema de café;
  podem ser trocados no plano.
