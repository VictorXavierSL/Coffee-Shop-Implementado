# Inter telas — loading e erros previstos (spec 004, onda 1)

O **visual** (café fumegante, xícara derramada, letreiro, Wi-Fi de vapor, copo vazio, café
passando) é do Design System (spec 003, [ASSETS.md](ASSETS.md)). Este documento é o **onde e
quando**: que loading cada fluxo mostra, que inter tela cada erro mostra, a prioridade entre elas
e como o app sabe se está **sem internet** ou com o **servidor fora do ar**.

Código: `lib/app/inter_screens/`
- `inter_screen_texts.dart`: **todos** os textos de loading e erro, num só lugar (FR-012);
- `error_catalog.dart`: código → inter tela (tipo, animação, texto, ação, prioridade);
- `loading_gate.dart`: tempos do loading (300/600 ms);
- `inter_screen_controller.dart`: mixin das ViewModels (`runBlocking`, `runCompact`, `retry`,
  prioridade, consultas na tela sem internet);
- `inter_screen_host.dart`: mostra a inter tela por cima da cena.

## Loading (FR-001 a FR-004)

- Só aparece se a espera passar de **300 ms** (não "pisca"); quando aparece, fica pelo menos
  **600 ms**, e o resultado só é mostrado depois disso.
- **Exceção:** o envio do pedido aparece na hora e fica no mínimo **1,2 s** (`LoadingGate.placeOrder`,
  decisão de 2026-12-02).
- Sem resposta em **10 s** (tempo limite do `HttpApiClient`) → fora do ar.
- Para ver o loading de propósito, suba o servidor com `SERVER_DEBUG_DELAY_MS=1500` (só com
  `DEMO_MODE=true`; ver o README, seção "Servidor de demonstração").

| Fluxo | Quando | Frase | Tipo |
|---|---|---|---|
| Launch | Verificando a sessão | "Preparando seu café…" | Tela inteira |
| Login | Enviando credenciais | "Entrando…" | Tela inteira |
| Home | Primeira carga do cardápio | "Preparando seu cardápio…" | Tela inteira |
| Home | Trocar categoria ou buscar | — | Compacto na grade |
| Detalhes | Abrir um café | "Moendo os grãos…" | Tela inteira |
| Pedido | Recalcular o resumo | — | Compacto no resumo |
| Pedido | Enviar o pedido | "Enviando seu pedido…" | Tela inteira |
| Acompanhamento | Abrir o pedido | "Localizando seu pedido…" | Tela inteira |
| Acompanhamento | Atualizar o status | — | Compacto (botão "Atualizando...") |

As outras linhas da FR-002 (criar conta, pagamento, notificações, ADM…) entram nas ondas das
specs delas, com o mesmo mecanismo.

## Catálogo de erros da onda 1 (FR-005, FR-006)

Todo código de erro do contrato 1.0.0 tem uma linha (conferido por
`test/app/inter_screens/error_catalog_test.dart`, que lê `packages/api_contract/openapi.yaml`).
Código desconhecido → **erro inesperado**.

| Código | Inter tela | Texto | Ação |
|---|---|---|---|
| sem internet no aparelho (`no_internet`, gerado no app) | Tela inteira **sem internet** (`no_internet`) | "Sem conexão com a internet" / "Verifique o Wi-Fi ou os dados móveis." | Automática quando a rede volta; "Tentar novamente" consulta na hora |
| `network_error`, `timeout`, `503 service_unavailable`, outro `5xx` sem código | Tela inteira **fora do ar** (`server_down`) | "Estamos fora do ar" / "Nosso servidor não responde. Tente novamente em instantes." | Tentar novamente (animado) |
| `401 unauthorized` | Aviso "Sessão expirada. Entre novamente." e ida ao **login** | — | Entrar de novo (apaga só a sessão; o carrinho fica) |
| `401 invalid_credentials` | Mensagem no formulário | "Usuário ou senha incorretos." | — |
| `429 account_locked` | Mensagem no formulário | "Muitas tentativas. Tente novamente em X minutos." (X de `details.retryAfterSeconds`, para cima; o mesmo texto para qualquer e-mail) | — |
| `400 validation_error` | Mensagem no campo | Texto do campo | — |
| `400 empty_cart` | Estado vazio do carrinho | "Seu carrinho está vazio." | Ver cardápio |
| `404 product_not_found`, `422 product_unavailable` | Tela inteira **copo vazio** (`cup_empty`) | "Este café está indisponível." | Voltar ao cardápio (o copo enche e o café passa) |
| `404 not_found` | Tela inteira **copo vazio** | "Esta página não existe." | Ir para o início |
| `404 order_not_found` | Tela inteira **copo vazio** | "Não encontramos este pedido." | Ir para o início |
| `422 invalid_item`, `invalid_size` | Mensagem no carrinho | "Este item não está mais disponível nesse tamanho." | Remover ou trocar |
| `422 address_required` | Mensagem no endereço | "Informe um endereço dentro da área de entrega." | — |
| `422 invalid_payment_method` | Mensagem no pagamento | "Escolha Pix ou cartão para pagar." | — |
| `403 demo_disabled` | Mensagem curta (só demonstração) | "Função de demonstração desligada." | — |
| `422 idempotency_key_reused` (só com defeito do app) | Tela inteira **erro** (`coffee_spilled`) | "Algo deu errado." | Voltar ao carrinho (chave nova ao revisar) |
| `500 internal_error`, `405 method_not_allowed`, `413 payload_too_large`, `415 unsupported_media_type`, qualquer outro | Tela inteira **erro** (`coffee_spilled`) | "Algo deu errado." | Tentar novamente (animado) |

Regras dos textos: nenhum código HTTP nem texto técnico (FR-007); sobre o servidor, "não
responde" ou "indisponível", **nunca** "desligado" (FR-015).

## Prioridade e recuperação (FR-008 a FR-010, FR-014)

- Uma inter tela por vez. Ordem: **sem internet (70) > fora do ar (60) > sessão expirada (50) >
  resultado do pagamento (40) > não encontrado / indisponível / erro inesperado (30) > campo e
  aviso (20) > erro parcial (10)**. Um erro novo só substitui o atual se a prioridade for igual
  ou maior.
- "Tentar novamente" repete a última ação. **Deu certo**: a tela toca a recuperação, os dados
  entram por baixo e o café passa; a navegação (ex.: ir à Home depois do login) acontece quando o
  café cobre a tela. **Falhou com o mesmo erro**: animação de falha, mesma tela. **O erro
  mudou** (ex.: o servidor voltou e a sessão expirou): sai a tela antiga e vale o catálogo.
- Toques durante a animação ou durante uma espera são ignorados (toque duplo não repete a ação).
- O envio do pedido só repete por toque, com a **mesma** chave de idempotência; a chave muda
  quando o carrinho muda.
- Respostas que chegam depois de a ação ser substituída ou depois de sair da tela são
  descartadas.
- Atualizações parciais (categoria, busca, resumo, status) mostram o erro só naquela parte; só
  sem internet, fora do ar e sessão expirada saem dela.

## Sem internet × fora do ar (research B3, sem pacote)

- **Sem internet**: falha de resolução de nome ou rede inalcançável (`Failed host lookup`,
  `Network is unreachable`, errno 7/51/101/11001) ou, na web, `navigator.onLine == false`.
- **Fora do ar**: conexão recusada, tempo esgotado, `5xx`, `service_unavailable`.
- Na tela sem internet, o app consulta `GET /health` em **3 s, 6 s, 12 s e depois a cada 15 s**,
  cada espera com **±20 %** de variação; na web, consulta na hora quando o navegador avisa que a
  rede voltou (evento `online`); "Tentar novamente" consulta na hora e reinicia o intervalo.
- Quando a rede volta: **leituras** repetem sozinhas, os arcos do Wi-Fi voltam e o café passa até
  a tela que o cliente tentava abrir. O envio do pedido espera o toque. Se a rede voltou mas o
  servidor não responde, troca para a tela de fora do ar.
- **Limitação aceita**: Wi-Fi conectado sem internet de verdade pode aparecer como "fora do ar".
