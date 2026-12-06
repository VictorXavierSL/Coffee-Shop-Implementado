# ☕ Coffee Shop — Design System + App de cafeteria (Flutter · MVVM)

![Flutter](https://img.shields.io/badge/Flutter-3.27%2B-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.6%2B-0175C2?logo=dart&logoColor=white)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL-16%2B-4169E1?logo=postgresql&logoColor=white)
![OpenAPI](https://img.shields.io/badge/API-OpenAPI%201.6.0-6BA539?logo=openapiinitiative&logoColor=white)
![Spec-kit](https://img.shields.io/badge/processo-spec--kit%201.4.5-555555)
[![Esteira](https://github.com/VictorXavierSL/Coffee-Shop-Implementado/actions/workflows/esteira.yml/badge.svg?branch=dev)](https://github.com/VictorXavierSL/Coffee-Shop-Implementado/actions/workflows/esteira.yml)
![Projeto acadêmico](https://img.shields.io/badge/uso-acad%C3%AAmico%20%C2%B7%20sem%20fins%20comerciais-C67C4E)

Projeto da disciplina **Mobile II**: um **app de cafeteria completo** em Flutter, construído sobre um
**Design System próprio** e servido por um **servidor de demonstração** em Dart + PostgreSQL, com o
contrato da API escrito primeiro (OpenAPI). Três perfis usam o mesmo app: **cliente** (catálogo,
carrinho, Pix e cartão, entrega com mapa, avaliações), **ADM** (cardápio, promoções, revisões,
usuários, dashboard) e **entregador** (entregas com GPS e chat).

O Design System **mora no git** (`packages/design_system`) e segue a **prévia 04**
(`/visual-nao-implementado-04`), o padrão do visual, das animações e dos sons do projeto
(constitution 2.0.0). O ponto de partida foi o arquivo Figma
[*Coffee Shop Mobile App Design (Community)*](https://www.figma.com/design/JpAfa1wvkvsNYCqNHDupoe/Coffee-Shop-Mobile-App-Design--Community-),
hoje só referência histórica. O app aplica os padrões de projeto estudados no semestre (MVVM,
Factory, Coordinator, Delegate, Repository…).

> 📘 **Como o projeto funciona por dentro** (camadas, MVVM, fluxos e o processo com o spec-kit):
> [ARQUITETURA_E_PROCESSO.md](ARQUITETURA_E_PROCESSO.md).
>
> Este README é a **fonte de verdade** do projeto: quando um pedido novo diverge dele, vale o README
> até o dono decidir.

## Sumário

1. [Sobre o projeto](#1-sobre-o-projeto)
2. [Visão geral do sistema](#2-visão-geral-do-sistema)
3. [Funcionalidades do app](#3-funcionalidades-do-app)
4. [Design System](#4-design-system)
5. [Arquitetura — MVVM com cenas](#5-arquitetura--mvvm-com-cenas)
6. [Contrato da API](#6-contrato-da-api)
7. [Estrutura de pastas](#7-estrutura-de-pastas)
8. [Como rodar](#8-como-rodar)
9. [Servidor de demonstração](#9-servidor-de-demonstração)
10. [Testes](#10-testes)
11. [Processo de desenvolvimento](#11-processo-de-desenvolvimento)
12. [Documentação](#12-documentação)
13. [Linha do tempo](#13-linha-do-tempo)
14. [Histórico de decisões](#14-histórico-de-decisões)
15. [Créditos](#créditos)

---

## 1. Sobre o projeto

### Entregas da disciplina

| Entrega | Onde está |
|---|---|
| 1. Tema do app | `packages/design_system/lib/src/foundations/` · [docs/DESIGN_SYSTEM.md](docs/DESIGN_SYSTEM.md) |
| 2. Protótipo das telas | **Prévia 04** (padrão vigente): `.claude/skills/visual-nao-implementado-04/index.html` · histórico: [Figma — Coffee Shop · Protótipo MVVM](https://www.figma.com/design/8qy8qmLBgPNBWZfcm4jEw6) |
| 3. Biblioteca de componentes | `packages/design_system/lib/src/components/` |
| 3. Sample App do Design System | `packages/design_system/example/` |
| 3. App | `lib/` (cenas MVVM) |
| 4. Documentação da API | [Contrato da API](#6-contrato-da-api) · [docs/API.md](docs/API.md) · [openapi.yaml](packages/api_contract/openapi.yaml) |
| Arquitetura e padrões | [ARQUITETURA_E_PROCESSO.md](ARQUITETURA_E_PROCESSO.md) · [docs/ARQUITETURA.md](docs/ARQUITETURA.md) |

### Em números

| | |
|---|---|
| Cenas MVVM no app | **59** (cliente, ADM e entregador) |
| Componentes do Design System | **73**, mais **19** animações de estado com linha do tempo |
| Sons | **70** toques (7 locais × 10 tipos) e **24** sons de tela, gerados pelo projeto (CC0) |
| Contrato da API | OpenAPI 3.0.3, versão **1.6.0**, **151** operações |
| Banco | PostgreSQL, **26** migrações e seed de demonstração (Palmas-TO, valores em R$) |
| Especificações | **32** specs em [`specs/`](specs), implementadas em **10 ondas** ([specs/ONDAS.md](specs/ONDAS.md)) |
| Testes automatizados | **1.553** (servidor 621 · core 427 · app 365 · Design System 117 · contrato 23), e a esteira roda **1.881** com a bateria do contrato por HTTP |

### Situação

| Onda | Nome | Specs | Situação |
|---|---|---|---|
| 1 | Base | 001 contrato, 002 servidor, 003 animações, 004 inter telas | ✅ concluída |
| 2 | Conta | 005, 021-A, 014-A | ✅ concluída |
| 3 | Catálogo | 006, 031 | ✅ concluída |
| 4 | Compra | 007, 015, 023, 011-A, 022-A | ✅ concluída |
| 5 | Pedido e entrega | 008, 014-B, 016, 017, 018, 019, 020 | ✅ concluída |
| 6 | Perfil | 010, 011-B, 014-C, 021-B, 022-B | ✅ concluída |
| 7 | ADM e entregador | 024, 025, 026, 027, 028, 029, 030 | ✅ concluída |
| 8 | Acabamento | 012 sons, 013 transições (bônus) | ✅ concluída |
| 9 | Esteira | 009 (esteira de testes) e os testes robustos adiados | ✅ implementada (falta conferir no GitHub) |
| 10 | Desempenho e review | 032 (testes de desempenho e review de código) | ⏳ a fazer |

---

## 2. Visão geral do sistema

```
┌────────────────────────────── App Flutter (lib/) ───────────────────────────────┐
│ 59 cenas MVVM: conta · catálogo · carrinho e pagamento · pedido e entrega ·     │
│ perfil · Painel de ADM · Painel do entregador · chat                            │
│ lib/app: composition root, navegação, inter telas, sons, transições             │
└──────────────┬───────────────────────────────────────────┬──────────────────────┘
               │ usa                                       │ usa
┌──────────────▼─────────────────────┐ ┌───────────────────▼──────────────────────┐
│ packages/design_system             │ │ packages/core                            │
│ tokens, tema claro/escuro,         │ │ modelos, repositórios, ApiClient,        │
│ 73 componentes, 19 animações,      │ │ HttpApiClient, sessão, carrinho,         │
│ sons, transições + Sample App      │ │ MockApiClient (só testes)                │
└────────────────────────────────────┘ └───────────────────┬──────────────────────┘
                                                           │ HTTP/JSON (contrato)
┌────────────────────────────────────┐ ┌───────────────────▼──────────────────────┐
│ packages/api_contract              │ │ server/ — Dart + shelf                   │
│ openapi.yaml 1.6.0, validador e a  │─│ regras, segurança, integrações simuladas │
│ bateria única de testes de contrato│ │ → PostgreSQL 16                          │
└────────────────────────────────────┘ └──────────────────────────────────────────┘
```

- **Design System** — não conhece regras de negócio. Só tokens visuais, componentes, animações,
  sons e transições.
- **Core** — não conhece telas. Só dados: modelos, contrato da API, o cliente HTTP do servidor e o
  simulador em memória usado nos testes.
- **Contrato** (`packages/api_contract`) e **servidor** (`server/`) — o contrato único da API e o
  servidor de demonstração com Postgres, separado do app.
- **App** — junta os dois em cenas, uma pasta por tela.

Explicação completa, com diagramas de sequência e de fluxo: [ARQUITETURA_E_PROCESSO.md](ARQUITETURA_E_PROCESSO.md).

## 3. Funcionalidades do app

| Tela | O que faz |
|---|---|
| **Launch** ("tela invisível") | Pergunta ao servidor se há uma conta lembrada neste aparelho. Se há, vai para a **Boas-vindas**; se não, para o Onboarding (decisão da spec 005: antes ia direto à Home) |
| **Onboarding** | Tela de abertura da marca, botão "Começar" |
| **Login** | "E-mail ou usuário" e senha, "Continuar com Google/Apple" (simulado), "Criar conta" e "Esqueci minha senha". Erro sempre "Usuário ou senha incorretos." |
| **Boas-vindas** | Foto (ou iniciais) e nome da conta lembrada. Sessão válida: "Entrar" leva à Home com 1 toque. Sessão vencida: tela de senha (ou a folha do Google/Apple). "Trocar de conta" esquece o aparelho |
| **Senha** | Mesma foto e nome, só o campo de senha e "Esqueci minha senha". Também abre **por cima** quando a sessão vence no meio do uso, e ao entrar a tela de baixo continua |
| **Cadastro** | Nome, usuário, e-mail, senha (com as regras na tela), foto opcional (galeria ou câmera) e o aceite dos Termos e da Política. Confirmação do e-mail **simulada** |
| **Recuperar senha** | Código de 6 dígitos que chega na **caixa de demonstração** (15 min de validade, novo pedido depois de 60 s) e a senha nova |
| **Aceite dos termos** | Aparece quando há versão nova dos Termos ou da Política, ou no primeiro acesso pelo Google/Apple. "Aceitar" segue; "Sair" / "Agora não" sai da conta |
| **Documento legal** | Termos de Uso, Política de Privacidade e Créditos, em texto puro, com a versão e a data de vigência |
| **Endereço** | Obrigatório no primeiro acesso: CEP (busca rua e setor), quadra, lote, complemento e referência. Só Palmas-TO |
| **Home** | Localização, barra de busca (abre a tela de busca), filtro e "Ver todos" (abrem o catálogo), banner promocional (abre **Promoções**; sem promoção ativa, o banner some), abas de categoria, grade de produtos, botão "+" que adiciona ao carrinho, barra inferior com 5 abas (Início, Catálogo, Favoritos, Sacola com contador, Notificações com o contador de não lidas até "9+", que abre a lista; 020 A-1), fixa na tela: entre Início, Catálogo e Favoritos só o conteúdo troca, com esmaecer, popup "Indicação do dia" e a **foto do cliente no topo**, que abre o **Perfil** (onde ficam o tema claro/escuro e o Sair; 010 R1) |
| **Busca** | A barra sobe ao topo (380 ms); busca por nome, descrição, grão e origem, sem diferenciar acentos, depois de 300 ms sem digitar e com 2 a 50 caracteres; últimas 5 buscas guardadas só no aparelho; "Mais pedidos" com o campo vazio; sem resultado, "Ver catálogo" |
| **Catálogo** | Todos os cafés, com as categorias do servidor, o total ("7 cafés") e a lista paginada; aberto já filtrado pelo "Ver todos" |
| **Favoritos** | Os favoritos da conta, guardados no servidor (o mesmo em qualquer aparelho); o coração muda na hora e volta se a gravação falhar |
| **Detalhes** | Foto, avaliação, diferenciais, descrição com "Ler mais", cartão do **grão** (nome, origem e torra), índices de amargor, doçura, acidez e corpo em grãos (o índice ausente some), tamanhos com o volume em ml e preço por tamanho, **personalização** (açúcar; leite nos cafés com leite, vegetais + R$ 2,00; adicionais com limite, como dose extra + R$ 3,00 até 2; observação de até 100 caracteres) com a prévia do preço, **avaliações** (média, total, as 5 mais recentes e "Ver mais", só leitura nesta onda), favoritar, "Comprar agora" |
| **Sacola** | O carrinho fica **guardado na conta** (o mesmo em qualquer aparelho e depois de sair e entrar). A **aba Sacola** abre o pedido completo; o **ícone de sacola com o número** no topo da Home, dos Detalhes, da Busca e do Catálogo e dos Favoritos (fora da aba) abre o **painel lateral**, que desliza da direita com os itens, o subtotal e "Ver carrinho completo". Cada item mostra o **resumo da personalização** ("Aveia · Pouco açúcar · +2 doses") e "Editar", que abre os detalhes com as escolhas e "Salvar alterações"; personalizações diferentes do mesmo café viram linhas separadas |
| **Pedido** | Entregar ou retirar, endereço (sem endereço, "Cadastrar endereço" e o pedido com entrega fica bloqueado), itens com controle de quantidade, desconto, **cupom** ("Adicionar cupom" com o código ou "Seus cupons"; "Desconto (CAFE10) − R$ 2,98" no resumo; um por pedido), resumo do servidor, forma de pagamento (**Pix, cartão de crédito ou débito**, sem dinheiro; no cartão, o cartão salvo e o código de segurança, nunca guardado; "Adicionar cartão" abre o **cadastro de cartão de demonstração**, com a imagem do cartão tomando forma enquanto se digita), "Fazer pedido" com "Processando pagamento…" e o **resultado do pagamento** em tela inteira (aprovado, recusado ou estornado) |
| **Promoções** | Promoções ativas com a do banner em destaque, regra, validade e cupom; "Salvar cupom" ("Salvo") e "Ver cafés" com os cafés participantes; sem promoção, "Nenhuma promoção agora. Volte em breve!" |
| **Pix** | Tela própria (sem o loading de tela inteira): valor, **QR Code** e **código copia e cola** do servidor, "Copiar código" ("Código copiado!"), "Aguardando pagamento…", tempo restante (10 min) e a etiqueta "Demonstração". Vai sozinha ao resultado; expirado oferece "Gerar novo Pix"; "Escolher outra forma de pagamento" cancela; sair e voltar não perde o Pix ("Ver Pix" no pedido e no painel). O código **não pode ser pago** em banco nenhum |
| **Acompanhamento** | Tempo restante, barra de 4 etapas, status do pedido e card do entregador. A tela se atualiza sozinha a cada 5 s (o "Atualizar status" saiu na 024: avançar o pedido é da aba Demonstração do ADM) |
| **Detalhamento do pedido** | Barras das etapas (5 na entrega, 3 na retirada), itens do momento da compra, resumo com cupom e cartão mascarado, "Recebi meu café", "Seu café está na porta!", "Acompanhar pedido" (mapa), "Cancelar pedido" com reembolso e, com pagamento aprovado, **"Baixar comprovante"** e **"Nota fiscal"** (situação "(demonstração)", PDF do DANFE e XML; salvos no aparelho ou compartilhados) |
| **Avaliar pedido** | Aberta pelo "Avaliar pedido" ou pelo cartão "Avalie seu pedido" do detalhamento (só pedido recebido): "Como foi o pedido?" (só para a loja) e cada café do pedido, um por vez, com 1 a 5 estrelas e comentário opcional de até 250 caracteres ("N/250"); "Obrigado pela avaliação!", marcado como avaliado e "Editar avaliação" |
| **Painel de ADM** (024) | Só para a conta ADM, que entra **só com senha** (o login mostra "Contas ADM entram só com senha."; Google/Apple, boas-vindas e conta lembrada são recusados). Quatro índices do dia em Palmas-TO (vendas em R$, pedidos do dia, em aberto e análises humanas), atualizados a cada 30 s com "Atualizado às HH:MM" (sem rede, fica o último valor); Pedidos (do dia, em aberto, todos e por etapa, 20 por vez) com detalhe só de leitura; Registro de ações (período, só as minhas e tipo; antes e depois em texto); aba **Demonstração** (só com `DEMO_MODE=true`) e Sair. O início é compacto: largura máxima de 480, índices 2 x 2 baixos e o menu logo abaixo. Os botões "Forçar para todos: <inter tela>" mostram a inter tela a todos os clientes e entregadores, nunca ao ADM. Sem a função de ADM, o servidor responde "Acesso negado." e o app volta ao login |
| **Painel de ADM: operação** (025) | Itens novos no menu do painel. **Cardápio**: produtos com o selo da situação (Ativo, Indisponível, Arquivado) e filtro; formulário com nome, subtítulo, descrição, categoria, situação, grão, índices de sabor (amargor, doçura, acidez e corpo), "aceita leite", tamanhos P/M/G com ml, **preço e custo** (custo acima do preço é aceito com o aviso "Este tamanho dá prejuízo."), adicionais aceitos e foto (JPG ou PNG até 5 MB). Produto já vendido não se exclui, só se arquiva. Categorias e Adicionais (preço, custo, limite e disponível). **Promoções e cupons**: promoção com título, selo, regra, período e cupom ligado (a primeira é o banner da Home); cupom com código, desconto em % ou R$, mínimo, validade, regra e **compatibilidade por tipo, tamanho e produto** (combinados por "e"; nada marcado = todos), mostrando usos e desconto concedido; cupom já usado fica travado (só encurtar o fim e mudar a regra). **Taxas**: entrega pela distância (base, distância base, valor por km e teto) e cancelamento depois do preparo (0% a 50%), com a **senha a cada salvamento** e "Última mudança: @admin em ..."; valem para os pedidos novos. **Revisões**: a fila de análise humana (divergência, não recebido, aguardando), aberta também pelo índice "Análises humanas"; o detalhe mostra itens, valores, endereço e as marcações do cliente e do entregador, e as decisões levam uma nota; a primeira decisão vale |
| **Painel de ADM: pessoas** (026) | Itens novos no menu. **Usuários**: busca por nome, usuário ou e-mail e filtros (ativas, suspensas, em análise, bloqueadas por tentativas, ADM); a ficha mostra só os dados de suporte (nunca senha, cartão ou endereço) e o histórico de ações de ADM. Ações: enviar recuperação de senha, desbloquear tentativas, **suspender** com motivo (o cliente vê o motivo no login) e reativar, **colocar em análise** e **encerrar análise** (030), tornar ou remover ADM e entregador (sempre fica um ADM ativo); as sensíveis pedem a senha a cada vez. **Entregadores**: lista separada, com os contadores da 028 (em 0 até lá). **Avaliações**: bloquear com motivo interno (sai do público e da média), desbloquear, destacar (uma por café, aparece no topo com "Em destaque") e excluir |
| **Painel de ADM: monitoramento** (027) | O índice "Vendas do dia" e o item **Dashboard** abrem o dashboard: períodos Hoje, 7 dias, 30 dias ou um intervalo (até 1 ano), no fuso de Palmas; resumo em R$ calculado pelo servidor (faturamento, descontos, reembolsos, taxas retidas, custo, pedidos, ticket médio e **lucro = faturamento − reembolsos − custo**, com o custo do momento da compra; pedido cancelado antes do preparo fica fora do custo); gráfico de faturamento e lucro por hora ou por dia, com os números também em texto; **mais pedidos** e **mais bem avaliados** (mínimo 3 avaliações visíveis); aviso dos produtos sem custo. **Regiões**: bairros com mais pedidos de entrega, clientes diferentes e faturamento, "Retirada na loja" à parte e "Ver no mapa" com um círculo no centro de cada bairro (nunca o endereço de um pedido). **Status do servidor**: servidor, banco, mapa, CEP e os simulados em verde, amarelo ou vermelho (sempre com o texto), tempo de resposta, pedidos por minuto, ligado desde, versões, fila de análise e os erros das últimas 24 horas por código; atualiza a cada 30 s |
| **Painel do entregador** (028) | Só para a conta de entregador, que entra **só com senha**. **Minhas entregas** (primeiro nome do cliente, endereço e itens só enquanto a entrega está em andamento; "Designada pelo ADM" quando veio do ADM; "Devolver" antes de sair) e **Iniciar viagem**; **Disponíveis** com bairro, distância, itens e espera, sem dados pessoais, e "Pegar entrega" (até 3). A entrega aberta mostra o mapa simplificado com o destino e a posição, "Abrir no app de navegação", **Cheguei** e as opções **Cliente recebeu**, **Cliente ausente** (não cancela: vai à revisão do ADM, com "Tentar de novo") e **Recusado**, cada uma com "Confirmar: <opção>?". No celular usa o GPS real (posição a cada 10 s); no navegador mostra "Posição simulada". Sem internet, as marcações ficam guardadas e vão depois. O ADM designa ou redesigna pelo detalhe do pedido |
| **Chat da entrega** (029) | Do detalhamento do pedido ("Chat com o entregador") e da entrega do entregador ("Chat com o cliente"). Abre quando o pedido sai para entrega e fecha no encerramento (depois, só leitura com "Conversa encerrada"). Mensagens de até 250 caracteres (contador N/250), sempre como texto; "Enviando…" e "Não enviada" com "Tentar de novo" (sem duplicar); o entregador tem respostas rápidas. Chega em até 2 s com a tela aberta; fora dela, vira um aviso da 020. Guardado por 6 meses. O ADM lê pela tela **Chats** (busca por número do pedido, @usuário ou entregador) e pelo atalho "Ver chat do pedido" da revisão; cada leitura fica no registro |
| **Perfil em análise / bloqueado** (030) | Telas inteiras abertas quando o servidor recusa a conta (no login, na abertura do app ou no meio do uso). Em análise: café de rosto neutro com uma chave girando, "Tentar de novo" (vindo do login) e "Voltar ao login". Bloqueado: café triste atrás das grades, "Motivo: <motivo>." e "Voltar ao login". O app esquece a sessão e a conta lembrada |
| **Perfil** | Aberto pela foto no topo da Home: a foto do cliente dentro de uma **caneca vista de cima** (iniciais sem foto), nome, @usuário, e-mail (com Google/Apple), endereço padrão e "Cliente desde"; **histórico de compras** (10 por vez, rolagem infinita; tocar abre o detalhamento; sem pedidos: "Você ainda não fez pedidos" e "Ver cardápio"); atalhos Favoritos, **Meus cartões** (lista com bandeira, 4 últimos, nome e validade; "＋ Adicionar cartão" pela tela de cadastro; remover com confirmação; vazio com "Adicionar cartão"), **Meus cupons** (Disponíveis com "Vence hoje" e "Usar", que aplica no carrinho e abre o pedido ou mostra o motivo; Usados e expirados dos últimos 90 dias), Tema escuro e Sair (com confirmação); **Termos, privacidade e dados**: Termos de Uso, Política de Privacidade (versão 2.0), Créditos, **Baixar meus dados** (um JSON formatado, pede a senha, 1 por hora) e **Excluir conta** (mostra o que apaga e o que guarda; senha ou "EXCLUIR" em conta Google/Apple; com pedido em andamento não deixa; reembolso disponível pede para abrir mão; "Sua conta foi excluída." e volta ao login). "Editar perfil": nome e usuário (descartar ao sair sem salvar), foto (galeria, câmera ou remover), endereço (tela da 014), e-mail (com a senha) e "Alterar senha" (pede a atual e encerra as outras sessões) ou "Criar senha" em conta Google/Apple |
| **Notificações** | Aberta pela aba "Notificações" da barra inferior: avisos do pedido criados pelo servidor (confirmado, pronto, saiu, na porta, entregue, estorno, cancelado, reembolso, Pix a 2 minutos de expirar, nota emitida, "Conte como foi seu pedido"), mais nova primeiro, 20 por vez ("Ver mais"), últimos 30 dias; não lidas destacadas, "há 5 min", "Marcar todas como lidas"; tocar marca como lida e abre o detalhamento, o Pix ou a avaliação. Vazia: "Nenhuma notificação por enquanto." Fora da Home, uma nova aparece como **aviso curto no topo** por 4 s (tocável, "+N"), menos na tela do mesmo assunto e durante o resultado do pagamento |

**Contas de demonstração** (detalhes em [docs/SIMULACOES.md](docs/SIMULACOES.md)):

| Conta | Como entrar | Para ver |
|---|---|---|
| **Ana Souza** | `ana@coffee.dev` **ou** `ana`, senha `123456` | o caminho comum, com endereço |
| **Bia Google** | "Continuar com Google" (simulado) | entrada pelo Google |
| **Caio Apple** | "Continuar com Apple" (simulado) | entrada pela Apple |
| **Davi Sem Endereço** | `davi@coffee.dev` ou `davi`, senha `123456` | o cadastro obrigatório do endereço |
| **ADM** | `admin@coffee.dev` ou `admin`, senha `123456` (só com senha) | o Painel de ADM e a aba Demonstração (024) |
| **Cliente em análise** | `cliente_analise@coffee.dev` ou `cliente_analise`, senha `123456` | a tela "Seu perfil está em análise" (030) |
| **Cliente bloqueado** | `cliente_bloqueado@coffee.dev` ou `cliente_bloqueado`, senha `123456` | a tela "Seu perfil foi bloqueado", com o motivo (030) |
| **Entregador** | `entregador@coffee.dev` ou `entregador`, senha `123456` (só com senha) | o Painel do entregador (028); o seed tem 2 pedidos esperando entregador |

A senha `123456` existe **só nesta demonstração**: contas novas precisam de 8 a 72 caracteres,
com letra e número. Valores em **R$**, dados de demonstração em **Palmas-TO** (loja na Praça dos
Girassóis).

**Termos, privacidade e créditos (spec 021-A):** o app é um projeto de estudo, sem fins
comerciais. Os Termos de Uso, a Política de Privacidade e os Créditos 1.0 ficam no servidor
(`GET /v1/legal`) e aparecem no cadastro, no aceite e no rodapé "Projeto de estudo · sem fins
comerciais". São textos de um projeto acadêmico, não um parecer jurídico. Quando uma versão nova é
publicada (rota de demonstração), toda conta precisa aceitar de novo antes de continuar.

**Notas e indicação do dia (spec 006):** a nota e o total de avaliações de cada café são
calculados pelo servidor a partir das avaliações (café sem avaliação mostra "Ainda sem
avaliações"). Depois que a Home carrega sem erro, o app pede a indicação do dia ao servidor (café
da mesma categoria ou do mesmo grão de um pedido seu, ou o mais pedido da loja) e mostra o popup
com a chance que vem do servidor (`RECOMMENDATION_CHANCE`, padrão 25%), uma vez por abertura do
app. Regras em [docs/SIMULACOES.md](docs/SIMULACOES.md).

**Notificações (spec 020):** o servidor cria as notificações nos eventos do pedido (só o que o
cliente vê; a marcação escondida do entregador nunca vira aviso) e o app só as lê: a aba
"Notificações" da barra inferior mostra o contador e abre a lista (decisão 020 A-1: a aba, sem sino
na barra de cima). Com o app aberto, o contador é buscado a cada 5 s; fora da Home, uma nova aparece
como aviso curto no topo. Na onda 5 os eventos vêm das operações de demonstração (ver
[docs/SIMULACOES.md](docs/SIMULACOES.md)); o Painel do entregador, a tela do ADM e o chat (onda 7)
usarão as mesmas notificações. O aviso toca o `notification_in` (duas notas de colher, 012).

**Avaliações (spec 019):** só quem **recebeu** o café avalia (o servidor confere; nos detalhes
aparece "Avaliar este café" ou "Só quem comprou pode avaliar."), com o selo "Comprou este café".
Uma avaliação por café e uma por pedido; avaliar de novo edita. O comentário tem até 250
caracteres como o cliente vê (um emoji conta 1: o servidor usa o pacote `characters`, aprovado na
019 A-2) e é sempre mostrado como texto. Pedido "entregue" com divergência escondida também pode
ser avaliado (019 A-1). A avaliação do pedido fica só para a loja (painel de ADM, onda 7).

**Inter telas (specs 003 e 004):** toda espera que bloqueia a tela mostra o café fumegante com a
frase do fluxo ("Entrando…", "Preparando seu cardápio…"); cada erro previsto tem a sua tela
animada (sem internet, fora do ar, algo deu errado, copo vazio) com "Tentar novamente" ou um
destino seguro, sem perder o carrinho. Catálogo: [docs/INTER_TELAS.md](docs/INTER_TELAS.md).

## 4. Design System

### Sons (onda 8)

Cada tela de animação tem o seu som, começando junto com a animação, e cada botão tem um toque
macio: o **timbre** diz onde você está (madeira do balcão na conta, porcelana no catálogo, gota no
carrinho, grãos na entrega, caneca no perfil, colher no pires no ADM, grãos mais fortes no painel do
entregador) e a **variação** diz o que você fez (primário, voltar, "+", "−", remover…). Os sons são
**gerados pelo projeto** a partir das receitas da prévia 04 (`packages/design_system/tool/sounds/`,
CC0) e tocados com o `audioplayers` no celular e com o **Web Audio** do navegador na web (liberado no primeiro toque, porque o iPhone bloqueia o resto; a carga é gradual, para não pesar em aparelhos intermediários). "Sons do app" fica no **Perfil** (ligado por padrão, guardado no
aparelho); o app respeita o silencioso do iPhone e não interrompe outra música. Trocar ou regerar um
som: [docs/ASSETS.md](docs/ASSETS.md#sons-onda-8-012). Um teste confere que cada som cai no seu marco
da animação (±50 ms).

### Transições (onda 8, bônus)

Avançar e voltar deslizam (a tela anterior recua e escurece de leve; no iOS, o movimento nativo com
o gesto), as confirmações sobem de baixo, entrar e sair da conta esmaece, e a foto do produto
**cresce** do card até os Detalhes. Cada troca toca um "whoosh" baixinho (um som por ação: o toque
do botão dá lugar a ele). Tudo respeita "reduzir movimento" e pode ser desligado
(`AppTransitions.enabled`). Tabela em [docs/ASSETS.md](docs/ASSETS.md#transições-entre-telas-onda-8-013-bônus).

### Tema

O padrão visual é a **prévia 04**: a prévia decide **como fica** (cores, desenho, movimento,
som) e as specs decidem **o que acontece**; onde a prévia está desatualizada (ex.: "Dinheiro"),
vale a spec. Os tokens nasceram dos estilos *Color Foundation* do Figma e foram ajustados à
prévia. Os componentes nunca usam hexadecimal: leem papéis semânticos com
`context.colors.<papel>` e as cores fixas das cenas (palco escuro, crema, fumaça, banner) com
`context.sceneColors.<papel>`. Feedback: `success` `#2E9E6A` e `danger` `#D6453D`; o selo
"Promo" fica `#ED5151`.

| Token | Claro | Escuro |
|---|---|---|
| `primary` | `#C67C4E` | `#C67C4E` |
| `primaryContainer` | `#F9F2ED` | `#3B2A20` |
| `background` | `#F9F9F9` | `#141110` |
| `surface` | `#FFFFFF` | `#211C19` |
| `textPrimary` | `#242424` | `#F5EDE8` |
| `textSecondary` | `#A2A2A2` | `#A89C94` |
| `border` | `#E3E3E3` | `#3D342E` |

- **Tipografia:** Sora — `display 32`, `headline 20`, `title 16`, `body 14`, `caption 12`, `price 18`...
- **Espaçamento:** 4 · 8 · 12 · 16 · 24 · 32 · 48 (margem lateral das telas = 24)
- **Raios:** 6 · 8 · 12 · 16 · 24

A tabela completa está em [docs/DESIGN_SYSTEM.md](docs/DESIGN_SYSTEM.md).

### Componentes

Cada componente fica em `packages/design_system/lib/src/components/<nome>/` com três arquivos:

| Arquivo | Papel |
|---|---|
| `<nome>_view_model.dart` | Dados e estado de uma instância, mais os callbacks delegados (`onPressed`, `onChanged`...) |
| `<nome>_factory.dart` | Cria as variantes válidas da prévia (`primary`, `addItem`, `size`...) |
| `<nome>_component.dart` | Widget que só desenha a ViewModel |

São **73 componentes**, criados onda a onda. A base (onda 1): **ActionButton**, **AppTextField**,
**SelectableChip**, **CategoryTabs**, **SegmentedControl**, **BottomNavBar**, **TopBar**,
**ProductCard**, **PromoBanner**, **FeatureBadge**, **QuantityStepper**, **CartItemTile**,
**ActionTile**, **SummaryRow**, **StepProgress**, **StatusCard**, **StateView**, **PaymentResult**,
**CoffeePass** e **AppMessage**; depois vieram os da conta (**Avatar**, **PasswordRules**,
**ProviderButton**, **CodeInput**, **StudyFooter**), do catálogo e da compra (**SearchBar**,
**ProductListTile**, **BeanCard**, **CartPanel**, **PixQrCode**, **CouponTile**…), do pedido
(**ProgressSteps**, **SimpleMap**, **RatingForm**, **NotificationTile**…), do perfil (**ProfileMug**,
**SavedCardTile**, **ShortcutRow**…), do ADM (**StatTile**, **BarChart**, **MoneySummaryCard**,
**HealthRow**, **UserRowTile**…), do entregador (**BigActionButton**, **DeliveryCard**,
**OutcomeSheet**) e do chat (**ChatBubble**, **ChatComposer**, **QuickReplies**). A tabela completa,
com onde cada um é usado, está em [docs/DESIGN_SYSTEM.md](docs/DESIGN_SYSTEM.md). O ActionButton tem
também as variantes **milk** (leite) e **glass** (vidro) da prévia, e a primitiva **CoffeeArt**
desenha o café visto de cima no lugar das fotos.

```dart
// Na ViewModel da cena
ActionButtonViewModel get buyButton => ActionButtonFactory.primary(
      label: 'Comprar agora',
      isEnabled: product.isAvailable,
      onPressed: buyNow, // Delegate: o botão não sabe o que acontece
    );

// Na View
ActionButtonComponent(viewModel: vm.buyButton)
```

### Sample App do Design System

`packages/design_system/example/` é um catálogo vivo (como um Storybook). Mostra todos os
tokens e todas as variantes e estados de cada componente, nos dois temas, chamando as mesmas
factories que o app usa.

## 5. Arquitetura — MVVM com cenas

Cada tela é uma **cena** em `lib/scenes/<cena>/` com cinco papéis:

| Arquivo | Responsabilidade |
|---|---|
| `<cena>_factory.dart` | `make()` cria Server, Coordinator e ViewModel, e devolve a View pronta |
| `<cena>_view.dart` | Interface. Só desenha e repassa eventos para a ViewModel |
| `<cena>_view_model.dart` | Estado e ações (`ChangeNotifier`). Recebe o Server e o Coordinator |
| `<cena>_coordinator.dart` | Navegação e mensagens |
| `<cena>_server.dart` | Protocolo do servidor (interface) e sua implementação |

```dart
// server → coordinator → viewModel(server, coordinator) → View(viewModel)
static Widget make() {
  final server = DefaultLoginServer(authRepository: deps.authRepository);
  final coordinator = DefaultLoginCoordinator();
  final viewModel = LoginViewModel(server: server, coordinator: coordinator);
  return LoginView(viewModel: viewModel);
}
```

### Fluxo de navegação

```mermaid
flowchart LR
  Launch{{Launch}} -->|sem conta lembrada| Onboarding
  Launch -->|conta lembrada| BoasVindas[Boas-vindas]
  Onboarding --> Login
  Login --> Cadastro
  Login --> Recuperar[Recuperar senha]
  BoasVindas -->|sessão vencida| Senha
  Login & Cadastro & BoasVindas & Senha --> Etapas{{Depois de entrar}}
  Etapas -->|termos novos| Termos[Aceite dos termos]
  Etapas -->|sem endereço| Endereco[Endereço]
  Etapas -->|cliente| Home
  Etapas -->|ADM| PainelADM[Painel de ADM]
  Etapas -->|entregador| PainelEnt[Painel do entregador]
  Home -->|card| Detalhes
  Home -->|aba Sacola| Pedido
  Home -->|banner| Promocoes[Promoções]
  Promocoes -->|Ver cafés| CafesPromo[Cafés da promoção]
  CafesPromo -->|toque| Detalhes
  Home & Detalhes -.->|ícone da sacola| Painel[Painel lateral]
  Painel -->|Ver carrinho completo| Pedido
  Detalhes -->|Comprar agora| Pedido
  Pedido -->|Fazer pedido| Resultado[Resultado do pagamento]
  Resultado -->|Acompanhar pedido| Detalhamento[Detalhamento do pedido]
  Detalhamento -->|Acompanhar pedido| Acompanhamento
  Detalhamento -->|Chat com o entregador| Chat
  Detalhamento -->|Avaliar pedido| Avaliar[Avaliar pedido]
  Resultado -->|Tentar outra forma| Pedido
  Pedido -->|Fazer pedido com Pix| Pix[Tela do Pix]
  Pix -->|pago, negado ou expirado| Resultado
  Acompanhamento --> Home
  Home -->|Foto| Perfil
  Perfil -->|Sair| Login
  PainelEnt -->|entrega aberta| Entrega[Entrega]
  Entrega --> Chat
```

O mapa completo, com o fluxo de dados de uma ação (diagrama de sequência) e o fluxo de compra, está em
[ARQUITETURA_E_PROCESSO.md](ARQUITETURA_E_PROCESSO.md#4-fluxos).

### Padrões de projeto aplicados

| Padrão | Onde |
|---|---|
| **MVVM** | Todas as cenas |
| **Factory** | `*Factory.make()` das cenas e factories dos componentes |
| **Coordinator** | Navegação fora da View e da ViewModel |
| **Delegate** | Callbacks das ViewModels de componente |
| **Strategy / Protocolo** | `ApiClient` (mock ou HTTP real), `SessionStore`, `RememberVault`, `*Server`; no servidor, as integrações simuladas trocáveis (e-mail, Google/Apple, carteiro, CEP) |
| **Fila de etapas** | `PostLoginRouter`: depois de entrar, aceite dos termos → endereço → Home |
| **Decorator** | `AuthorizedApiClient` adiciona o token a toda requisição |
| **Repository** | `AuthRepository`, `CatalogRepository`, `OrderRepository` |
| **Observer** | `CartStore`, `FavoritesStore`, `ThemeController` |
| **Singleton** | `AppDependencies.instance` (composition root) |
| **Composite** | `CategoryTabs` (feito de chips), `CartItemTile` (contém um stepper) |

Como o MVVM funciona aqui, com o exemplo completo da cena de Login: [ARQUITETURA_E_PROCESSO.md](ARQUITETURA_E_PROCESSO.md#2-mvvm-neste-projeto-as-cenas). Referência por onda: [docs/ARQUITETURA.md](docs/ARQUITETURA.md).

## 6. Contrato da API

O app consome uma API REST em JSON, atendida por um **servidor de demonstração separado do app**
(`server/`, Dart + Postgres, spec 002). O app só fala com ele pelo contrato abaixo. O simulador
em memória (`MockApiClient`) fica só para os testes, e os dois passam pela mesma bateria de
testes de contrato.

- **Fonte única:** [`packages/api_contract/openapi.yaml`](packages/api_contract/openapi.yaml)
  (OpenAPI 3.0.3) · **versão 1.6.0** (onda 7, fatias prontas: Painel de ADM, 024, 025, 026 e 027, Painel do entregador, 028, chat da entrega, 029, e perfil em análise e bloqueado, 030; antes, 1.5.0 da onda 6: perfil, edição e histórico de compras; antes, 1.4.0 da onda 5: mapa da entrega, detalhamento, cancelamento e reembolso, comprovante e nota, avaliações e notificações) · histórico em
  [docs/API_CHANGELOG.md](docs/API_CHANGELOG.md).
- **Endereço base:** `http://localhost:8080/v1` (web e iOS) · `http://10.0.2.2:8080/v1` (emulador Android).
- **Pagamento:** o resultado do cartão e do Pix vem do bloco de confirmação do gateway (simulado):
  [ver no contrato](docs/API.md#bloco-de-confirma%C3%A7%C3%A3o-do-gateway-de-pagamento-simulado).
- **Conta em análise ou bloqueada:** toda rota com sessão pode responder `403 account_under_review`
  ou `403 account_suspended` (030).
- **Autenticação:** `Authorization: Bearer <token>` em todas as rotas, menos as marcadas "não";
  o token vale 24 h (`SESSION_TTL_SECONDS`). A conta lembrada usa um lembrete à parte: na web, o
  cookie `cs_remember` (`HttpOnly`); no celular, no corpo da resposta, guardado no armazenamento
  seguro do aparelho.
- **Termos:** com uma versão nova publicada, as rotas com login respondem
  `403 terms_acceptance_required` até a conta aceitar (menos `/me`, o aceite e o logout).
- **Erro:** `{ "error": { "code", "message", "details"? } }` — códigos em [docs/API.md](docs/API.md#erros).
  O que o app mostra para cada código (loading, sem internet, fora do ar, copo vazio…):
  [docs/INTER_TELAS.md](docs/INTER_TELAS.md).
- **Moeda:** real (**R$**), número com 2 casas. **Datas:** UTC com `Z`. **Dados de demonstração:**
  Palmas-TO, loja na Praça dos Girassóis.
- Rotas **Simulado** existem só para a demonstração: [docs/SIMULACOES.md](docs/SIMULACOES.md).

| Método | Rota | Login | Usada por | Detalhe |
|---|---|---|---|---|
| GET | `/health` | não | Aviso de fora do ar (002/004) | [ver](docs/API.md#get-health) |
| POST | `/auth/login` | não | Login e tela de senha (`identifier` = e-mail ou usuário) | [ver](docs/API.md#post-authlogin) |
| POST | `/auth/register` | não | Cadastro | [ver](docs/API.md#post-authregister) |
| POST | `/auth/external` | não | "Continuar com Google/Apple" (comprovante simulado) | [ver](docs/API.md#post-authexternal) |
| POST | `/auth/remembered` | não (lembrete) | Launch (conta lembrada) | [ver](docs/API.md#post-authremembered) |
| POST | `/auth/resume` | não (lembrete) | Boas-vindas ("Entrar") | [ver](docs/API.md#post-authresume) |
| POST | `/auth/logout` | sim | Sair, Trocar de conta (esquece o aparelho) | [ver](docs/API.md#post-authlogout) |
| POST | `/auth/password/forgot` | não | Recuperar senha (pedir o código) | [ver](docs/API.md#post-authpasswordforgot) |
| POST | `/auth/password/reset` | não | Recuperar senha (código e senha nova) | [ver](docs/API.md#post-authpasswordreset) |
| GET | `/me` | sim | Launch, Home | [ver](docs/API.md#get-me) |
| PUT, DELETE | `/me/avatar` | sim | Cadastro (foto de perfil) | [ver](docs/API.md#put-meavatar) |
| GET | `/avatars/{id}` | não | Foto nas boas-vindas e na tela de senha | [ver](docs/API.md#get-avatarsid) |
| GET | `/legal` | não | Cadastro e aceite (versões vigentes) | [ver](docs/API.md#get-legal) |
| GET | `/legal/{type}` | não | Documento legal (termos, privacidade, créditos) | [ver](docs/API.md#get-legaltype) |
| POST | `/me/legal-acceptance` | sim | Aceite dos termos | [ver](docs/API.md#post-melegal-acceptance) |
| GET | `/cep/{cep}` | sim | Endereço (busca o CEP pelo servidor) | [ver](docs/API.md#get-cepcep) |
| PUT | `/me/address` | sim | Endereço (salvar) | [ver](docs/API.md#put-meaddress) |
| POST | `/me/address/locate`, `/me/address/preview` | sim | Cadastro de endereço: passo do mapa (1.4.0, 014-B) | [ver](docs/API.md#post-meaddresslocate-e-post-meaddresspreview) |
| GET | `/categories` | sim | Home (abas) | [ver](docs/API.md#get-categories) |
| GET | `/products?categoryId=&q=` | sim | Home (grade por categoria) | [ver](docs/API.md#get-products) |
| GET | `/products/{id}` | sim | Detalhes | [ver](docs/API.md#get-productsid) |
| GET | `/products/{id}/reviews?limit=&offset=` | sim | Detalhes (avaliações, "Ver mais") | [ver](docs/API.md#get-productsidreviews) |
| GET | `/me/favorites` | sim | Favoritos, Home (corações) | [ver](docs/API.md#get-mefavorites) |
| PUT, DELETE | `/me/favorites/{productId}` | sim | Coração nos Detalhes e nos Favoritos | [ver](docs/API.md#put-mefavoritesproductid) |
| GET | `/me/recommendation` | sim | Home (popup "Indicação do dia"; `204` sem indicação) | [ver](docs/API.md#get-merecommendation) |
| GET | `/catalog/products?q=&categoryId=&offset=` | sim | Busca e Catálogo | [ver](docs/API.md#get-catalogproducts) |
| GET | `/catalog/popular` | sim | Busca ("Mais pedidos") | [ver](docs/API.md#get-catalogpopular) |
| GET | `/promotions` | sim | Home (banner) e Promoções (022-A) | [ver](docs/API.md#get-promotions) |
| GET | `/promotions/{id}/products` | sim | "Ver cafés" da promoção (022-A) | [ver](docs/API.md#cupons-022-a) |
| GET | `/me/coupons` | sim | "Seus cupons" no pedido (022-A); "Meus cupons" no perfil, com o histórico de 90 dias e "Vence hoje" (1.5.0, 022-B) | [ver](docs/API.md#cupons-022-a) |
| PUT | `/me/coupons/{code}` | sim | "Salvar cupom" (022-A) | [ver](docs/API.md#cupons-022-a) |
| PUT, DELETE | `/me/cart/coupon` | sim | Aplicar, trocar e remover o cupom (022-A) | [ver](docs/API.md#cupons-022-a) |
| GET | `/me/cart?deliveryType=` | sim | Painel lateral e Pedido (carrinho da conta) | [ver](docs/API.md#get-mecart) |
| POST | `/me/cart/items` | sim | "+" e "Comprar agora" | [ver](docs/API.md#post-mecartitems) |
| PUT | `/me/cart/items/{lineId}` | sim | "Salvar alterações" da personalização (023) | [ver](docs/API.md#put-mecartitemslineid) |
| PATCH, DELETE | `/me/cart/items/{lineId}` | sim | Quantidade no painel e no pedido | [ver](docs/API.md#patch-mecartitemslineid) |
| GET | `/me/cards` | sim | Pedido (cartão salvo, mascarado) | [ver](docs/API.md#get-mecards) |
| POST | `/me/cards` | sim | "Adicionar cartão" (011-A, só demonstração) | [ver](docs/API.md#post-mecards) |
| GET | `/orders/{id}/pix` | sim | Tela do Pix (consulta; só lê) | [ver](docs/API.md#pix-015) |
| POST | `/orders/{id}/pix/renew` | sim | "Gerar novo Pix" | [ver](docs/API.md#pix-015) |
| POST | `/orders/{id}/pix/cancel` | sim | "Escolher outra forma de pagamento" | [ver](docs/API.md#pix-015) |
| POST | `/demo/orders/{id}/pix/settle` | ADM | Aba Demonstração: o banco responde o Pix agora (resultado sorteado) — **Simulado** | [ver](docs/API.md#pix-015) |
| POST | `/orders/quote` | sim | **Obsoleta desde a 1.3.0** (o resumo vem do carrinho) | [ver](docs/API.md#post-ordersquote) |
| POST | `/orders` | sim | Pedido ("Fazer pedido": o carrinho, pago no banco simulado; exige `Idempotency-Key`) | [ver](docs/API.md#post-orders) |
| GET | `/orders/{id}` | sim | Detalhamento e acompanhamento (só leitura; prazos da entrega aplicados na leitura) | [ver](docs/API.md#get-ordersid) |
| GET | `/orders/{id}/map` | sim | Acompanhamento: mapa da entrega (1.4.0, 008) | [ver](docs/API.md#get-ordersidmap) |
| POST | `/orders/{id}/received` | sim | Detalhamento: "Recebi meu café" (1.4.0, 016) | [ver](docs/API.md#detalhamento-e-encerramento-da-entrega-016) |
| POST | `/orders/{id}/door-seen` | sim | Detalhamento: a animação "Seu café está na porta!" já tocou (016) | [ver](docs/API.md#detalhamento-e-encerramento-da-entrega-016) |
| POST | `/demo/orders/{id}/courier`, `/demo/orders/{id}/review` | ADM | Aba Demonstração: marcação do entregador e decisão da análise até a 028/025 — **Simulado** | [ver](docs/API.md#detalhamento-e-encerramento-da-entrega-016) |
| POST | `/demo/deliveries/sweep` | ADM | Aba Demonstração: aplica os prazos da entrega — **Simulado** | [ver](docs/API.md#detalhamento-e-encerramento-da-entrega-016) |
| GET | `/orders/{id}/cancellation` | sim | Detalhamento: prévia do "Cancelar pedido" (1.4.0, 017) | [ver](docs/API.md#cancelar-pedido-e-reembolso-017) |
| POST | `/orders/{id}/cancel` | sim | Detalhamento: "Sim, cancelar" (017) | [ver](docs/API.md#cancelar-pedido-e-reembolso-017) |
| POST | `/orders/{id}/refund` | sim | Detalhamento: "Solicitar reembolso" (exige `Idempotency-Key`, 017) | [ver](docs/API.md#cancelar-pedido-e-reembolso-017) |
| POST | `/demo/orders/{id}/cancellation/settle` | ADM | Aba Demonstração: o banco confirma o cancelamento agora — **Simulado** | [ver](docs/API.md#cancelar-pedido-e-reembolso-017) |
| GET | `/orders/{id}/receipt` | sim | Detalhamento: "Baixar comprovante" (PDF, 1.4.0, 018) | [ver](docs/API.md#comprovante-e-nota-fiscal-de-demonstra%C3%A7%C3%A3o-018) |
| GET | `/orders/{id}/invoice`, `/invoice/pdf`, `/invoice/xml` | sim | Detalhamento: "Nota fiscal" (situação, DANFE e XML de demonstração, 018) | [ver](docs/API.md#comprovante-e-nota-fiscal-de-demonstra%C3%A7%C3%A3o-018) |
| GET | `/demo/nfce?chave=` | não | **Não utilizada pelo app**: página aberta pelo QR da NFC-e — **Simulado** | [ver](docs/API.md#comprovante-e-nota-fiscal-de-demonstra%C3%A7%C3%A3o-018) |
| PUT | `/me/reviews/products/{id}` | sim | Avaliar pedido e detalhes do café: avaliação do café (só quem recebeu; 1.4.0, 019) | [ver](docs/API.md#avalia%C3%A7%C3%B5es-dos-caf%C3%A9s-e-do-pedido-019) |
| PUT | `/orders/{id}/rating` | sim | Avaliar pedido: "Como foi o pedido?" (019) | [ver](docs/API.md#avalia%C3%A7%C3%B5es-dos-caf%C3%A9s-e-do-pedido-019) |
| PATCH | `/me` | sim | Editar perfil: nome e usuário (1.5.0, 010) | [ver](docs/API.md#perfil-e-hist%C3%B3rico-de-compras-010) |
| PUT | `/me/email` | sim | Editar perfil: trocar o e-mail (com a senha) | [ver](docs/API.md#perfil-e-hist%C3%B3rico-de-compras-010) |
| PUT | `/me/password` | sim | Editar perfil: alterar ou criar a senha (encerra as outras sessões) | [ver](docs/API.md#perfil-e-hist%C3%B3rico-de-compras-010) |
| GET | `/me/orders?cursor=&limit=` | sim | Perfil: histórico de compras (10 por vez) | [ver](docs/API.md#perfil-e-hist%C3%B3rico-de-compras-010) |
| DELETE | `/me/cards/{id}` | sim | Meus cartões: remover (1.5.0, 011-B) | [ver](docs/API.md#delete-mecardsid-011-b) |
| POST | `/me/data-export` | sim | Perfil: baixar meus dados (JSON, 1 por hora; 1.5.0, 021-B) | [ver](docs/API.md#meus-dados-e-excluir-conta-021-b) |
| GET | `/me/deletion` | sim | Excluir conta: o que apaga, o que guarda e o que impede | [ver](docs/API.md#meus-dados-e-excluir-conta-021-b) |
| POST | `/me/delete` | sim | Excluir conta (senha ou "EXCLUIR") | [ver](docs/API.md#meus-dados-e-excluir-conta-021-b) |
| GET | `/me/notifications?cursor=&limit=` | sim | Notificações: lista (20 por vez, 30 dias; 1.4.0, 020) | [ver](docs/API.md#notifica%C3%A7%C3%B5es-no-app-020) |
| GET | `/me/notifications/unread-count` | sim | Contador da aba "Notificações" (a cada 5 s) | [ver](docs/API.md#notifica%C3%A7%C3%B5es-no-app-020) |
| POST | `/me/notifications/{id}/read` | sim | Tocar numa notificação | [ver](docs/API.md#notifica%C3%A7%C3%B5es-no-app-020) |
| POST | `/me/notifications/read-all` | sim | "Marcar todas como lidas" | [ver](docs/API.md#notifica%C3%A7%C3%B5es-no-app-020) |
| POST | `/demo/pix/{orderId}/expiring` | ADM | Aba Demonstração: aviso "Seu Pix expira em 2 minutos" agora (020) — **Simulado** | [ver](docs/API.md#notifica%C3%A7%C3%B5es-no-app-020) |
| POST | `/demo/orders/{id}/advance` | ADM | Aba Demonstração: avança uma etapa (saiu do acompanhamento do cliente na 024) — **Simulado** | [ver](docs/API.md#post-demoordersidadvance) |
| POST | `/demo/inter-screens` | ADM | Aba Demonstração: força uma inter tela de erro para todos os clientes e entregadores, nunca para o ADM (o app recebe pelo contador de notificações) — **Simulado** | [ver](docs/API.md#post-demointer-screens) |
| POST | `/demo/reset` | chave ou ADM | Aba Demonstração: "Restaurar os dados" (a sessão do ADM acaba junto) — **Simulado** | [ver](docs/API.md#post-demoreset) |
| GET | `/demo/inbox?to=` | não | Recuperar senha (aviso "Caixa de demonstração") — **Simulado** | [ver](docs/API.md#get-demoinbox) |
| POST | `/demo/legal/{type}/publish` | chave ou ADM | Aba Demonstração: publica versão nova dos termos — **Simulado** |
| GET | `/admin/dashboard` | ADM | Painel de ADM: os quatro índices do dia (1.6.0, 024) | [ver](docs/API.md#painel-de-adm-024) |
| GET | `/admin/orders?filter=&status=&cursor=` | ADM | Pedidos do ADM (do dia, em aberto, todos; 20 por vez) | [ver](docs/API.md#painel-de-adm-024) |
| GET | `/admin/orders/{id}` | ADM | Detalhe do pedido, só leitura (cliente, marcação do entregador, análise, etapas) | [ver](docs/API.md#painel-de-adm-024) |
| GET | `/admin/audit?from=&to=&adminId=&type=&cursor=` | ADM | Registro de ações (mais novo primeiro, 20 por vez) | [ver](docs/API.md#painel-de-adm-024) |
| GET | `/admin/demo` | ADM | Mostra a aba Demonstração só com `DEMO_MODE=true` | [ver](docs/API.md#painel-de-adm-024) | [ver](docs/API.md#post-demolegaltypepublish) |
| GET, POST, PUT, DELETE | `/admin/products`, `/admin/products/{id}` | ADM | Cardápio: criar, editar, indisponível, arquivar; excluir só o nunca vendido (1.6.0, 025) | [ver](docs/API.md#painel-de-adm-opera%C3%A7%C3%A3o-025) |
| PUT | `/admin/products/{id}/image` | ADM | Foto do produto (JPG ou PNG até 5 MB), servida em `GET /product-images/{id}` | [ver](docs/API.md#painel-de-adm-opera%C3%A7%C3%A3o-025) |
| GET | `/admin/beans` | ADM | Grãos para o formulário do produto (025) | [ver](docs/API.md#painel-de-adm-opera%C3%A7%C3%A3o-025) |
| GET, POST, PUT | `/admin/categories`, `/admin/extras` | ADM | Categorias e adicionais (preço, custo, limite, disponível) | [ver](docs/API.md#painel-de-adm-opera%C3%A7%C3%A3o-025) |
| GET, POST, PUT | `/admin/promotions`, `/admin/coupons` | ADM | Promoções e cupons com compatibilidade; cupom usado travado | [ver](docs/API.md#painel-de-adm-opera%C3%A7%C3%A3o-025) |
| GET, PUT | `/admin/fees` | ADM | Taxas de entrega e de cancelamento (o `PUT` pede `X-Admin-Password`) | [ver](docs/API.md#painel-de-adm-opera%C3%A7%C3%A3o-025) |
| GET, POST, PUT | `/admin/users`, `/admin/users/{id}` e as ações (`password-reset`, `unlock`, `suspend`, `reactivate`, `review`, `review/end`, `role`) | ADM | Usuários: ficha, suporte, suspensão, análise (030) e papéis; as sensíveis pedem `X-Admin-Password` (026) | [ver](docs/API.md#painel-de-adm-pessoas-026) |
| GET | `/admin/couriers`, `/admin/couriers/{id}` | ADM | Entregadores com os contadores (026) | [ver](docs/API.md#painel-de-adm-pessoas-026) |
| GET, POST, DELETE | `/admin/ratings` e as ações (`block`, `unblock`, `feature`) | ADM | Moderação das avaliações (026) | [ver](docs/API.md#painel-de-adm-pessoas-026) |
| GET, POST | `/admin/reviews`, `/admin/reviews/{orderId}`, `.../decision` | ADM | Fila de revisão e decisão com nota (a primeira vale) | [ver](docs/API.md#painel-de-adm-opera%C3%A7%C3%A3o-025) |
| GET | `/courier/available`, `/courier/deliveries`, `/courier/history` | Entregador | Disponíveis (sem dados pessoais), minhas entregas e histórico (028) | [ver](docs/API.md#painel-do-entregador-028) |
| POST | `/courier/deliveries/{id}/take`, `.../return`, `.../marks`, `/courier/trip/start`, `/courier/position` | Entregador | Pegar (até 3), devolver, marcações idempotentes, iniciar a viagem e o GPS (028) | [ver](docs/API.md#painel-do-entregador-028) |
| POST | `/admin/orders/{id}/courier` | ADM | Designar ou redesignar o entregador (028) | [ver](docs/API.md#painel-do-entregador-028) |
| GET, POST | `/orders/{id}/chat`, `.../chat/messages` | Cliente | Chat da entrega do pedido (029) | [ver](docs/API.md#chat-da-entrega-029) |
| GET, POST | `/courier/deliveries/{id}/chat`, `.../chat/messages` | Entregador | Chat com o cliente, com respostas rápidas (029) | [ver](docs/API.md#chat-da-entrega-029) |
| GET | `/admin/chats`, `/admin/chats/{orderId}` | ADM | Leitura dos chats, auditada (029) | [ver](docs/API.md#chat-da-entrega-029) |
| GET | `/admin/dashboard/summary`, `/admin/dashboard/rankings`, `/admin/dashboard/regions` | ADM | Dashboard do período (`today`, `7d`, `30d` ou `custom` com `from`/`to`): resumo e lucro, rankings e regiões por bairro (027) | [ver](docs/API.md#painel-de-adm-monitoramento-027) |
| GET | `/admin/status` | ADM | Status do servidor: serviços, números e erros das últimas 24 h por código (027) | [ver](docs/API.md#painel-de-adm-monitoramento-027) |

## 7. Estrutura de pastas

```
.
├── ARQUITETURA_E_PROCESSO.md   # Como o projeto funciona (camadas, MVVM, fluxos, spec-kit)
├── CLAUDE.md                   # Regras de trabalho para o agente (branch dev, README prevalece…)
├── lib/
│   ├── main.dart               # Inicializa sessão, sons e o CoffeeApp
│   ├── app/                    # Composition root (AppDependencies), AppNavigator, CoffeeApp,
│   │   ├── inter_screens/      #   loading e erros previstos (004), PostLoginRouter, sessão vencida
│   │   ├── notifications/      #   contador, aviso curto no topo e destinos (020)
│   │   ├── location/           #   GPS do entregador (028)
│   │   ├── sound/              #   audioplayers, "Sons do app", som de transição (012/013)
│   │   └── transitions/        #   barra da busca que sobe (031)
│   └── scenes/                 # 59 cenas: <cena>_factory/_view/_view_model/_coordinator/_server
├── packages/
│   ├── design_system/
│   │   ├── lib/src/foundations/  # Cores, tipografia, espaçamento, tema (com as transições)
│   │   ├── lib/src/primitives/   # ProductImage (com Hero), RatingLabel, CoffeeArt…
│   │   ├── lib/src/components/   # 73 componentes (ViewModel + Factory + Component)
│   │   ├── lib/src/animations/   # 19 animações de estado com linha do tempo de marcos (003)
│   │   ├── lib/src/sound/        # Porta AppSounds, SoundZone, catálogo dos sons (012)
│   │   ├── lib/src/transitions/  # AppTransitions (013)
│   │   ├── assets/sounds/        # 94 sons gerados + manifest.json
│   │   ├── tool/sounds/          # Gerador dos sons (receitas da prévia 04)
│   │   └── example/              # Sample App do Design System
│   ├── api_contract/           # openapi.yaml, validador e a bateria única de testes (Dart puro)
│   └── core/
│       ├── lib/src/api/          # ApiClient, HttpApiClient, AuthorizedApiClient, MockApiClient (só testes)
│       ├── lib/src/models/       # User, Product, Order…
│       ├── lib/src/repositories/ # Um repositório por área (auth, catálogo, pedidos, ADM, entregador, chat…)
│       ├── lib/src/session/      # SessionStore e RememberVault (conta lembrada)
│       └── test/contract/        # A bateria do contrato contra o simulador e, por HTTP, contra o servidor
├── server/                     # Servidor de demonstração (Dart + shelf + Postgres), separado do app
│   ├── bin/                    # server.dart (sobe), migrate.dart, reset.dart
│   ├── lib/src/                # Um pasta por domínio: auth, catalog, cart, orders, payments, map,
│   │                           #   fiscal, notifications, admin, courier, chat, privacy, demo, http…
│   ├── migrations/             # 26 migrações SQL (001_base … 026_demo_inter_screens)
│   ├── tool/                   # pg_local.ps1 / pg_local.sh (Postgres portátil, sem administrador)
│   └── test/                   # Unidade, integração e a bateria do contrato contra o handler
├── specs/                      # 31 specs do spec-kit + ONDAS.md (ordem de implementação)
├── .specify/                   # Constitution (2.3.0), templates e scripts do spec-kit
├── .claude/skills/             # Skills do projeto: spec-kit, /linha-do-tempo, /ondas-specs,
│                               #   /ambiente-dev e as prévias visuais 01–04
├── test/                       # Testes das ViewModels e do app, com fakes
├── assets/images/              # Fotos opcionais (sem elas, CoffeeArt)
└── docs/                       # API, Arquitetura, Design System, Inter telas, Assets, Simulações, Créditos
```

## 8. Como rodar

Pré-requisito: **Flutter 3.27** ou mais novo. O app busca todos os dados no **servidor de
demonstração** (seção 8): suba o servidor antes.

```bash
# Gera as pastas de plataforma (android/, ios/, web/) sem sobrescrever lib/ e test/
flutter create --platforms=android,ios,web .
flutter pub get
flutter run -d chrome                         # API padrão: mesmo host da página, porta 8080
```

Onde o app procura a API (`lib/app/api_config.dart`):

| Situação | Endereço |
|---|---|
| Web (padrão) | `http://<host da página>:8080/v1` |
| Emulador Android (padrão) | `http://10.0.2.2:8080/v1` |
| Outras plataformas (padrão) | `http://localhost:8080/v1` |
| Escolher outro servidor | `flutter run --dart-define=API_BASE_URL=http://HOST:8080/v1` |
| Sem servidor (simulador em memória) | `flutter run --dart-define=USE_MOCK_API=true` |

**Painel do entregador no celular (028):** as pastas `android/` e `ios/` não ficam no git. Depois do
`flutter create`, acrescente as permissões de localização: no `android/app/src/main/AndroidManifest.xml`,
`<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>` e
`<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>`; no `ios/Runner/Info.plist`,
a chave `NSLocationWhenInUseUsageDescription` com o texto "Usamos sua localização só durante as entregas,
para guiar você e mostrar ao cliente onde o pedido está.". No navegador nada disso é preciso: o painel usa a
posição simulada.

Sample App do Design System:

```bash
cd packages/design_system/example
flutter create --platforms=android,ios,web .
flutter run
```

**Imagens (opcional):** coloque fotos em `assets/images/` com os nomes listados em
[assets/images/README.md](assets/images/README.md). Sem elas, o app desenha o café visto de cima
(`CoffeeArt`), como na prévia 04.

## 9. Servidor de demonstração

O servidor (`server/`, spec 002) é um programa **separado do app**: Dart + `shelf` + **Postgres**,
atendendo o contrato 1.6.0 (seção 5). Os dados de demonstração ficam em Palmas-TO, com preços em
R$ e a loja na Praça dos Girassóis. Nada pede administrador. Pacotes do servidor: `shelf`,
`shelf_router`, `postgres`, `bcrypt`, `crypto`, `http` (ViaCEP, 014-A), `qr` (o QR Code do Pix,
015; constitution 2.2.0) e `characters` (comentário das avaliações contado como o cliente vê, 019
A-2). O app não ganhou pacote para o Pix. Na onda 5, o app ganhou `flutter_map` e `latlong2` (mapa
da entrega, 008 A-1) e `share_plus` (salvar o comprovante e a nota, 018 A-2).

**Pré-requisitos:** Flutter/Dart (o mesmo do app) e o **PostgreSQL 16+**. Sugestão sem
administrador: o zip de binários do PostgreSQL extraído em `%USERPROFILE%\tools\pgsql`
(`~/tools/pgsql` no macOS/Linux). A skill `/ambiente-dev` lista, confere e instala.

```bash
cd server
cp .env.example .env            # troque DATABASE_PASSWORD (e defina DEMO_RESET_KEY, se quiser o reset pela API)
dart pub get

# Postgres portátil (dados em ~/tools/pgdata): cria o usuário "coffee", os bancos coffee_shop e coffee_test
powershell -ExecutionPolicy Bypass -File tool/pg_local.ps1 init     # Windows (uma vez)
powershell -ExecutionPolicy Bypass -File tool/pg_local.ps1 start    # start | stop | status
# macOS/Linux: sh tool/pg_local.sh init | start | stop | status

dart run bin/server.dart        # migra, aplica o seed se o banco estiver vazio e sobe em :8080
```

Ao subir, o terminal mostra `Coffee Shop API 1.6.0 em http://0.0.0.0:8080/v1` (a versão do contrato). Sem banco, o
servidor sai com código 1 e a mensagem "Banco de dados indisponível em HOST:PORTA".

| Ação | Comando |
|---|---|
| Só migrar | `dart run bin/migrate.dart` |
| Restaurar o banco ao seed (apaga pedidos e sessões) | `dart run bin/reset.dart` |
| Restaurar pela API (só com `DEMO_MODE=true`) | `POST /v1/demo/reset` com o cabeçalho `X-Demo-Key: <DEMO_RESET_KEY>`, ou pela aba Demonstração do Painel de ADM |
| Ver o loading (004) com atraso artificial | `SERVER_DEBUG_DELAY_MS=1500` no `.env` (só com `DEMO_MODE=true`) |

**Contas de demonstração:** Ana, Bia Google, Caio Apple, Davi Sem Endereço, ADM (`admin`, 024), entregador (`entregador`, 028), `cliente_analise` e `cliente_bloqueado` (030) (tabela na seção 2). As operações `/demo/*` exigem a sessão de ADM desde a 024 (menos `/demo/inbox` e `/demo/nfce`, que o cliente abre, e `/demo/reset` e `/demo/legal/*/publish`, que também aceitam a chave).
5 senhas erradas bloqueiam a conta por 15 minutos, somando as tentativas pelo e-mail e pelo
usuário; o mesmo IP tem limites próprios (login 20 em 15 min, recuperação 10 em 15 min, cadastro
10 por hora). As variáveis estão em [server/.env.example](server/.env.example); o `.env` fica fora
do git. Variáveis da onda 2:

| Variável | Padrão | Para quê |
|---|---|---|
| `SESSION_TTL_SECONDS` | `86400` | Validade da sessão (vale mais que `SESSION_TTL_HOURS`). Use `120` para ver a tela de senha da conta lembrada |
| `REMEMBER_TTL_DAYS` | `30` | Validade da conta lembrada no aparelho |
| `COOKIE_SECURE` | `false` | `true` só com o servidor em `https` |
| `MAILER` | `demo` | `demo`: código na caixa de demonstração e no terminal; `smtp`: esqueleto, não grava na caixa |
| `EXTERNAL_AUTH` | `simulated` | Google/Apple simulados; `real` fica para a implementação real |
| `CEP_PROVIDER` | `viacep` | `viacep`: consulta real e gratuita, com cache de 30 dias; `simulated`: sem internet |
| `RECOMMENDATION_CHANCE` | `0.25` | Onda 3: chance (0 a 1) de o app mostrar o popup da indicação do dia; `1` mostra sempre, `0` nunca. Fora da faixa, o servidor não sobe |
| `PAYMENT_SIMULATION` | `scenarios` | Onda 4: `scenarios` usa os produtos de demonstração do pagamento; `random` sorteia tudo |
| `PAYMENT_APPROVAL_RATE` | `0.8` | Onda 4: chance (0 a 1) de o banco simulado aprovar um café comum |
| `PAYMENT_DELAY_MS` | `1000-3000` | Onda 4: espera do banco simulado (faixa ou número, 0 a 10000 ms) |
| `PAYMENT_TIMEOUT_MS` | `15000` | Onda 4: tempo limite do banco; sem resposta, o valor é estornado |
| `PIX_EXPIRY_SECONDS` | `600` | Onda 4 (015): prazo do Pix; use `30` para ver a expiração |
| `PIX_SETTLE_SECONDS` | `5-15` | Onda 4 (015): quando o banco simulado responde ao Pix (faixa ou número, 0 a 600 s) |
| `MAP_PROVIDER` | `osm` | Onda 5 (008): `osm` usa OSRM, Nominatim e as imagens do OpenStreetMap; `simulated` usa sempre o mapa simplificado (sem internet) |
| `MAP_ROUTE_URL`, `MAP_GEOCODE_URL`, `MAP_TILE_URL` | servidores públicos | Onda 5 (008): endereços dos serviços; `MAP_TILE_URL` vazio = sem imagens |
| `MAP_CONTACT` | vazio | Onda 5 (008): contato que vai no `User-Agent` (pedido pelas regras de uso do OpenStreetMap) |
| `MAP_TIMEOUT_MS`, `MAP_CACHE_DAYS` | `5000`, `30` | Onda 5 (008): espera dos serviços e validade do cache do trajeto |
| `DELIVERY_CONFIRM_TIMEOUT_MIN`, `DELIVERY_SWEEP_SECONDS` | `60`, `30` | Onda 5 (016): prazo das confirmações da entrega e intervalo da varredura |
| `FISCAL_ISSUER`, `FISCAL_RETRY_SECONDS` | `simulated`, `30` | Onda 5 (018): emissor da NFC-e (só o simulado) e intervalo para tentar de novo as notas em processamento |

**Cupons de demonstração (022-A):** toda conta nova (e Bia, Caio e Davi) recebe o `BEMVINDO10`
(10% no primeiro pedido, 30 dias). Os outros, um por caso:

| Código | Regra | Caso |
|---|---|---|
| `CAFE10` | 10% nos produtos, em pedidos a partir de R$ 20,00 | percentual com mínimo |
| `MENOS5` | R$ 5,00 de desconto nos produtos | valor fixo |
| `LEVE2` | 50% no Caffe Mocha e no Flat White (promoção "Leve 2, pague 1", banner) | cafés específicos |
| `VENCIDO` | 15%, terminou ontem | expirado |
| `EMBREVE` | 15%, começa daqui a 7 dias | ainda não começou |
| `BEMVINDO10` | 10% no primeiro pedido, 30 dias, só da conta | boas-vindas (Bia, Caio, Davi e toda conta nova) |

Dez códigos inválidos em 1 hora bloqueiam novas tentativas por 15 minutos (os cupons salvos
continuam funcionando). Detalhes em [docs/SIMULACOES.md](docs/SIMULACOES.md#cupons-022-a).

**Pagamento de demonstração (Simulado):** **Caffe Mocha** e **Americano** sempre aprovam,
**Mocha Fusi** sempre recusa e **Caffe Panna** aprova e é estornado; os demais aprovam em 80% das
vezes. A Ana tem o cartão **Visa final 4242** salvo; qualquer código de 3 ou 4 dígitos serve. Para
cadastrar outro (011-A, só demonstração, sem banco): "Adicionar cartão" no pagamento, com os números
de teste `4242 4242 4242 4242` (Visa), `5555 5555 5555 4444` (Mastercard), `6362 9700 0045 7013`
(Elo) ou `3782 822463 10005` (outra), qualquer nome, validade futura e código; até 5 por conta
(detalhes em [docs/SIMULACOES.md](docs/SIMULACOES.md)). O número completo e o código nunca são
gravados.
Nada é cobrado. Detalhes e como trocar por um banco real: [docs/SIMULACOES.md](docs/SIMULACOES.md#pagamento-007).

**Mapa e taxa de entrega (008):** o acompanhamento mostra o mapa real (OpenStreetMap) com o
trajeto e o entregador, atualizado a cada 5 s. Se o serviço de mapa não responder, aparece o mapa
simplificado, sem erro. A taxa de entrega é pela distância: R$ 5,00 até 3 km, + R$ 1,00 por km,
teto R$ 15,00. Detalhes: [docs/SIMULACOES.md](docs/SIMULACOES.md#mapa-da-entrega-008).

**Detalhamento do pedido (016):** depois do pagamento, "Acompanhar pedido" abre o detalhamento
(barras das etapas, itens com ml e personalização, resumo e cartão mascarado), que leva ao mapa.
Na porta, toca "Seu café está na porta!" e aparece "Recebi meu café". O entregador e o ADM ainda
não têm tela: as marcações deles são operações de demonstração. Detalhes:
[docs/SIMULACOES.md](docs/SIMULACOES.md#encerramento-da-entrega-016).

**Cancelar pedido (017):** no detalhamento, "Cancelar pedido" aparece até "Aguardando
entregador". Antes do preparo volta 100% dos produtos; depois, ficam retidos 10% (taxa de
cancelamento). A taxa de entrega não volta, e o cupom usado volta para a carteira. O reembolso
tem dois passos: o banco simulado confirma o cancelamento e o cliente toca em "Solicitar
reembolso". A tela do pedido avisa as regras e leva às "Políticas de cancelamento e reembolso".
Detalhes: [docs/SIMULACOES.md](docs/SIMULACOES.md#cancelamento-e-reembolso-017).

**Comprovante e NFC-e de demonstração (018):** com o pagamento aprovado, o servidor emite uma
NFC-e **simulada** (modelo 65, sem SEFAZ, emitente fictício, chave de 44 dígitos, QR para uma
página de demonstração) e gera o comprovante, o DANFE e o XML, todos marcados "SEM VALOR FISCAL —
DOCUMENTO DE DEMONSTRAÇÃO". Cancelar o pedido cancela a nota. **Decisão técnica:** o pacote `pdf`
aprovado não instala junto do `qr ^4` usado pelo Pix; em vez de rebaixar o QR, o servidor usa um
gerador de PDF pequeno próprio (`server/lib/src/fiscal/simple_pdf.dart`), sem dependência nova.
No app, o `share_plus` salva ou compartilha no celular; na web, o arquivo baixa por link. O que a
emissão real exige e como trocar: [docs/SIMULACOES.md](docs/SIMULACOES.md#comprovante-e-nfc-e-simulada-018).

**CEP (ViaCEP e plano B):** o app nunca chama o serviço de CEP; o servidor consulta o ViaCEP e
guarda o resultado por 30 dias. Se o ViaCEP não responder em 5 s, o servidor aceita o CEP pela
faixa de Palmas (77000-000 a 77299-999) e a pessoa digita a rua e o setor. Detalhes e como trocar
de serviço: [docs/SIMULACOES.md](docs/SIMULACOES.md).

**Ver a onda 2 na tela:** recuperação de senha pela caixa de demonstração; versão nova dos termos
com `POST /v1/demo/legal/terms/publish` (cabeçalho `X-Demo-Key: <DEMO_RESET_KEY>`); conta lembrada
fechando e abrindo a aba.

**Docker (só sugestão, não é necessário):** `server/docker-compose.yml` sobe um Postgres 16 com
as mesmas variáveis, no lugar do portátil.

**Celular na mesma rede (pelo navegador, via link):** o servidor escuta em todas as interfaces
(`0.0.0.0`) e o CORS aceita páginas em `localhost`/`127.0.0.1` e em endereços da **rede local**
(10.x.x.x, 172.16–31.x.x, 192.168.x.x); endereços da internet continuam recusados. Sirva o app na
rede e abra no celular `http://<IP do computador>:5000` (a API é achada sozinha, no mesmo IP,
porta 8080):

```bash
flutter run -d web-server --web-hostname 0.0.0.0 --web-port 5000
```

O firewall do Windows precisa permitir conexões de entrada nas portas 5000 e 8080 (rede
privada). App instalado no aparelho: `--dart-define=API_BASE_URL=http://<IP do computador>:8080/v1`.

## 10. Testes

Situação em 2026-12-06: **1.553 testes, todos passando**; a esteira completa roda 1.881 (com os 328 da bateria do contrato por HTTP) em cerca de 10 min.

| Suíte | Onde | Testes | O que cobre |
|---|---|---|---|
| Servidor | `server/` | 621 | Unidade, integração com Postgres, a bateria do contrato contra o handler, corridas e prazos, e os portões de textos maliciosos (74) e acesso negado (14) |
| Core | `packages/core` | 427 | Simulador, repositórios, `HttpApiClient` e a bateria do contrato |
| App | raiz | 365 | ViewModels das cenas com *fakes*, inter telas, sons e transições, e 50 fluxos de ponta a ponta (`test/e2e/`, com o servidor de teste) |
| Design System | `packages/design_system` | 117 | Componentes, animações, sincronia som × animação, transições |
| Contrato | `packages/api_contract` | 23 | Validador do `openapi.yaml` |

```bash
flutter analyze
flutter test                          # ViewModels e inter telas (loading, catálogo, prioridade, sem internet)
cd packages/design_system && flutter test  # animações de estado, StateView, resultado do pagamento
cd packages/core && flutter test      # simulador + bateria do contrato + HttpApiClient
cd packages/api_contract && dart test # validador do contrato
cd server && dart test                # servidor: unidade, integração e a bateria do contrato
```

- A **bateria do contrato** é uma só (`packages/api_contract/lib/src/contract_suite.dart`) e roda
  contra o simulador, contra o handler do servidor (com o banco `coffee_test`) e, com o servidor
  de pé, por HTTP:
  `flutter test test/contract/server_contract_test.dart --dart-define=CONTRACT_BASE_URL=http://localhost:8080/v1 --dart-define=CONTRACT_DEMO_KEY=<DEMO_RESET_KEY>`
  (em `packages/core`).
- Nenhum teste do app nem do `core` precisa de servidor. Sem Postgres, os testes do `server/`
  que pedem banco ficam pulados ("Postgres não disponível").

**Nas ondas 3 a 6** ficam só os testes que mostram que o app não quebrou (ViewModels, contrato e
componentes montando); os testes de ponta a ponta e os mais robustos foram deixados para a
**onda 9**, com a esteira (009) (decisão do dono, 2026-12-04; antes, onda 7), e **foram feitos** nela (2026-12-06). O teste de sincronia
som × animação (009 FR-006) entrou na onda 8, com a 012.

Os testes trocam o Server e o Coordinator reais por *fakes*, o que só é possível porque as
ViewModels dependem de interfaces.

### Esteira de testes (onda 9, spec 009)

Um comando roda **tudo**, na ordem, com um servidor de teste próprio, e diz onde quebrou:

```bash
powershell -NoProfile -ExecutionPolicy Bypass -File tool/esteira.ps1   # Windows
./tool/esteira.sh                                                       # Linux e macOS
# opções: -Etapa e2e (só uma etapa) · -Repetir 10 (procura falhas intermitentes)
#         -Etapa servico-real (mapa e CEP de verdade, só à mão)
```

- **Precisa** do Postgres de pé (o mesmo do `server/.env`); a esteira cria o banco `coffee_esteira`
  e sobe o servidor numa porta livre, com os sorteios fixos e uma chave de reset nova a cada rodada
  ([docs/SIMULACOES.md](docs/SIMULACOES.md#esteira-de-testes-009-onda-9)). O script não lê o `.env`.
- **Etapas**: análise → Design System → core → api_contract → servidor → textos maliciosos → acesso
  negado → contrato por HTTP → app → **ponta a ponta** (fluxos do cliente, do ADM e do entregador
  em `test/e2e/`).
- **Relatório** em `build/esteira/relatorio.md` (e `.json`): cada etapa com resultado e tempo, e cada
  falha com o nome do teste, ou "Fluxo X, passo Y".
- **Portões lidos do contrato**: todo campo de texto de toda rota recebe os textos maliciosos, e toda
  rota é chamada sem login e com o papel errado. Uma rota nova sem regra faz a esteira falhar.
- **GitHub Actions** (`.github/workflows/esteira.yml`): roda a cada push na `dev` e em todo PR para a
  `main`; o resultado aparece no commit e no selo do topo. Pela aba Actions dá para rodar à mão,
  com repetições.

## 11. Processo de desenvolvimento

O projeto é desenvolvido com o **spec-kit 1.4.5** (desenvolvimento guiado por especificação), com o
Claude Code como agente e o dono do repositório como quem decide. Explicação completa em
[ARQUITETURA_E_PROCESSO.md](ARQUITETURA_E_PROCESSO.md#6-processo-de-desenvolvimento-com-o-spec-kit).

- **Constitution** (`.specify/memory/constitution.md`, versão **2.3.0**): 10 princípios checados em
  todo plano (camadas, cenas MVVM, tokens e prévia 04, componentes, servidor mock como única fonte de
  dados, contrato primeiro, integrações simuladas, segurança, testabilidade, dependências mínimas).
- **Specs** em `specs/`: a numeração é só a ordem em que foram escritas; a **ordem de implementação**
  está em [specs/ONDAS.md](specs/ONDAS.md).
- **Ciclo de cada spec**: `/speckit-specify` → `/speckit-clarify` → `/speckit-plan` →
  `/speckit-tasks` → `/speckit-analyze` → **aprovação do dono** → `/speckit-implement` → teste do
  dono → commit na `dev`, com o README e a linha do tempo atualizados.
- **Branches**: todo trabalho na **`dev`**; a `main` só recebe **pull request `dev` → `main`**, e o
  merge é sempre do dono.
- **Regras**: o README prevalece; divergências e decisões importantes são perguntadas ao dono;
  implementar só com aprovação explícita; segredos do `server/.env` ficam fora do git.

| Skill | Para quê |
|---|---|
| `/speckit-*` | O ciclo do spec-kit (specify, clarify, plan, tasks, analyze, implement, checklist, converge, constitution) |
| `/ondas-specs` | Reanalisar as ondas, encaixar uma spec nova e achar incompatibilidades entre specs |
| `/linha-do-tempo` | Mostrar o histórico ou registrar um passo (`/linha-do-tempo adicionar: …`) |
| `/visual-nao-implementado-04` | Abrir a prévia visual vigente (telas, animações e a mesa de sons) |
| `/ambiente-dev` | Listar, conferir, instalar ou remover o que a máquina precisa, sem administrador |

Feature ativa do spec-kit: `.specify/feature.json` (fora do git, vale só para a máquina). Numa
máquina nova, crie-o com `{ "feature_directory": "specs/<pasta-da-feature>" }`. Os scripts são
PowerShell (`.specify/scripts/powershell`); em Mac ou Linux, instale o PowerShell ou rode
`specify init --here --integration claude --script sh`.

## 12. Documentação

| Documento | Conteúdo |
|---|---|
| [ARQUITETURA_E_PROCESSO.md](ARQUITETURA_E_PROCESSO.md) | Camadas, MVVM nas cenas e nos componentes, fluxos (dados, navegação, compra, servidor) e o processo com o spec-kit |
| [docs/ARQUITETURA.md](docs/ARQUITETURA.md) | Referência técnica por onda: sessão, pós-login, carrinho, pagamento, mapa, ADM, entregador, sons, transições |
| [docs/DESIGN_SYSTEM.md](docs/DESIGN_SYSTEM.md) | Tokens (cores, tipografia, espaçamento, raios) e a tabela de todos os componentes |
| [docs/ASSETS.md](docs/ASSETS.md) | Animações, ilustrações, sons e transições: catálogo, como trocar e como regerar |
| [docs/INTER_TELAS.md](docs/INTER_TELAS.md) | Loading e erros previstos: código do contrato → tela, texto e ação |
| [docs/API.md](docs/API.md) | Todas as rotas com exemplos, erros e regras |
| [docs/API_CHANGELOG.md](docs/API_CHANGELOG.md) | Versões do contrato (1.0.0 → 1.6.0) |
| [packages/api_contract/openapi.yaml](packages/api_contract/openapi.yaml) | O contrato legível por máquina (fonte única) |
| [docs/SIMULACOES.md](docs/SIMULACOES.md) | Tudo o que é simulado (banco, Pix, NFC-e, e-mail, Google/Apple, mapa), contas de demonstração e como trocar por real |
| [docs/CREDITOS.md](docs/CREDITOS.md) | Créditos de sons, mapa e fontes |
| [docs/CONSTITUTION_ESBOCO.md](docs/CONSTITUTION_ESBOCO.md) | O primeiro esboço dos princípios (histórico) |
| [.specify/memory/constitution.md](.specify/memory/constitution.md) | A constitution vigente (2.3.0) |
| [specs/ONDAS.md](specs/ONDAS.md) | Ondas de implementação e suas regras |
| [`specs/`](specs) | As 32 specs, cada uma com spec, plano, pesquisa, modelo de dados, contratos, quickstart e tarefas |
| [CLAUDE.md](CLAUDE.md) | Regras de trabalho do repositório para o agente |
| `/linha-do-tempo` ([arquivo](.claude/skills/linha-do-tempo/SKILL.md)) | O histórico completo, passo a passo, com as decisões vigentes |

## 13. Linha do tempo

Resumo das fases. O registro completo (98 pontos, com cada decisão e o seu motivo) está na skill
`/linha-do-tempo` ([.claude/skills/linha-do-tempo/SKILL.md](.claude/skills/linha-do-tempo/SKILL.md)).

| Data | Fase | Pontos | O que aconteceu |
|---|---|---|---|
| 2026-11-27 | **Fundação** | 1–19 | Repositório organizado (o Design System ganhou uma cópia em repositório próprio, o app continua com `packages/design_system`); análise da API antiga; spec-kit instalado; protótipo e 15 respostas do dono; **constitution 1.0.0** (servidor mock separado, Postgres, R$, Palmas-TO); specs 001–009; branch `dev` e regra de PR (PR #1 mesclado) |
| 2026-11-27 | **Experiência** | 20–26 | Resultado do pagamento em tela inteira ("o celular é a xícara"), tela de sem internet, specs 010 (perfil), 011 (cartões), 012 (sons) e 013 (transições, bônus); prévias visuais 01 a 03 |
| 2026-12-02 | **Refinamento** | 27–49 | Sons macios por local e por tipo e a **prévia 04**; sincronia som × animação com teste (±50 ms); mapa real (OpenStreetMap); specs 014–030 (endereço, Pix, detalhamento, cancelamento, nota fiscal, avaliações, notificações, termos, cupons, personalização, ADM, entregador, chat, conta em análise); **ondas aprovadas** e skill `/ondas-specs`; "implementar só com aprovação" |
| 2026-12-02 | **Onda 1** | 50–56 | Contrato e servidor base, animações e inter telas; **prévia 04 vira o padrão visual** (constitution 2.0.0); spec 031 (busca e catálogo) |
| 2026-12-02 → 03 | **Ondas 2 e 3** | 57–61 | Conta (login por e-mail ou usuário, Google/Apple simulados, conta lembrada, recuperação, termos, endereço) e catálogo (grão, índices, favoritos, busca, barra inferior fixa) |
| 2026-12-03 | **Ondas 4 a 6** | 62–72 | Compra (carrinho na conta, Pix, cartão, personalização, cupons), pedido e entrega (mapa, detalhamento, cancelamento, NFC-e, avaliações, notificações) e perfil (cartões, cupons, dados, excluir conta); cada onda testada pelo dono no celular e commitada |
| 2026-12-04 | **Onda 7** | 73–90 | Painel de ADM em três blocos (base, operação, pessoas, monitoramento), Painel do entregador com GPS, chat da entrega e as telas de conta em análise e bloqueada; gateway de pagamento nas simulações; a esteira (009) passa para uma **onda 9** própria |
| 2026-12-04 | **Onda 8** | 91–95 | Sons de todas as telas e botões gerados a partir da prévia 04, "Sons do app" no perfil e teste de sincronia; transições entre telas (bônus); botão de ligar removido do acompanhamento; README reorganizado e o guia `ARQUITETURA_E_PROCESSO.md` |
| 2026-12-06 | **Planejamento final** | 96–97 | Onda 8 levada à `main` (PR #3); **onda 9** planejada (esteira 009, 27 tarefas); nova **onda 10** com a spec 032 (desempenho e review de código) |
| 2026-12-06 | **Onda 9** | 98 | Esteira de testes (009): um comando, relatório, GitHub Actions, 50 fluxos de ponta a ponta, portões lidos do contrato e os testes robustos adiados; 5 defeitos achados e corrigidos |
| — | **Próximo** | — | Conferir a esteira no GitHub (primeiro push, com o OK do dono); depois a **onda 10** (032) |

## 14. Histórico de decisões

Decisões e entregas registradas, da mais nova para a mais antiga. Cada linha tem a data e a spec;
o motivo e a conversa que levou a ela estão na [linha do tempo](#13-linha-do-tempo).

### Ondas 9 e 10 — Esteira, desempenho e review

- 2026-12-06: **onda 9 implementada** (009, 26 de 27 tarefas; falta conferir o workflow no GitHub
  depois do primeiro push; `-Repetir 10`: 10 de 10 rodadas passaram). Esteira em `tool/esteira.ps1`/`.sh`, 50 fluxos de ponta a ponta, portões
  de textos maliciosos (todos os campos de texto do contrato) e de acesso negado (todas as rotas),
  testes de corrida, idempotência, preço e prazos longos. Os 25 testes adiados das ondas 3 a 7 foram
  feitos. A esteira achou e corrigiu **5 defeitos**: deadlock ao consumir cupons em pedidos ao mesmo
  tempo; `500` em "Gerar novo Pix" repetido ao mesmo tempo; `500` com caractere de controle na busca
  de usuários do ADM; `500` às vezes no reset da demonstração (deadlock com a emissão das notas do seed, achado no `-Repetir 10`); e, no app, o campo da busca ganhava o foco no início da subida da barra, e não
  no fim (031). Ficam aceitos, por decisão de projeto: o código de cupom é normalizado (espaços e
  quebras de linha somem), extras desconhecidos são ignorados, "esqueci a senha" sempre responde
  `202`, e um texto como `../../etc/passwd` no endereço é guardado como texto.
- 2026-12-06: **nova onda 10, spec 032** (decisão do dono): testes de desempenho (tempo e carga do
  servidor, fluidez do app em aparelhos intermediários, abertura e tamanho da web, consultas lentas do
  banco, Chrome, Edge, Firefox e Safari do iPhone, e várias pessoas ao mesmo tempo) e **review de
  código** dos cinco pacotes. O review gera primeiro um relatório com prioridade; o dono aprova o que
  corrigir; cada correção vem com teste e passa pela esteira. Uma spec só, depois da esteira (onda 9).
- 2026-12-06: **onda 9 planejada** (009): comando único `tool/esteira.ps1`/`.sh`, banco de teste
  próprio, relatório com "Fluxo X, passo Y", GitHub Actions; textos maliciosos e acesso negado lidos do
  `openapi.yaml`; respostas do dono: prazos longos sem relógio controlável (datas recuadas no banco de
  teste), mapa e CEP reais só à mão, QR do Pix sem pacote novo, 10 execuções por `-Repetir 10` e um
  workflow manual.

### Onda 8 — Acabamento

- 2026-12-04: **sons na web pelo Web Audio**: no iPhone (Safari ou Chrome) nenhum som tocava, porque o
  `audioplayers` da web começa o som fora do toque e o navegador bloqueia. Na web, o app libera o
  áudio no primeiro toque e passa a tocar por lá; os arquivos só são carregados depois desse toque,
  com "Sons do app" ligado, um por vez (desempenho em aparelhos intermediários, pedido do dono). No
  iPhone, a chave do silencioso cala o som da web. O app instalado continua com o `audioplayers`.
- 2026-12-04: **documentação reorganizada**: README com sumário, situação das ondas, índice da
  documentação, linha do tempo resumida e o histórico agrupado por onda; guia novo na raiz,
  [ARQUITETURA_E_PROCESSO.md](ARQUITETURA_E_PROCESSO.md) (camadas, MVVM, fluxos e processo com o spec-kit).
- 2026-12-04: **botão de ligar removido** do card do entregador no acompanhamento do pedido (decisão do
  dono: ligar para o entregador não faz parte do escopo; o contato é pelo chat da entrega, 029).
- 2026-12-04: **onda 8, spec 013 (bônus)**: transições entre telas no Design System (`AppTransitions`,
  avançar/voltar no tema, `sheet_up` nas confirmações, `fade_scale` no `resetTo`, `Hero` da foto do
  produto) e som `transition` nas trocas, com um som por ação; respeita "reduzir movimento".
- 2026-12-04: **onda 8, spec 012**: sons das telas de animação e dos botões, gerados pelo projeto a
  partir das receitas da prévia 04 (70 toques por local × tipo e 24 sons de tela, CC0), tocados com o
  `audioplayers` (constitution 2.3.0) atrás da porta `AppSounds` do Design System. Cada cena declara o
  seu local (`SoundZone`); "Sons do app" no Perfil; teste de sincronia som × animação (±50 ms, 009
  FR-006). Créditos em `docs/CREDITOS.md`.

### Onda 7 — ADM e entregador

- 2026-12-04: **onda 7 concluída** (024–030). Decisão do dono, por causa do tempo curto: a esteira
  de testes (**009**) e os testes robustos adiados (textos maliciosos, acesso negado, ponta a ponta)
  saíram do fim da onda 7 e formam uma **onda 9** própria, depois da onda 8 (sons e bônus). O teste de
  sincronia de som (009 FR-006) continua na onda 8, com a 012. Ordem em `specs/ONDAS.md`.
- 2026-12-04: **onda 7, spec 029**, contrato 1.6.0 (fecha o bloco C): chat da entrega entre o cliente
  e o entregador da vez, de "Saiu para entrega" até a porta; consulta a cada 2 s com a tela aberta,
  aviso da 020 fora dela; até 250 caracteres, texto puro, 10 por minuto, sem duplicar reenvios;
  respostas rápidas do entregador; o redesignado perde o acesso; ADM só lê (tela Chats e atalho na
  revisão, com registro); guardado 6 meses, conta excluída aparece como "Cliente removido". Migração
  `024_chat`. Componentes novos no DS: `ChatBubble`, `ChatComposer` e `QuickReplies`.
- 2026-12-04: **onda 7, spec 028**, contrato 1.6.0: Painel do entregador. Conta `entregador` (só com
  senha); disponíveis sem dados pessoais, pegar (até 3, atômico), devolver, iniciar a viagem, GPS a
  cada 10 s no celular (no navegador, "Posição simulada"), "Cheguei" e as três opções com confirmação;
  "Cliente ausente" não cancela (revisão do ADM com as decisões novas e "Tentar de novo"); marcações
  sem internet numa fila com id único; o mapa do cliente mostra a posição real recente; o ADM designa
  pelo detalhe do pedido. Pacotes `geolocator` e `url_launcher` (exceção 1.7.0). Política de
  Privacidade **3.0** (localização do entregador e guarda do chat), já aceita pelas contas de
  demonstração. Migração `023_courier`. Componentes novos no DS: `BigActionButton`, `DeliveryCard` e
  `OutcomeSheet`.
- 2026-12-04: **onda 7, spec 027**, contrato 1.6.0 (fecha o bloco B): Painel de ADM, monitoramento.
  Dashboard com períodos (Hoje, 7 e 30 dias, intervalo até 1 ano), resumo calculado pelo servidor
  (lucro = faturamento − reembolsos − custo do momento da compra; cancelado antes do preparo fora do
  custo), gráfico com os números em texto, mais pedidos e mais bem avaliados; Regiões por bairro com o
  mapa pelo centro do bairro (LGPD); Status do servidor (verificação a cada 30 s, erros das últimas
  24 h por código, guardados só com o código). "Vendas do dia" abre o dashboard no Hoje. Migração
  `022_admin_monitoring`. Componentes novos no DS: `MoneySummaryCard`, `BarChart`, `RankingList` e
  `HealthRow`. Decisões do dono: o mapa das regiões usa os centros dos bairros conhecidos (os outros
  ficam só na lista), "mais bem avaliados" considera as avaliações de sempre e o status mostra mapa e
  CEP pelo último resultado real, sem chamar os serviços públicos a cada 30 s.
- 2026-12-04: **onda 7, spec 026**, contrato 1.6.0: Painel de ADM, pessoas. Usuários (busca com curinga
  como texto, ficha mínima, recuperação de senha, desbloquear, suspender com motivo e reativar, papéis
  com ao menos um ADM ativo), as ações "Colocar em análise" e "Encerrar análise" da 030, Entregadores
  (mesma tela, lista separada) e moderação das avaliações (bloquear, destacar uma por café com "Em
  destaque" no topo da lista pública, excluir). Migração `021_admin_people` (último acesso e moderação).
  Componentes novos no DS: `StatusBadge`, `UserRowTile` e `RatingModerationTile`.
- 2026-12-04: **onda 7, spec 025**, contrato 1.6.0: Painel de ADM, operação. Cardápio (produtos com
  situação, preço e custo por tamanho, foto, arquivar), categorias e adicionais; promoções e cupons
  com compatibilidade por tipo, tamanho e produto e cupom usado travado; taxas de entrega pela
  distância e de cancelamento, com a senha a cada salvamento; fila de revisão com decisões e nota.
  Migração `020_admin_operation` (custo do momento da compra para o lucro da 027). Os textos do
  cliente que citam a taxa de cancelamento usam o valor configurado. Componentes novos no DS:
  `AdminProductTile`, `PriceCostRow`, `ReviewQueueTile`, `CompatibilityPicker` e o campo `money`.
- 2026-12-04: decisões do dono no teste do bloco A: (1) **forçar inter tela** é só para os clientes e
  entregadores, nunca para o ADM. O botão da aba Demonstração chama `POST /demo/inter-screens`, e
  cada conta que não é ADM recebe a inter tela uma vez, em até 2 minutos, pelo campo
  `demoInterScreen` do contador de notificações (consultado a cada 5 s); ela aparece por cima da
  tela atual. A sessão expirada saiu da lista, porque tiraria todo mundo da conta. Migração
  `026_demo_inter_screens`. (2) **início do Painel de ADM compacto**: largura máxima de 480, índices
  2 x 2 com altura fixa baixa e o menu logo abaixo.
- 2026-12-04: **onda 7, spec 024**, contrato **1.6.0** (primeira fatia): Painel de ADM (início com os
  quatro índices, pedidos com detalhe só de leitura, registro de ações e a aba Demonstração com as
  operações `/demo/*` e os botões "Forçar: <inter tela>"). Conta ADM entra só com senha (servidor
  recusa Google/Apple, boas-vindas e conta lembrada com `403 staff_password_only`; conta sem senha
  recebe o código para criar a sua) e nunca é lembrada. Rotas `/admin/*` exigem o papel ADM, lido do
  banco em toda chamada; sem ele, `403 forbidden` ("Acesso negado."), a tentativa vai para
  `access_denials` e o app volta ao login. Registro de ações só de acréscimo (gatilho no Postgres,
  migração `019_admin_base`). O cliente perdeu "Atualizar status" e "Simular pagamento agora".
  Desvios da spec, confirmados pelo dono em 2026-12-04: `/demo/nfce` continua aberta (o cliente a abre pelo QR
  da nota); o Pix de demonstração continua com resultado sorteado (o contrato não deixa escolher
  aprovado ou negado); "emitir a nota" não tem botão (a nota sai sozinha na aprovação).
- 2026-12-04: **onda 7, spec 030**, contrato 1.6.0: perfil em análise e bloqueado. O servidor confere a
  situação da conta no login (depois das credenciais certas) e em toda chamada (`403
  account_under_review` / `account_suspended` com o motivo) e encerra as sessões da conta; o app abre
  as telas inteiras (`account_review`, `account_blocked`) e esquece a conta lembrada. Contas
  `cliente_analise` e `cliente_bloqueado` no seed (migração `025_account_review`). **Decisão do dono:**
  a 030 entrou no bloco A sem a parte do ADM; os botões "Colocar em análise" e "Encerrar análise"
  (030 T007) vão para o bloco B, com a ficha do usuário da 026. Confirmado pelo dono (2026-12-04): "Tentar de novo"
  só aparece quando a tela vem do login (fora dele, o app não tem as credenciais para entrar de novo).
- 2026-12-04: **onda 7 planejada** e respostas do dono: **Política de Privacidade 3.0** (localização do
  entregador e guarda do chat por 6 meses; contas demo já aceitas, as outras aceitam no próximo
  login); o **painel do entregador abre também no navegador**, com a posição simulada (GPS real só no
  celular; ajusta a 028); a esteira (009) testa a ponta a ponta pelas ViewModels contra o servidor
  real e roda no **GitHub Actions** a cada push na `dev` e em pull request para a `main`.
- 2026-12-03: **onda 7 em planejamento** (024–030 e a esteira 009, contrato 1.6.0). Decisões do
  dono: a taxa de entrega continua **pela distância** e o ADM configura os 3 valores (base até 3 km,
  valor por km e teto; ajusta a 025); ações sensíveis do ADM pedem a senha **a cada ação**; conta de
  demonstração **`admin` / `admin@coffee.dev` / `123456`**; as **funções de demonstração** saem das
  telas do cliente ("Atualizar status" do acompanhamento e a resposta do banco simulado no Pix) e vão
  para a aba **Demonstração** do Painel de ADM, com botões que forçam cada inter tela de erro (024 US4; desde 2026-12-04, para todos os clientes e entregadores, nunca para o ADM).

### Onda 6 — Perfil

- 2026-12-03: **onda 6, spec 022-B**, contrato 1.5.0: "Meus cupons" no perfil (Disponíveis com "Vence
  hoje" e "Usar"; Usados e expirados de 90 dias), `history` e `expiresToday` em `GET /me/coupons`,
  componente `CouponTile`. **Onda 6 concluída.**
- 2026-12-03: **onda 6, spec 021-B**, contrato 1.5.0: "Baixar meus dados" (JSON formatado, decisão do
  dono) e "Excluir conta" no perfil; rotas `/me/data-export`, `/me/deletion`, `/me/delete`; migração
  `018_account_deletion` (pedidos, notas e avaliações ficam sem dono); **Política de Privacidade 2.0**
  (B-1 aprovado: as contas de demonstração já vêm com o aceite; as outras aceitam no próximo login).
- 2026-12-03: **onda 6, spec 014-C**: o endereço abre pelo "Editar perfil", já preenchido; salvar
  troca o endereço padrão e os pedidos já feitos continuam com o endereço deles.
- 2026-12-03: **onda 6, spec 011-B**, contrato 1.5.0: "Meus cartões" no perfil (listar, adicionar
  pela tela da 011-A e remover com confirmação), `DELETE /me/cards/{id}`, componente `SavedCardTile`.
- 2026-12-03: **onda 6, spec 010**, contrato 1.5.0 (primeira fatia): tela de **Perfil** aberta pela
  foto no topo da Home (caneca com a foto, dados, histórico de compras 10 por vez e atalhos), "Editar
  perfil" (nome, usuário, foto, endereço, e-mail e senha; trocar a senha encerra as outras sessões),
  componentes `ProfileMug`, `OrderHistoryTile` e `ShortcutRow`; migração `017_profile` (só índice).
- 2026-12-03: **onda 6 planejada** (010, 011-B, 014-C, 021-B, 022-B), contrato **1.5.0**. Decisões
  do dono: o perfil abre pela **foto no topo da Home** (no lugar do botão Sair; tema e Sair passam
  para os atalhos do perfil; a barra inferior continua com 5 abas) e "Baixar meus dados" gera **um
  único JSON formatado**. Excluir a conta anonimiza pedidos, notas e avaliações ("Cliente
  removido" / "Cliente") e apaga o resto (migração `018_account_deletion`, planejada).

### Onda 5 — Pedido e entrega

- 2026-12-03: correções da onda 5 achadas no teste do dono: o aviso curto não usa mais tooltip
  (ficava acima do Navigator, sem `Overlay`, e quebrava a tela do mapa) e o download pelo navegador
  voltou a funcionar (o `Blob` do JavaScript precisava do nome certo).
- 2026-12-03: **onda 5, spec 020**, contrato 1.4.0 (última fatia, fecha a onda 5): notificações
  criadas pelo servidor nos eventos do pedido (aviso do Pix a 2 minutos incluído), lista aberta pela
  aba "Notificações" (020 A-1: a aba, sem sino em cima), contador a cada 5 s e aviso curto no topo;
  componentes `NotificationTile` e `NotificationBanner`; migração `016_notifications`.
- 2026-12-03: **onda 5, spec 019**, contrato 1.4.0 (sexta fatia): avaliação do pedido e dos
  cafés por quem recebeu (cena "Avaliar pedido", convite no detalhamento, "Avaliar este café" e selo
  "Comprou este café" nos detalhes), componente `RatingForm`, pacote `characters` no servidor e no
  `core`; migração `015_ratings`.
- 2026-12-03: **onda 5, spec 018**, contrato 1.4.0 (quinta fatia): comprovante em PDF e NFC-e
  simulada (DANFE e XML), emitida na aprovação e cancelada com o pedido, com nova tentativa;
  gerador de PDF próprio no servidor (o `pdf` conflita com o `qr` do Pix); `share_plus` no app;
  migração `014_invoices`.
- 2026-12-03: **onda 5, spec 017**, contrato 1.4.0 (quarta fatia): cancelar pedido pelo
  detalhamento (prévia do servidor, taxa de 10% depois do preparo, entrega não volta, cupom
  volta), reembolso em dois passos com chave de idempotência, tela `OrderCancelled`, aviso e
  políticas de cancelamento (novo documento legal); migração `013_cancellation`.
- 2026-12-03: **onda 5, spec 016**, contrato 1.4.0 (terceira fatia): tela de detalhamento do
  pedido (destino do "Acompanhar pedido"), status novos (`awaiting_courier`, `at_door`,
  `completed`, retirada `ready_for_pickup`/`picked_up`, `cancelled`), encerramento com duas
  confirmações e prazos, animação `delivery_at_door`, componentes `ProgressSteps` e
  `OrderItemTile`; migração `012_order_detail`.
- 2026-12-03: **onda 5, spec 014-B**, contrato 1.4.0 (segunda fatia): passo do mapa no cadastro
  de endereço (pino com trajeto e taxa, "Confirmar endereço"; mapa fora salva pendente) e
  "Confirme o ponto no mapa" no pedido.
- 2026-12-03: **onda 5, spec 008**, contrato 1.4.0 (primeira fatia): mapa da entrega com
  `flutter_map` e imagens do OpenStreetMap (trajeto pelo OSRM, cache de 30 dias, plano B com o
  mapa simplificado do Design System), entregador sobre o trajeto e taxa de entrega pela
  distância (R$ 5,00 até 3 km, + R$ 1,00/km, teto R$ 15,00); migração `011_map`.

### Onda 4 — Compra

- 2026-12-03: **onda 4, spec 022-A**, contrato 1.3.0 (quinta e última fatia): banner abre
  Promoções (salvar cupom, ver cafés), cupom no pedido ("Adicionar cupom" com "Seus cupons", um
  por pedido, revalidado em toda resposta, reservado no pedido e consumido só na aprovação),
  `BEMVINDO10` na conta nova e bloqueio de 15 min após 10 códigos inválidos; migração
  `010_coupons`. **Onda 4 concluída.**
- 2026-12-03: **onda 4, spec 011-A**, contrato 1.3.0 (quarta fatia): cadastro de cartão de
  demonstração pelo pagamento (`POST /me/cards`, só o mascarado é gravado), imagem do cartão e
  validação de Luhn, bandeira e validade no servidor e como ajuda no app.
- 2026-12-03: **onda 4, spec 023**, contrato 1.3.0 (terceira fatia): personalização da bebida
  (açúcar, leite, adicionais e observação) nos detalhes, preço e resumo calculados pelo servidor,
  linhas separadas por personalização e "Editar" no carrinho; migração `009_customization`.
- 2026-12-03: **onda 4, spec 015**, contrato 1.3.0 (segunda fatia): tela do Pix com QR Code
  (pacote `qr` só no servidor, constitution 2.2.0) e código copia e cola impagável, prazo de
  10 minutos, "Gerar novo Pix", desistir e voltar ao Pix depois de sair do app.
- 2026-12-03: **onda 4, spec 007**, contrato 1.3.0: carrinho guardado na conta, painel lateral
  pelo ícone de sacola no topo (a aba Sacola segue no pedido), Pix/crédito/débito com cartão
  salvo + código de segurança, banco simulado com cenários por produto, estorno e o resultado do
  pagamento em tela inteira. A esteira de testes (009) passou para o fim da onda 7.

### Ondas 1 a 3 — Base, conta e catálogo

- 2026-12-03: **onda 3** (specs 006 e 031), contrato 1.2.0, constitution 2.1.1: grão e índices
  nos detalhes, ml nos tamanhos, notas calculadas pelas avaliações (só leitura), favoritos no
  servidor com tela própria, popup da indicação do dia, busca com histórico no aparelho
  (`flutter_secure_storage`, decisão D-A; memória na web), catálogo e a barra inferior com 5 abas.
  Testes de ponta a ponta e os mais robustos ficam para depois (ver a nota em "Testes").
- 2026-12-03: **onda 2** (specs 005, 021-A e 014-A), contrato 1.1.0: login por e-mail ou
  usuário, cadastro com foto, Google/Apple simulados, conta lembrada com boas-vindas, recuperação
  de senha com código, Termos/Política/Créditos com aceite e o endereço obrigatório em Palmas
  (ViaCEP com plano B).
- 2026-12-02: a **prévia 04** passou a ser o padrão visual (constitution 2.0.0): tokens de
  feedback e de cena, as 14 animações redesenhadas, palco escuro nas inter telas e `CoffeeArt`.

### Antes das ondas

A versão anterior deste repositório era só um catálogo de componentes (`lib/common`,
`lib/components`, `lib/screens`). Nesta versão:

- os tokens e componentes foram movidos para o pacote `packages/design_system`, seguindo o
  Figma (paleta *Color Foundation*, fundo `#F9F9F9` etc.);
- o catálogo virou o Sample App em `packages/design_system/example`;
- o app passou a ser construído em cenas MVVM com Server, Coordinator e API mockada.

## Créditos

Padrão visual: prévia 04 deste projeto (`/visual-nao-implementado-04`). Ponto de partida: *Coffee
Shop Mobile App Design* (Figma Community), reimplementado em Flutter para fins de estudo.

Mapa: dados e imagens © colaboradores do [OpenStreetMap](https://www.openstreetmap.org/copyright)
(ODbL); trajetos pelo [OSRM](https://project-osrm.org).

Sons: gerados pelo projeto a partir da prévia 04 (CC0); detalhes em [docs/CREDITOS.md](docs/CREDITOS.md).
