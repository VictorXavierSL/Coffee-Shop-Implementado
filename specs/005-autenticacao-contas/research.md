# Research — 005 Autenticação e contas (onda 2)

Data: 2026-12-02. Estende o que a onda 1 entregou: contrato **1.0.0** (`packages/api_contract`),
servidor `server/` (shelf + Postgres + bcrypt), `HttpApiClient`, inter telas da 004 e o bloqueio
de login (5 erros → 15 min, `429 account_locked`, contado pelo identificador digitado).

Decisões do dono nesta sessão: **D-A** a conta lembrada usa **cookie protegido** na web e
armazenamento seguro no celular; **D-B** entra **limite por IP** (20 falhas em 15 min).

---

## R1. Conta lembrada e sessão (D-A, FR-011, FR-017 a FR-019)

- **Decision**: separar duas coisas:
  1. **Token de acesso** (o da onda 1, 24 h, guardado como SHA-256): continua **só em memória** no
     app. Nada de segredo em `localStorage`.
  2. **Lembrete do aparelho** (`remember token`, 32 bytes aleatórios, guardado como SHA-256 na
     tabela `remembered_devices`, válido por **30 dias**, renovado a cada login): diz ao servidor
     qual conta este aparelho lembra.
     - **Web**: vai num cookie `cs_remember` com `HttpOnly; SameSite=Strict; Path=/v1/auth;
       Max-Age=2592000` (mais `Secure` quando a página é `https`). Script nenhum lê o cookie.
     - **Celular nativo** (Android/iOS): vai no corpo da resposta só quando o app pede
       `"remember": "body"`, e o app guarda no armazenamento seguro do sistema (Keychain /
       Keystore) com o pacote `flutter_secure_storage`.
- Rotas novas (contrato 1.1.0):
  - `POST /v1/auth/remembered` → perfil da conta lembrada (nome, foto, identificador de login,
    provedor, `sessionActive`) ou `404 remembered_not_found` (e o cookie é apagado). Não precisa
    do token de acesso. É assim que a tela de boas-vindas sabe o que mostrar, **sem guardar o
    perfil no navegador**.
  - `POST /v1/auth/resume` → se a sessão de 24 h ainda vale, devolve um **token de acesso novo**
    (o antigo é revogado) e **gira** o lembrete; se venceu, `401 session_expired` e o app abre a
    tela de senha (ou a autorização do provedor).
  - `POST /v1/auth/logout` passa a **esquecer** o aparelho também (revoga sessão e lembrete e
    apaga o cookie). "Sair" e "Trocar de conta" usam a mesma rota (FR-018).
- **Roubo de lembrete**: o lembrete gira a cada `resume`. Se um lembrete **já girado** for usado de
  novo, o servidor revoga aquele aparelho e a sessão dele (sinal de cópia), e responde
  `404 remembered_not_found`.
- **CSRF**: as rotas com cookie são `POST`, exigem `Content-Type: application/json` (middleware
  `json_only` da onda 1, que força o *preflight*) e `SameSite=Strict`; o CORS só libera as origens
  da lista (localhost e rede local) e passa a mandar `Access-Control-Allow-Credentials: true`.
  Uma página de fora não consegue nem enviar o cookie nem ler a resposta.
- **Web, dois endereços**: o app (porta 5000) e o servidor (porta 8080) estão no mesmo host, então
  são o **mesmo site** para o `SameSite` (a porta não conta). O `HttpApiClient` na web passa a usar
  `BrowserClient()..withCredentials = true` (já vem no pacote `http`, sem dependência nova).
- **Rationale**: atende o "Entrar com 1 toque" (SC-006) na web sem deixar a sessão legível por
  script (o problema levantado na onda 1, research R11 L4 da 001); no celular, o padrão de mercado
  é o cofre do sistema.
- **Alternatives considered**: só memória (o 1 toque não sobrevive a fechar a aba); token no
  `localStorage` (legível por XSS); perfil no `localStorage` + cookie (desnecessário com a rota
  `remembered`).

## R2. Limite por IP (D-B, FR-011)

- **Decision**: tabela `ip_attempts (ip, scope, failures, window_start, locked_until)`.
  - `login` (login completo e tela de senha): **20 falhas em 15 min** por IP → `429
    too_many_attempts` por 15 min, com `retryAfterSeconds`. O texto é o mesmo do bloqueio da conta
    ("Muitas tentativas. Tente novamente em X minutos.").
  - `recovery` (pedir código e trocar a senha): 10 pedidos em 15 min por IP.
  - `register`: 10 contas novas por hora por IP.
- O IP vem da conexão (`shelf` `connection_info`). `X-Forwarded-For` é **ignorado** (não há proxy
  na demonstração); está documentado como ponto de troca se houver.
- O limite por conta (onda 1) continua; o que bater primeiro vale.
- **Rationale**: dificulta testar muitas contas a partir de um lugar só e travar contas alheias de
  propósito (o bloqueio por conta sozinho deixa isso fácil).
- **Alternatives considered**: CAPTCHA (precisa de serviço externo); só por conta (pedido do dono
  foi incluir o IP).

## R3. Login por e-mail ou nome de usuário (FR-001, FR-010, FR-011)

- **Decision**: `POST /v1/auth/login` aceita `identifier` (e-mail **ou** usuário) + `password`; o
  campo `email` da 1.0.0 continua aceito como apelido até a 2.0.0 (mudança MINOR, compatível).
  - Com `@` → e-mail (minúsculas, sem espaços); sem `@` → usuário (minúsculas).
  - Nome de usuário: 3 a 20 caracteres `[a-z0-9._]`, começa por letra, único sem diferenciar
    maiúsculas (índice único em `lower(username)`).
  - **Contador de tentativas** (FR-011): chave `user:<id>` quando a conta existe, senão
    `id:<identificador normalizado>`. Assim e-mail e usuário da mesma conta somam juntos, e quem
    digita uma conta inexistente recebe o mesmo tratamento e o mesmo tempo (bcrypt falso da
    onda 1).
  - Mensagem genérica muda para **"Usuário ou senha incorretos."** (FR-010) — fecha a pergunta (2)
    do ponto 50 da linha do tempo.
- **Alternatives considered**: duas rotas (uma por campo) — duplicaria o bloqueio.

## R4. Cadastro e confirmação de e-mail simulada (FR-003 a FR-005, FR-009)

- **Decision**: `POST /v1/auth/register` com `name`, `username`, `email`, `password`. Resposta
  `201` com sessão (já logado), `emailConfirmation: "auto_approved"` e os mesmos campos do login.
  - Conflito: `409 email_taken` ou `409 username_taken` (a spec, US2 cenário 3, pede para dizer
    qual campo; o limite por IP de R2 reduz o uso disso para descobrir contas).
  - Senha: 8 a 72 caracteres (72 = limite do bcrypt), ao menos uma letra e um número; senão
    `422 validation_error` com `details.password: ["min_length", "letter", "digit"]`, para o app
    listar os requisitos que faltam.
  - Nome: 1 a 80 caracteres, sem caracteres de controle. E-mail: até 254, formato simples, **sem
    quebras de linha** (FR-024).
  - **Confirmação simulada** atrás da interface `EmailConfirmer` no servidor: `AutoApproveConfirmer`
    só marca `email_confirmed_at = now()`. O app mostra "Confirmando e-mail" → "E-mail confirmado"
    (≥ 600 ms cada, regra da 004). Trocar por envio de código real = outra implementação da
    interface (documentado em `docs/SIMULACOES.md`).
- As notas cruzadas da 005 ficam nas specs donas: aceite dos termos e rodapé = **021-A** (mesma
  onda, plano próprio, que acrescenta `acceptedTerms` ao cadastro); cupom de boas-vindas = 022
  (onda 4); papéis ADM/entregador e inter telas de análise/bloqueio = 024, 026, 028 e 030
  (onda 7) — regra 3 do `ONDAS.md`.

## R5. Foto de perfil (FR-014)

- **Decision**: pacote **`image_picker`** (mantido pela equipe do Flutter, licença BSD-3, funciona
  em Android, iOS e web). Escolha da galeria ou câmera, já redimensionada pelo próprio pacote
  (`maxWidth: 1024`, `maxHeight: 1024`, `imageQuality: 85`) — sem pacote de imagem extra.
  - Envio: `PUT /v1/me/avatar` com o corpo binário (`image/jpeg` ou `image/png`), até **5 MB**
    (o limite de 64 KB da onda 1 vale para JSON; esta rota tem limite próprio). O servidor confere
    os **bytes mágicos** (JPEG `FF D8 FF`, PNG `89 50 4E 47`), e não só o cabeçalho; formato errado
    → `415 unsupported_media_type`; grande demais → `413 payload_too_large`.
  - Guarda em `user_avatars` (bytea) e serve em `GET /v1/avatars/{avatarId}` com o tipo certo,
    `X-Content-Type-Options: nosniff` e `Cache-Control`. O id é aleatório (não dá para adivinhar
    a foto dos outros pela sequência). `DELETE /v1/me/avatar` remove.
  - No cadastro, a foto vai **depois** da conta criada; se o envio falhar, a conta fica sem foto e o
    app avisa "Não foi possível enviar a foto. Você pode trocar depois." (a conta não se perde).
  - Sem foto: iniciais (FR, US2 cenário 5), componente do DS.
- **Exceção ao princípio X**: decidida pelo dono em 2026-11-27 (clarificação da 005) e registrada
  agora na **constitution 2.1.0** junto do `flutter_secure_storage` (R1).
- **Alternatives considered**: `file_picker` (não abre a câmera); recortar no app (precisa de mais
  um pacote); reprocessar a imagem no servidor (precisaria de biblioteca de imagem no servidor).

## R6. Google e Apple simulados (FR-006, FR-007, US3)

- **Decision**: `POST /v1/auth/external` com `provider` (`google` | `apple`) e `grant` (o
  "comprovante" do provedor).
  - Servidor: interface `ExternalIdentityProvider` (verificar o comprovante → `subject`, e-mail,
    nome). Implementação `SimulatedProvider`: aceita só os comprovantes fixos de demonstração
    (`demo-google`, `demo-apple`) e devolve as contas de demonstração. A real (verificar o ID token
    do Google / o token da Apple) é outra classe, escolhida por configuração (`EXTERNAL_AUTH=
    simulated|real`) — o contrato e as telas não mudam.
  - Tabela `external_identities (provider, subject, user_id)`; contas só do provedor têm
    `password_hash` **nulo** (migração: a coluna deixa de ser obrigatória).
  - Contas de demonstração (seed, listadas no README): **Bia Google** (`bia.google@coffee.dev`,
    usuário `bia`) e **Caio Apple** (`caio.apple@coffee.dev`, usuário `caio`).
  - App: o toque abre uma folha de autorização simulada no estilo do provedor ("Coffee Shop quer
    usar sua conta Google: bia.google@coffee.dev" · Continuar · Cancelar). Cancelar volta sem
    erro (US3 cenário 3).
  - Lembrete do aparelho também vale para essas contas; sessão vencida → "Entrar" repete a folha
    simulada, sem tela de senha (FR-017).

## R7. Recuperação de senha com caixa de demonstração (FR-020 a FR-023, US6)

- **Decision**:
  - `POST /v1/auth/password/forgot` `{identifier}` → **sempre `202`** com "Se existir uma conta,
    enviamos um código", exista a conta ou não, e com tempo parecido (o envio é feito depois da
    resposta). Pedido de novo antes de 60 s: também `202` (nada é revelado); o app bloqueia o botão
    por 60 s com contagem.
  - Código: 6 dígitos de gerador seguro, guardado como SHA-256 com sal, 15 min, uso único, 5
    tentativas; pedir outro invalida o anterior. Tabela `password_resets`.
  - `POST /v1/auth/password/reset` `{identifier, code, newPassword}` → `204`; código errado,
    vencido, usado ou esgotado → **o mesmo** `400 invalid_code` ("Código inválido ou vencido. Peça
    um novo."). Sucesso: troca o hash, revoga **todas** as sessões e lembretes da conta e zera o
    contador de tentativas.
  - Conta só de Google/Apple: o "e-mail" diz para entrar pelo provedor (mesmo canal, mesma
    resposta).
  - **Carteiro** (interface `Mailer`): `DemoInboxMailer` grava em `demo_inbox` e imprime no
    terminal do servidor (sem o resto do e-mail em log); `SmtpMailer` é o espaço para o envio real
    (fica como esqueleto, documentado). Escolha por `MAILER=demo|smtp`.
  - Caixa de demonstração: `GET /v1/demo/inbox?to=<identificador>` **só com `DEMO_MODE`**
    (senão `403 demo_disabled`, como o `/demo/reset`), últimas 5 mensagens daquela conta. O app só mostra o aviso "📬 Caixa de
    demonstração" se a rota responde. As outras rotas **nunca** devolvem o código (SC-008).
  - E-mail com quebra de linha é recusado na validação (contra injeção de cabeçalho no envio
    real, FR-024).

## R8. Depois do login: a fila de etapas (FR-016 e notas da 021-A/014-A)

- **Decision**: o app ganha um **`PostLoginRouter`** (em `lib/app/`), chamado por todo caminho de
  entrada (login completo, tela de senha, boas-vindas, Google/Apple, cadastro). Ele percorre uma
  lista de etapas e só depois vai à Home. Na 005 a lista tem só a Home; a **021-A** acrescenta o
  aceite dos termos e a **014-A** o endereço obrigatório (FR-016), cada uma no próprio plano, na
  mesma onda, sem mexer nas cenas da 005.
- **Rationale**: evita três cenas de login decidindo, cada uma, a mesma ordem.

## R9. Telas e navegação (US1, US5, US6; prévia 04 grupo 1)

- **Decision**: cenas novas, cada uma com os 5 papéis (View, ViewModel, Coordinator, Server,
  Factory):
  - `welcome` (boas-vindas: foto ou iniciais, nome, "Entrar", "Trocar de conta", rodapé);
  - `password` (tela de senha: mesma foto e nome, campo de senha, "Esqueci minha senha");
  - `register` (criar conta, com foto opcional e as etapas de confirmação);
  - `password_recovery` (pedir código → digitar código + senha nova; aviso da caixa);
  - o login atual ganha "Criar conta", "Esqueci minha senha" e os botões Google/Apple; o campo
    passa a ser "E-mail ou usuário".
- **Launch**: `POST /auth/remembered` → existe → boas-vindas; `404` → Onboarding (primeira vez,
  US5 cenário 5). Fora do ar / sem internet → inter telas da 004, como hoje.
- **Sessão expirada no meio do uso** (edge case): em vez do login completo da onda 1, abre a
  **tela de senha por cima** da tela atual (ou a folha do provedor); ao entrar, fecha e a tela de
  baixo recarrega (o carrinho já era mantido). Sem conta lembrada → login completo.
- **Visual**: login e criar conta seguem o **grupo 1 da prévia 04**; boas-vindas, senha e
  recuperação não aparecem na prévia e usam os mesmos tokens e componentes (constitution 2.0.0,
  princípio III). Componentes novos no DS: `AvatarComponent` (foto ou iniciais, tamanhos),
  `ProviderButton` (Google/Apple), `PasswordRules` (lista de requisitos), `CodeInput` (6 dígitos).

## R10. Portão de segurança de texto (constitution 1.5.0, FR-024)

| Campo | Limite / formato no servidor | Proteção |
|---|---|---|
| `identifier` | 1–254, sem controle | normalizado; consulta parametrizada |
| `email` | 3–254, formato simples, sem `\r`/`\n` | minúsculas; recusa quebras (injeção no e-mail) |
| `username` | 3–20 `[a-z0-9._]`, começa por letra | lista fechada de caracteres |
| `name` | 1–80, sem controle | exibido sempre como texto |
| `password` / `newPassword` | 8–72, letra + número | nunca em log nem em resposta; bcrypt |
| `code` | exatamente 6 dígitos | comparação em tempo constante; nunca em log |
| `provider` / `grant` | lista fechada / até 200 | só os valores conhecidos |
| foto | JPEG/PNG por bytes mágicos, ≤ 5 MB | `nosniff`, tipo fixo na resposta |

- Todas as consultas usam parâmetros (`@nome` do pacote `postgres`), como na onda 1.
- O log de requisições da onda 1 já não grava corpo; a 005 acrescenta um teste que confere que
  `password`, `newPassword`, `code` e o lembrete não aparecem no log.
- Testes maliciosos (entram na esteira da 009): `' OR '1'='1` no identificador e na senha,
  `<script>alert(1)</script>` no nome, `ana@coffee.dev\r\nBcc: x@y` no e-mail e no pedido de
  código, caracteres de controle, textos de 10 000 caracteres, imagem com cabeçalho `image/png` e
  conteúdo HTML.

## R11. Portão de acesso (constitution 1.6.0)

| Rota | Quem |
|---|---|
| `POST /auth/login`, `/auth/register`, `/auth/external`, `/auth/password/forgot`, `/auth/password/reset` | público (com limite por IP) |
| `POST /auth/remembered`, `/auth/resume` | quem tem o lembrete (cookie ou corpo) |
| `POST /auth/logout`, `GET /me`, `PUT`/`DELETE /me/avatar` | sessão válida (a própria conta) |
| `GET /avatars/{id}` | público (id aleatório) |
| `GET /demo/inbox` | só com `DEMO_MODE` |

- Papéis: nesta onda só existe o cliente na prática; a regra "ADM e entregador entram só com senha"
  (FR-003, notas da 024/028) entra na onda 7.

## R12. Contrato 1.1.0 (regra 2 do ONDAS)

- **Decision**: contrato **1.1.0** (MINOR, só acréscimos e um campo novo compatível): rotas de
  R1, R4–R7; códigos novos `email_taken`, `username_taken`, `too_many_attempts`, `invalid_code`,
  `remembered_not_found`, `session_expired`, `unsupported_media_type`, `payload_too_large`;
  `User` ganha `provider` e `emailConfirmed`. Primeiro o contrato e a bateria de testes, depois o
  simulador (`MockApiClient`) e o servidor, depois o app — a bateria roda contra os dois.
- Detalhe em [contracts/auth-1.1.0.md](contracts/auth-1.1.0.md).

## R13. Lições de sistemas semelhantes (como na onda 1, research R11 da 001)

- **L1 (OWASP Authentication Cheat Sheet)**: mensagens genéricas no login e na recuperação,
  tempo igual para conta inexistente, limite por conta **e** por origem — aplicado em R2, R3, R7.
- **L2 (OWASP Session Management)**: cookie de longa duração `HttpOnly` + `SameSite`, giro do
  lembrete a cada uso e revogação de todas as sessões ao trocar a senha — R1, R7.
- **L3 (OWASP Forgot Password)**: código curto com validade curta, uso único, poucas tentativas,
  nada de revelar a existência da conta, invalidar o anterior — R7.
- **L4 (upload de arquivos, OWASP File Upload)**: tipo pelos bytes, tamanho limitado, servido com
  `nosniff` e nome/id gerado pelo servidor — R5.
- **L5 (bcrypt)**: senhas acima de 72 bytes são cortadas pelo bcrypt; por isso o máximo de 72 —
  R4.
