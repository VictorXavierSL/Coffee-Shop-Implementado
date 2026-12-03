# Quickstart — validar a 014-A (onda 2)

Pré-requisitos: os da 005 e da 021-A; `CEP_PROVIDER=viacep` no `server/.env` (com internet).

1. **Primeiro login sem endereço** (US1): entrar com `davi` / `123456` → (aceite, se houver versão
   nova) → tela de endereço **sem** "voltar", só "Sair da conta".
2. **CEP real** (US1 cenário 2): digitar um CEP do Taquaralto → rua e setor preenchidos e "Palmas -
   TO" fixo; completar quadra e lote; salvar → Home.
3. **Outra cidade**: CEP de Porto Nacional ou de outra capital → "Entregamos apenas em Palmas - TO."
4. **Erros no campo** (FR-011): CEP com 7 dígitos, CEP inexistente, quadra e lote vazios → cada
   mensagem no campo certo.
5. **Plano B** (FR-009, SC-005): parar a internet da máquina (ou `CEP_PROVIDER=simulated` com o
   modo "fora") e cadastrar com um CEP de Palmas → o app pede rua e setor, salva e **não** mostra
   fora do ar.
6. **Cache** (FR-010): consultar o mesmo CEP duas vezes; o log do servidor mostra uma consulta só ao
   ViaCEP.
7. **Google/Apple e cadastro**: uma conta nova criada no app passa por aceite → endereço → Home.

Testes automáticos: os mesmos comandos da [005](../005-autenticacao-contas/quickstart.md); os testes
usam o provedor simulado (sem internet).
