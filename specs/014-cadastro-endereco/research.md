# Research — 014-A Cadastro de endereço (onda 2)

Data: 2026-12-02. Só a **parte A** (`specs/ONDAS.md`): a tela de cadastro de endereço com o CEP
validado por um serviço real (com plano B) e a **obrigatoriedade no primeiro login**. Ficam para
depois: a exigência no carrinho (007, onda 4, regra 3), o **pino no mapa** (014-B, onda 5, com a
008) e o acesso pelo perfil (014-C, onda 6, com a 010). Estende os planos da 005 e da 021-A.

## R1. Serviço de CEP (FR-005, FR-008, FR-010; decisão do dono)

- **Decision**: **ViaCEP** (`https://viacep.com.br/ws/{cep}/json/`), gratuito e sem chave.
  - Consultado **só pelo servidor** (princípio V), com o CEP já validado como 8 dígitos e
    inserido no caminho só depois de conferido (nunca texto livre na URL — FR-016).
  - Tempo limite de **5 s** (FR-009). Resposta `{"erro": true}` → `404 cep_not_found`.
  - Cidade diferente de "Palmas"/UF "TO" → `422 outside_service_area` ("Entregamos apenas em Palmas -
    TO.").
  - **Cache** (FR-010): tabela `cep_lookups`, resultado guardado por **30 dias** (também o "não
    encontrado", por 1 dia); o mesmo CEP não volta ao ViaCEP enquanto valer. Isso segue o pedido do
    ViaCEP de evitar consultas em massa.
  - Cliente HTTP do servidor: o pacote `http` (oficial do Dart), dentro da permissão do princípio X
    para "a consulta aos serviços gratuitos de mapa e de CEP" no servidor.
- Interface `CepProvider` (`lookup(cep) → CepResult`) com `ViaCepProvider` (real) e
  `SimulatedCepProvider` (plano B / testes), escolhidos por `CEP_PROVIDER=viacep|simulated`.
- **Alternatives considered**: BrasilAPI (também gratuita; fica documentada como troca possível em
  `docs/SIMULACOES.md`); os dois em sequência (mais código; o plano B já cobre a falha).

## R2. Plano B (FR-009)

- **Decision**: ViaCEP fora (tempo limite, erro de rede ou `5xx`) → plano B, **sem** tela de fora
  do ar:
  - aceita o CEP se estiver na **faixa de Palmas** (`77000-000` a `77299-999`, a confirmar na
    implementação consultando o ViaCEP com CEPs conhecidos do Plano Diretor e do Taquaralto, e
    documentada em `docs/SIMULACOES.md`);
  - responde `200` com `source: "fallback"`, sem rua e setor: o app pede os dois ao cliente;
  - a base de demonstração tem os CEPs das contas do seed, para a demonstração funcionar sem
    internet.
  - Na 014-A o pino ainda não existe: o endereço salvo pelo plano B fica com o ponto **a
    confirmar** (`point_status = pending`), e a 014-B passa a exigir o pino nesse caso.
- O resultado do plano B **não** vai ao cache (na próxima vez, tenta o ViaCEP de novo).

## R3. Rotas e dados (FR-001, FR-005, FR-006, FR-011, FR-012, FR-013)

- `GET /v1/cep/{cep}` (sessão válida, limite de 30 consultas por minuto por conta) → `rua`,
  `setor`, `cidade`, `uf`, `source` (`viacep` | `fallback` | `cache`). Serve para preencher o
  formulário.
- `PUT /v1/me/address` (sessão válida) → valida tudo de novo no servidor (o app pode ter sido
  burlado), consulta o CEP (pelo cache) e salva **um** endereço por conta. Resposta `200 DeliveryAddress` (modelo novo: o `Address` da 1.0.0 não muda).
- `GET /me` continua com `address` (onda 1, título e linha, derivado) e ganha `deliveryAddress`
  (completo) e `hasAddress`.
- Pedidos guardam uma **cópia** do endereço no momento do pedido (já é assim na onda 1:
  `orders.address_*`), então mudar o endereço não altera pedidos passados (FR-013).
- Códigos novos: `invalid_cep`, `cep_not_found`, `outside_service_area`, `validation_error` com
  `details` por campo (quadra, lote). Mensagens da FR-011.

## R4. Primeiro login sem endereço (FR-002, FR-016 da 005)

- **Decision**: etapa `AddressStep` no `PostLoginRouter` da 005, **depois** do `TermsStep` da
  021-A e antes da Home: `user.hasAddress == false` → cena `address_form` em modo obrigatório,
  sem "voltar", com "Sair da conta" (logout da 005). Salvou → Home.
- Vale para cadastro, login (e-mail, usuário, tela de senha, boas-vindas) e Google/Apple.
- O servidor não bloqueia as rotas por falta de endereço (diferente do aceite): o catálogo pode
  ser lido sem endereço; o que exige o endereço é o pedido (007, onda 4, `422 address_required`).

## R5. Formato dos campos (FR-001, FR-016)

| Campo | Regra no servidor |
|---|---|
| `cep` | exatamente 8 dígitos (o app aceita com hífen e tira) |
| `street` (rua/avenida/alameda) | 2–120, letras, números, espaço e `.,-/º` |
| `district` (setor/bairro) | 2–80, mesmos caracteres |
| `block` (quadra) | 1–30, letras, números, espaço e `-` (ex.: "104 Norte", "ARSE 12", "Quadra 5") |
| `lot` (lote) | 1–10, letras, números e `-` |
| `complement` | 0–80, sem controle |
| `reference` | 0–120, sem controle |
| `city` / `state` | fixos "Palmas" / "TO" (o que vier do app é ignorado) |

- Consultas parametrizadas; CEP só entra na URL do ViaCEP depois de virar 8 dígitos; texto do
  endereço sempre exibido como texto (e escapado no comprovante da 018, onda 5).
- Testes maliciosos (esteira 009): `' OR '1'='1` na quadra, `<script>` no complemento, quebras de
  linha na referência, CEP `../../`, textos de 10 000 caracteres.

## R6. Portão de acesso (1.6.0)

| Rota | Quem |
|---|---|
| `GET /cep/{cep}` | sessão válida (limite por conta) |
| `PUT /me/address` | sessão válida (a própria conta) |

## R7. Seed (FR-014)

- Ana: Quadra 104 Norte (Plano Diretor Norte), CEP do ViaCEP para a região.
- Bia Google: **Taquaralto** (CEP do Taquaralto).
- Caio Apple: Plano Diretor Sul.
- **Davi Sem Endereço** (`davi@coffee.dev`, usuário `davi`, senha `123456`), sem endereço, para
  testar o cadastro obrigatório; listado no README.
- Os CEPs exatos são conferidos no ViaCEP na implementação e entram na base de demonstração do
  plano B.

## R8. Contrato

- Mesma fatia **1.1.0** da onda 2 (005 + 021-A + 014-A). Detalhe em
  [contracts/address-1.1.0.md](contracts/address-1.1.0.md).

---

# Parte B (014-B, onda 5)

## R-B1. Duas rotas novas em vez de calcular no app

- **Decision**: `POST /me/address/locate` (campos do endereço → ponto sugerido + se foi achado) e
  `POST /me/address/preview` (ponto → área, trajeto, distância, taxa). O `PUT /me/address` aceita
  `point` opcional e revalida tudo (o preview é só ajuda; quem decide é o `PUT`).
- **Rationale**: FR-005 e princípio V (área e taxa do servidor); o preview não grava nada, então o
  cliente pode arrastar o pino quantas vezes quiser sem mudar o endereço salvo.
- **Alternatives considered**: devolver o ponto só no `PUT` (o cliente veria o mapa depois de
  salvar, contra FR-007); calcular a área no app (fere V).

## R-B2. Quando o ponto não é achado

- Nominatim sem resultado → ponto inicial no **centro do setor** (tabela pequena de setores de
  Palmas no servidor, com os do seed) ou, sem setor conhecido, na **loja** (US2 cenário 4 da 008);
  `found: false` e o app mostra "Não achamos o ponto exato. Arraste o pino até a sua casa."

## R-B3. Serviço de mapa fora no cadastro

- `locate`/`preview` com `source: fallback`: o app mostra o mapa simplificado (008) **sem** pino
  arrastável e o aviso; "Salvar" grava com `pointStatus = pending` (edge case da 014).
- Ponto pendente: a tela do pedido mostra "Confirme o ponto no mapa" (não bloqueia o pedido,
  porque a taxa usa a distância aproximada, A-3 da 008), que abre o passo do mapa.
- CEP no plano B (rua digitada) **e** mapa fora: salva pendente, como acima; quando os dois estão
  fora não há como exigir o pino, e bloquear o cadastro travaria o primeiro login.

## R-B4. Arraste e chamadas

- O app chama o `preview` só ao **soltar** o pino (não durante o arraste), com a resposta mais nova
  valendo (respostas tardias descartadas, como na onda 1).
- Limite por IP já existente para endereço (30/min) vale também para `locate` e `preview`.
