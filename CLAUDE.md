# CLAUDE.md — Coffee Shop (Mobile II)

Instruções para o Claude Code neste repositório. Valem em qualquer máquina.

## Regras de trabalho (do dono do repositório)

- O **README.md é a fonte de verdade**. O que já está nele vale mais do que um pedido novo.
- Quando um pedido **divergir** do README (ou da constitution), aponte a divergência e
  **pergunte antes de agir**. Não escolha um lado sozinho.
- **Dúvidas ou decisões importantes:** pergunte; não decida sozinho.
- Quando o usuário pedir para aguardar um comando, não comece o trabalho antes.
- Toda decisão nova que mude o projeto precisa ser refletida no README.

## Branches e pull requests (OBRIGATÓRIO)

- Todo trabalho é feito na branch **`dev`**.
- **Nunca** commitar, dar push ou fazer merge direto na `main`.
- Quando o usuário pedir, abrir um **pull request `dev` → `main`** e parar aí. O merge é sempre
  feito pelo usuário.
- Antes de começar, confira se a branch atual é `dev` (`git status -sb`).

## Contexto

- Este repositório (**Coffee-Shop-Implementado**) é a implementação completa: app em `lib/`,
  dados em `packages/core` e Design System em `packages/design_system`.
- O repositório `Designer-Systen-model-viwer-Aulas-Mobile-2` é **só uma cópia** do Design
  System. O app **não** busca o DS de lá, e a cópia não se atualiza sozinha.
- Histórico e decisões: rode **`/linha-do-tempo`**. Para registrar um passo novo, rode
  `/linha-do-tempo adicionar: <o que aconteceu>`.
- **Padrão visual do projeto: `/visual-nao-implementado-04`** (constitution 2.0.0, `specs/ONDAS.md` regra 8):
  a prévia decide como fica, as specs o que acontece; o Design System mora no git
  (`packages/design_system`). As prévias 01–03 ficam só como histórico.
- O que instalar (ou remover) para rodar o sistema numa máquina: **`/ambiente-dev`** (`listar`, `verificar`, `instalar`, `remover`).

## Spec-kit

- Constitution: `.specify/memory/constitution.md`. Ela prevalece sobre preferências e deve ser
  checada em todo plano.
- Specs em `specs/`. A numeração é só a ordem em que foram escritas. **A ordem de
  implementação está em [`specs/ONDAS.md`](specs/ONDAS.md)** (10 ondas; as 8 primeiras aprovadas em
  2026-12-02), com as regras de contrato em fatias, notas cruzadas e partes A/B/C.
  - Onda 1 Base: 001 e 002 (base), 003, 004
  - Onda 2 Conta: 005, 021-A, 014-A
  - Onda 3 Catálogo: 006, 031
  - Onda 4 Compra: 007, 015, 023, 011-A, 022-A
  - Onda 5 Pedido e entrega: 008, 014-B, 016, 017, 018, 019, 020
  - Onda 6 Perfil: 010, 011-B, 014-C, 021-B, 022-B
  - Onda 7 ADM e entregador: 024, 025, 026, 027, 028, 029, 030
  - Onda 8 Acabamento: 012 (sons), 013 (bônus)
  - Onda 9 Esteira: 009 e os testes robustos adiados (decisão de 2026-12-04; antes, fim da onda 7).
  - Onda 10 Desempenho e review: 032 (decisão de 2026-12-06); o review gera um relatório e só corrige
    o que o dono aprovar.
    O teste de sincronia de som (009 FR-006) fica na onda 8, com a 012.
- Para reanalisar as ondas, encaixar uma spec nova ou procurar incompatibilidades entre specs,
  rode **`/ondas-specs`**.
- Painel de ADM: 024 base (acesso, início, auditoria), 025 operação (cardápio, promoções e
  cupons, taxas, revisões), 026 pessoas (usuários e avaliações), 027 monitoramento (status e
  dashboard). Onda 7.
- Painel do entregador: 028 (só no celular, GPS real, até 3 entregas, "Cliente recebeu",
  "Cliente ausente" com nova tentativa e "Recusado"). Onda 7.
- Chat da entrega: 029 (abre em "Saiu para entrega", fecha no encerramento, 250 caracteres,
  guardado 6 meses, ADM só lê). Onda 7.
- Busca e catálogo: 031 (barra de pesquisa sobe ao topo, listagem de produtos, catálogo filtrado
  por categoria, aba "Catálogo" na barra inferior). Onda 3.
- Inter telas de conta: 030 (perfil em análise: café neutro com uma chave mexendo; perfil
  bloqueado: café triste atrás das grades, com o motivo). Onda 7.
- Feature ativa: `.specify/feature.json`. Esse arquivo fica **fora do git** (padrão do
  spec-kit, porque vale só para a máquina). Numa máquina nova, crie-o com
  `{ "feature_directory": "specs/<pasta-da-feature>" }`, usando a próxima spec (ou parte) não
  implementada da onda atual (`specs/ONDAS.md`).
- Ciclo: `/speckit-plan` → `/speckit-tasks` → (`/speckit-analyze`) → `/speckit-implement`.
- Os scripts são PowerShell (`.specify/scripts/powershell`). Em Mac ou Linux, instale o
  PowerShell ou rode `specify init --here --integration claude --script sh`.

## Comandos

```bash
flutter pub get
flutter analyze
flutter test                         # ViewModels do app
cd packages/core && flutter test     # contrato do servidor mockado
```
