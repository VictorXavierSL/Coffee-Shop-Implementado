# Quickstart — validar a 021-A (onda 2)

Pré-requisitos: os da 005 (servidor de pé com `DEMO_MODE=true`, `DEMO_RESET_KEY` no `.env`).
Testes automáticos: os mesmos comandos do [quickstart da 005](../005-autenticacao-contas/quickstart.md).

1. **Rodapé** (US2 cenário 1): no login e na boas-vindas, tocar em "Créditos" → abre os Créditos
   sem entrar, com o aviso "sem fim financeiro, só ferramenta de estudo" e os agradecimentos ao
   professor Malfate, aos autores do Figma original e ao dono do repositório (SC-003: 1 toque).
2. **Cadastro** (US1): preencher tudo sem marcar a caixa → "Criar conta" desativado com "Aceite os
   termos para continuar."; abrir os Termos pelo link, voltar e ver os dados mantidos; marcar e
   criar a conta.
3. **Chamada direta** (US1 cenário 4): `POST /v1/auth/register` sem `acceptedTerms` → `422`.
4. **Google/Apple** (US1 cenário 5): depois do passo 5 (versão nova), "Continuar com Google" → tela
   de aceite → aceitar → Home. O primeiro acesso de uma conta externa sem aceite ("Antes de
   começar") é conferido pelo teste automático do simulador, porque as contas do seed já vêm aceitas.
5. **Versão nova** (US3): `POST /v1/demo/legal/terms/publish` com a chave de demonstração; entrar
   com a Ana → "Atualizamos nossos termos" com o resumo; "Agora não" → login; entrar de novo,
   aceitar → Home.
6. **Versão nova com o app aberto** (US3 cenário 3): com a Ana na Home, publicar uma versão nova e
   trocar de categoria → a tela de aceite abre por cima; aceitar → a Home recarrega.
7. **Reset** (US3 cenário 4): `POST /v1/demo/reset` → as contas de demonstração voltam com o aceite
   da versão vigente.
