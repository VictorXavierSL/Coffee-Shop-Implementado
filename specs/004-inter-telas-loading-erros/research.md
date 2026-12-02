# Research — 004 Inter Telas: Loading e Erros (onda 1)

Escopo da onda 1: o mecanismo (loading 300/600 ms/10 s, catálogo, prioridade, não empilhar,
recuperação animada) e as **linhas do catálogo da onda 1**: fluxos atuais (Launch, Login, Home,
Detalhes, Pedido, Acompanhamento) e os códigos do contrato 1.0.0 (001 base). As linhas marcadas
(005)…(030) entram nas ondas delas (regra 3), usando o mesmo mecanismo.

Decisão do dono (2026-12-02): "sem internet" × "fora do ar" **sem pacote**, pelo tipo de falha;
volta da rede detectada consultando `GET /health` ~~a cada 3 s~~ → em 3 s, 6 s, 12 s e depois a cada
15 s, com ±20 % de variação (decisão do dono, 2026-12-02 — ver B3).

## B1. Onde mora o "onde e quando"

- **Decision**: no app, em `lib/app/inter_screens/`:
  - `inter_screen_texts.dart` — **todos** os textos de loading e erro num único lugar (FR-012);
  - `error_catalog.dart` — `ErrorCatalog.resolve(ApiException) → InterScreenSpec` (tipo,
    animação, texto, ação, prioridade), uma entrada por código (FR-005/FR-006);
  - `inter_screen_controller.dart` — mixin para os ViewModels: `runBlocking(label, action)`
    aplica 300/600 ms, guarda a última ação para repetir, resolve o erro pelo catálogo,
    aplica a prioridade e garante uma inter tela por vez.
- **Rationale**: os textos continuam vindo da ViewModel (princípio II), mas reunidos num lugar
  revisável; o visual fica todo na 003.

## B2. Tempos do loading

- **Decision**: `LoadingGate` puro (testável com relógio falso): mostra o loading só se a
  espera passar de **300 ms**; quando mostra, mantém por **600 ms** no mínimo; o resultado
  (sucesso ou erro) só é aplicado depois disso (edge case: sem sobreposição). Tempo limite de
  **10 s** é o do `HttpApiClient` (002) → `timeout` → fora do ar.
- Resposta tardia depois de sair da tela: descartada (o `SafeChangeNotifier` já ignora
  `notifyListeners` depois do `dispose`; o mixin também confere `isDisposed`).

## B3. Sem internet × fora do ar (sem pacote)

- **Decision**: o `HttpApiClient` classifica a falha de rede:
  - **sem internet** (`ApiException.noInternet`): falha de resolução de nome ou rede
    inalcançável (`SocketException` com "Failed host lookup", "Network is unreachable",
    `errno` 7/101/11001 etc.; na web, `ClientException` sem resposta e
    `window.navigator.onLine == false` via `dart:js_interop` — sem pacote);
  - **fora do ar** (`isServerDown`): conexão recusada, tempo esgotado, 5xx, `service_unavailable`.
- Na tela sem internet, o controller consulta `GET /health` ~~a cada **3 s**~~ → com intervalo
  **espaçado e com variação** (2026-12-02, decisão do dono — 001 research R11 L5): 3 s, 6 s, 12 s e
  depois a cada 15 s, cada espera com ±20 % de variação aleatória; na web, consulta na hora quando o
  navegador dispara o evento `online` (via `dart:js_interop`, sem pacote); o "Tentar novamente"
  manual consulta na hora e reinicia o intervalo; ao responder, toca
  `no_internet_return` e repete a operação (US2 cenário 4 da 003). Se a consulta der fora do ar,
  troca para a tela fora do ar (prioridade).
- **Limitação aceita**: Wi-Fi conectado sem internet pode aparecer como "fora do ar".

## B4. Prioridade e não empilhar (FR-008, FR-009)

- **Decision**: `InterScreenPriority` com a ordem da FR-008 (sem internet > fora do ar >
  sessão expirada > resultado de pagamento > não encontrado > erro de campo > erro parcial). O
  controller guarda **um** estado de inter tela; um erro novo só substitui o atual se tiver
  prioridade igual ou maior; erros repetidos não recriam a tela.

## B5. Sessão expirada na onda 1

- **Decision**: na onda 1, `401 unauthorized` mostra "Sessão expirada. Entre novamente." e leva
  ao **login** (comportamento atual). A ida à **tela de senha da conta lembrada** é da 005 US5 e
  entra na onda 2, trocando só a ação do catálogo.

## B6. Códigos novos do contrato 1.0.0 no catálogo (FR-006)

| Código | Inter tela | Texto | Ação |
|---|---|---|---|
| `0 timeout` | fora do ar | o da linha "servidor não responde" | Tentar novamente |
| `503 service_unavailable` | fora do ar | idem | Tentar novamente |
| `500 internal_error`, `405 method_not_allowed`, `413 payload_too_large`, `415 unsupported_media_type` | erro (`coffee_spilled`) | "Algo deu errado." | Tentar novamente |
| `422 product_unavailable` | copo vazio (`cup_empty`) | "Este café está indisponível." | Voltar ao cardápio |
| `422 invalid_payment_method` | mensagem no pagamento | "Escolha Pix ou cartão para pagar." | Escolher Pix ou cartão |
| `403 demo_disabled` | mensagem curta (só demonstração) | "Função de demonstração desligada." | — |
| `422 idempotency_key_reused` (001 R11 L1; só aparece com defeito do app) | erro (`coffee_spilled`) | "Algo deu errado." | Voltar ao carrinho (o app gera uma chave nova ao revisar o pedido) |
| `429 account_locked` | mensagem no formulário do login (linha "Conta bloqueada por tentativas" da FR-005, já existente) | "Muitas tentativas. Tente novamente em X minutos." (X de `details.retryAfterSeconds`, arredondado para cima) | — |

Estas linhas entram na tabela da FR-005 da spec e em `docs/INTER_TELAS.md`.

## B7. Testes

- `test/app/inter_screens/`: `LoadingGate` (299 ms não mostra; 301 ms mostra por 600 ms; erro
  dentro do mínimo espera), `ErrorCatalog` (todo código do `openapi.yaml` tem entrada — lido do
  `packages/api_contract`), prioridade e não empilhar, classificação sem internet × fora do ar,
  polling do health com relógio falso.
- ViewModels das cenas: testes com fakes para loading, cada erro da onda 1 e "Tentar novamente".

## B8. Lições de sistemas semelhantes (pesquisa de 2026-12-02)

Fontes e tabela completa na [001 research R11](../001-contrato-api/research.md#r11-lições-de-sistemas-semelhantes-pesquisa-de-2026-12-02).
Aplicação na 004:

- **Retry espaçado com variação (L5)**: B3. Só leituras repetem sozinhas; o envio do pedido só
  repete por toque e com a mesma chave de idempotência (L1).
- **Resposta tardia (L7)**: no web, o tempo limite não cancela a requisição; o controller ignora
  qualquer resposta que chegue depois do tempo limite, de uma ação substituída ou depois do
  `dispose`.
- **Toque duplo**: enquanto uma ação está em andamento, a mesma ação não é disparada de novo
  (o botão fica inativo durante o loading compacto e a tela inteira bloqueia os toques).
- **Bloqueio sem revelar contas (L2)**: o texto de `429 account_locked` é o mesmo para qualquer
  e-mail; nunca "esta conta não existe".
