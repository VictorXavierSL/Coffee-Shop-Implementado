# Ondas de implementação — Coffee Shop (Mobile II)

Aprovado pelo dono do repositório em 2026-12-02. Este arquivo manda na **ordem de
implementação**. A numeração das specs (001–032) é só a ordem em que elas foram escritas.

Para reanalisar, encaixar uma spec nova ou procurar incompatibilidades, use **`/ondas-specs`**.

## Regras

1. **Uma onda por vez.** As specs de uma onda passam juntas pelo ciclo `/speckit-plan` →
   `/speckit-tasks` → (`/speckit-analyze`) → `/speckit-implement`, uma spec ou parte por vez,
   na ordem da tabela.
2. **Contrato primeiro, em fatias.** A 001 (contrato) e a 002 (servidor e seed) crescem a cada
   onda. Na onda 1 entram a base e as regras gerais. Em cada onda seguinte, as rotas, os erros e os
   dados de demonstração das specs dessa onda entram **primeiro no contrato**, depois no
   servidor, depois no app (constitution, princípio VI).
3. **Notas cruzadas.** Uma nota "(0NN) …" dentro da spec X é implementada **na onda mais tarde
   entre a de X e a de 0NN**. Exemplos:
   - "(020) sino na Home", dentro da 006 (onda 3): entra na onda 5, com a 020;
   - "(014) exigência de endereço no carrinho", dentro da 007 (onda 4): entra na onda 4, com a
     007, porque o carrinho só existe nela.
4. **Partes.** Uma spec dividida em partes (A, B, C) tem cada parte planejada na sua onda. O
   `plan.md` da parte B **estende** o da parte A, sem refazê-lo.
5. **Animações e sons.** As animações nascem na sua onda já com a **linha do tempo de marcos**
   (em ms) da 012 (FR-014). O **som** de todas as telas entra de uma vez na onda 8, com a 012 e
   o teste de sincronia.
6. **Testes.** Cada spec entrega os próprios testes na sua onda (constitution, princípio IX),
   incluindo os textos maliciosos do portão de segurança de texto (constitution 1.5.0). Nas ondas
   3 a 6, só os testes que mostram que nada quebrou; os robustos (integração, textos maliciosos,
   acesso negado, ponta a ponta) ficam para a **onda 9** (decisão do dono, 2026-12-04; antes, onda 7).
   A 009, sozinha na onda 9, junta tudo na esteira e acrescenta os testes de ponta a ponta; o teste
   de sincronia de som (009 FR-006) entra na onda 8, com a 012.
7. **Divergências.** Se uma spec pedir algo de uma onda que ainda não chegou, a parte que falta
   fica para aquela onda e o plano registra isso. Nada de implementar antes da hora.
8. **Padrão visual: prévia 04** (decisão do dono, 2026-12-02). O visual, as animações e os sons
   de **todas** as ondas seguem a prévia `/visual-nao-implementado-04`, convertida no Design
   System no git (`packages/design_system`). A prévia decide **como fica** (cores, desenho,
   movimento, som); as specs decidem **o que acontece** (regras, textos, dados). Onde a prévia
   ficou desatualizada em relação a uma spec (ex.: "Dinheiro" no pagamento), vale a spec. Os sons
   seguem a mesa de sons da prévia e entram na onda 8 (regra 5). Telas que a prévia não mostra
   usam os mesmos tokens e componentes do DS.

## Ondas

| Onda | Nome | Specs e partes |
|---|---|---|
| 1 | Base | 001 (base), 002 (base), 003, 004 |
| 2 | Conta | 005, 021-A, 014-A |
| 3 | Catálogo | 006, 031 |
| 4 | Compra | 007, 015, 023, 011-A, 022-A |
| 5 | Pedido e entrega | 008, 014-B, 016, 017, 018, 019, 020 |
| 6 | Perfil | 010, 011-B, 014-C, 021-B, 022-B |
| 7 | ADM e entregador | 024, 025, 026, 027, 028, 029, 030 |
| 8 | Acabamento | 012, 013 (bônus, opcional), teste de sincronia de som (009 FR-006) |
| 9 | Esteira | 009 (esteira completa) e os testes robustos adiados das ondas 3 a 7 |
| 10 | Desempenho e review | 032 (testes de desempenho e review de código; correções só depois da aprovação do dono) |

## Checklist das ondas

Estado em 2026-12-04 (atualize a cada onda; detalhes em `/linha-do-tempo`).

- [x] **Onda 1 — Base** (001 base, 002 base, 003, 004): implementada e commitada (`8b543fd`).
  Pendentes só na tela: 002 T042 e 004 T022 (conferência do dono).
- [x] **Onda 2 — Conta** (005, 021-A, 014-A): contrato 1.1.0, commitada (`f432596`).
- [x] **Onda 3 — Catálogo** (006, 031): contrato 1.2.0, commitada (`109bff8`, `33530ff`).
- [x] **Onda 4 — Compra** (007, 015, 023, 011-A, 022-A): contrato 1.3.0, testada no celular e
  commitada (`54921a5`).
- [x] **Onda 5 — Pedido e entrega** (008, 014-B, 016, 017, 018, 019, 020): contrato 1.4.0,
  conferida pelo dono, commitada e enviada (`7c92ca8`).
- [x] **Onda 6 — Perfil** (010, 011-B, 014-C, 021-B, 022-B): contrato 1.5.0, testada pelo dono,
  commitada e enviada na `dev`.
  - [x] 010 Tela de usuário (perfil) — 18/18
  - [x] 011-B Meus cartões — 6/6
  - [x] 014-C Endereço pelo perfil — 3/3
  - [x] 021-B Termos no perfil, baixar meus dados e excluir conta — 10/10 (T084 adiada para a onda 7)
  - [x] 022-B Meus cupons — 6/6
- [x] **Onda 7 — ADM e entregador** (024, 025, 026, 027, 028, 029, 030): implementada, testada e
  commitada (contrato 1.6.0). A esteira (009) e os testes robustos adiados foram para a onda 9.
  - [x] Bloco A: 024 Painel de ADM base — 20/20; 030 Perfil em análise e bloqueado — 9/9 (T007 no bloco B)
  - [x] Bloco B: 025 operação — 16/16; 026 pessoas — 14/14; 027 monitoramento — 11/11 (2026-12-04)
  - [x] Bloco C: 028 painel do entregador — 16/16 (testada e commitada); 029 chat da entrega — 11/11 (2026-12-04, testada e commitada)
  - ~~Bloco D: 009 esteira~~ → onda 9 (decisão do dono, 2026-12-04)
- [x] **Onda 8 — Acabamento** (012 sons, 013 bônus opcional): implementada (012 com 15 de 15 tarefas, 013 com 8 de 8; constitution 2.3.0), commitada (`4d9354a`) e levada à `main` pelo PR #3.
- [ ] **Onda 9 — Esteira** (009 e os testes robustos adiados das ondas 3 a 7): **implementada** (2026-12-06; 26 de 27 tarefas; `-Repetir 10` com 10 de 10 rodadas passando); falta a T025, conferir o workflow no GitHub depois do primeiro push (pede o OK do dono). Os 25 testes adiados das ondas 3 a 7 estão marcados como feitos nas specs de origem.
- [ ] **Onda 10 — Desempenho e review** (032): spec escrita (2026-12-06); falta o ciclo plan → tasks → analyze, depois da onda 9.

## Partes

| Parte | O que entra |
|---|---|
| 001 / 002 (base) | Convenções, formato de erro, autenticação das rotas, versão do contrato, banco, seed base, instruções para rodar, detecção de fora do ar. O restante entra em fatias (regra 2). |
| 011-A | Cadastro de cartão pelo pagamento ("Adicionar cartão"). |
| 011-B | "Meus cartões" no perfil (listar e remover). |
| 014-A | Tela de cadastro de endereço (CEP real com plano B) e obrigatoriedade no primeiro login. A exigência no carrinho entra com a 007 (regra 3). |
| 014-B | Confirmação do endereço no mapa (008). |
| 014-C | Endereços pelo perfil (010). |
| 021-A | Textos legais (Termos, Política, Créditos), aceite no cadastro e no Google/Apple, novo aceite por versão, rodapé do login. |
| 021-B | Seção "Termos, privacidade e créditos" no perfil, "Baixar meus dados" e "Excluir minha conta". |
| 022-A | Tela de Promoções, cupom no pedido, cupom de boas-vindas. Código do cupom no detalhamento, comprovante e cancelamento entra na onda 5 (regra 3). |
| 022-B | "Meus cupons" no perfil. |

## Dependências que mudaram com as ondas

- A 008 (mapa) depende do **endereço da 014**, não mais do perfil (010). Isso desfaz o ciclo
  008 ↔ 010.
- A 019 (avaliação) é toda da onda 5. Na onda 3, a 006 mostra as avaliações só para leitura, com
  os dados do seed.
- A 023 (personalização) é da onda 4. O resumo das escolhas no detalhamento e nos documentos
  entra na onda 5 (regra 3).

## Ideias registradas, fora do escopo

- **Reduzir animações** (acessibilidade): opção para trocar as animações de tela inteira por
  transições simples. É só uma ideia; está fora do escopo de todas as specs (decisão de
  2026-12-02).

## Encaixes posteriores

- 2026-12-02: painel de ADM (024 base, 025 operação, 026 pessoas, 027 monitoramento) entrou como
  **onda 7**, e o acabamento (012, 009, 013) passou para a **onda 8**, para que sons e esteira
  cubram também as telas de ADM. O ADM depende das ondas 2 a 6 (conta, cardápio, compra, pedido,
  fila de revisão, avaliações, LGPD).
- 2026-12-02: Painel do entregador (**028**) entrou na **onda 7**, depois da 024–027 (usa os
  papéis, a lista de entregadores da 026 e a fila de revisão da 025).
- 2026-12-02: Chat da entrega (**029**) entrou na **onda 7**, depois da 028.
- 2026-12-02: Inter telas de perfil em análise e bloqueado (**030**) entraram na **onda 7**,
  depois da 026 (usam a suspensão e a ação nova "Colocar em análise").
- 2026-12-02: Busca de produtos e catálogo filtrado por categoria (**031**) entraram na **onda 3**,
  depois da 006 (usam a Home, os produtos e as categorias dela). A aba "Catálogo" muda a barra
  inferior (Home, Catálogo, Favoritos, Sacola, Notificações); o sino da 020 continua na onda 5.
- 2026-12-03: a esteira (**009**) passou da onda 8 para o **fim da onda 7**, depois da 024–030,
  junto dos testes robustos adiados das ondas 3 a 6 (decisão do dono). O teste de sincronia de som
  (009 FR-006) entra na onda 8, com a 012.
- 2026-12-04: a esteira (**009**) saiu do fim da onda 7 e ganhou uma **onda 9** própria, depois da
  onda 8, porque o tempo do projeto ficou curto (decisão do dono). Os testes robustos adiados das ondas
  3 a 7 vão junto. O teste de sincronia de som (009 FR-006) continua na onda 8, com a 012. A onda 7
  fecha com 024–030.
- 2026-12-06: testes de desempenho e review de código (**032**) entraram como **onda 10**, sozinha,
  depois da esteira (decisão do dono): as medições usam o servidor e o banco de teste da 009, e as
  correções do review precisam da esteira para conferir que nada quebrou. Uma spec só (desempenho e
  review juntos).
