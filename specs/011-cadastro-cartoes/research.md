# Research: Cadastro de Cartões de Demonstração — parte A (011-A, onda 4)

A 011 é dividida em partes (ONDAS.md, regra 4). Este plano cobre só a **parte A**; o plano da 011-B
(onda 6) vai **estender** este, sem refazê-lo.

## R1. Escopo das partes

| Item | Parte | Onda |
|---|---|---|
| US1 cadastrar (tela, formato, salvar mascarado, sem confirmação) | A | 4 |
| US2 imagem do cartão tomando forma | A | 4 |
| US4 "Adicionar cartão" pelo pagamento, volta com o cartão escolhido, CVV a cada compra | A | 4 |
| Edge cases: repetido, espaços e traços, validade no mês, descartar ao sair, limite de 5, temas | A | 4 |
| US3 "Meus cartões" no perfil (listar, remover, vazio) e FR-006 | **B** | 6 |
| `DELETE /me/cards/{id}` | **B** | 6 |

`GET /me/cards` já entra na 007 (lista no pagamento, research D-B de lá); a 011-A acrescenta
`POST /me/cards`.

## R2. Validação (FR-002, edge cases)

- **Número**: espaços e traços removidos; só dígitos; 13–19; Luhn válido.
- **Bandeira** (FR-007): Elo primeiro, por uma **lista fechada e curta** de prefixos públicos
  (`636368`, `636297`, `504175`, `438935`, `451416`, `457631`, `457632`, `506699`–`506778`,
  `509000`–`509999`, `650031`–`650033`), suficiente para a demonstração e documentada em
  `docs/SIMULACOES.md`; depois Visa (`4`) e Mastercard (`51`–`55`, `2221`–`2720`); senão
  `other` ("Cartão"). A lista fica numa só classe (`CardBrand`) no servidor, espelhada no `core`.
- **Nome impresso**: letras (com acento), espaço, ponto, apóstrofo e hífen; 2–26 caracteres;
  guardado em maiúsculas.
- **Validade** `MM/AA`: mês 1–12; mês atual aceito, anterior recusado (relógio do servidor, fuso de
  Palmas, `America/Araguaina`); até 20 anos à frente.
- **CVV**: 3 ou 4 dígitos para qualquer bandeira, como diz a FR-002. Conferido e **descartado**:
  não é gravado, não volta na resposta, não vai a log.
- **Repetido**: mesma bandeira + 4 últimos + validade na conta → `409 card_duplicate` ("Este
  cartão já está cadastrado").
- **Limite**: 5 por conta → `422 card_limit` ("Você já tem 5 cartões. Remova um para adicionar
  outro."); o botão "Adicionar cartão" já vem desativado com essa explicação quando
  `items.length == limit`.
- A mesma validação existe no app como **ajuda** (mensagem no campo antes de enviar, FR-010), numa
  classe pura do `core` (`CardFormat`), mas o servidor sempre decide.

## R3. Imagem do cartão (US2, prévia 04 grupo 6)

Componente de DS `CardPreview` (VM + Factory + Component): frente do cartão com número agrupado de
4 em 4 (só o que foi digitado, o resto em "•"), nome ("NOME IMPRESSO" quando vazio), validade
("MM/AA") e a bandeira ("Visa", "Mastercard", "Elo" ou "Cartão"). Cores por bandeira em tokens do
DS, nos dois temas. O CVV **não** aparece na imagem.

## R4. Fluxo pelo pagamento (US4)

- Na tela do pedido, crédito ou débito → lista dos cartões salvos (`PaymentMethodTile` da 007) e
  "Adicionar cartão".
- "Adicionar cartão" abre a cena nova `card_form` e espera o resultado (`Future<SavedCard?>`); ao
  salvar, volta com o cartão novo já escolhido; o CVV é pedido no "Fazer pedido" (como para
  qualquer cartão salvo, 007).
- Sair com dados preenchidos → "Descartar o cadastro do cartão?" com "Descartar" e "Continuar
  editando" (edge case). Os campos vivem só na ViewModel e somem ao fechar a tela.
- O campo de número usa `TextInputType.number`, `autofillHints: creditCardNumber`, e o texto nunca
  é registrado nem guardado em `SharedPreferences`/cofre.

## R5. Portão de segurança de texto (constitution 1.5.0, FR-011)

| Campo | Validação no servidor | Banco | Saída |
|---|---|---|---|
| `number` | dígitos após limpar espaços/traços, 13–19, Luhn; qualquer outro caractere → `400` | só `brand` e `last4` gravados (parametrizado) | nunca devolvido nem registrado |
| `holderName` | conjunto de caracteres do R2, 2–26, sem controle | parametrizado | `Text` no app |
| `expiry` | `^(0[1-9]|1[0-2])/[0-9]{2}$`, não vencida | `expiry_month`, `expiry_year` | "12/30" |
| `cvv` | `^[0-9]{3,4}$` | nunca gravado | nunca devolvido |

Corpo limitado (limite global da API). Testes maliciosos (onda 7): `' OR '1'='1`,
`<script>alert(1)</script>`, `\r\n`, `\u0000`, 10 000 caracteres em cada campo → `400
validation_error` sem eco; busca por número completo/CVV no banco e nos logs depois do cadastro
(SC-002).

## R6. Portão de acesso (constitution 1.6.0)

| Rota | Papel | Regra |
|---|---|---|
| `POST /me/cards` | cliente logado | grava na própria conta (sem id de usuário no corpo ou no caminho) |

Sem rota de ADM (o ADM nunca vê cartões, princípio VIII). Teste de acesso negado (onda 7): sem
token → 401.

## R7. Documentação (FR-009)

`docs/SIMULACOES.md`: números de teste públicos (Visa `4242 4242 4242 4242`, Mastercard
`5555 5555 5555 4444`, Elo `6362 9700 0045 7013`), qualquer nome, validade futura e CVV de 3
dígitos; **como trocar por uma tokenização real**: o app enviaria o número a um provedor que
devolve um token, e o servidor guardaria o token no lugar de `last4` só (interface
`CardVault` com `SimulatedCardVault`).
