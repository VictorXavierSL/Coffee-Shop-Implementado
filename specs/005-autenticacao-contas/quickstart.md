# Quickstart — validar a 005 (onda 2)

Pré-requisitos: os mesmos da onda 1 (README, "Servidor de demonstração"): Postgres de pé,
`server/.env` com `DEMO_MODE=true`, `MAILER=demo`, `EXTERNAL_AUTH=simulated`.

```bash
cd server && dart run bin/server.dart          # aplica a migração 002_auth e o seed novo
flutter run -d chrome                          # ou o web-server da rede local para o celular
```

Testes automáticos:

```bash
cd packages/api_contract && dart test          # validador + bateria 1.1.0
cd packages/core && flutter test               # bateria contra o simulador
cd server && dart test                         # bateria contra o servidor + integração
flutter test                                   # ViewModels e fluxos do app
```

## Cenários na tela

1. **E-mail e usuário** (US1): entrar com `ana@coffee.dev` / `123456`; sair; entrar com `ana` /
   `123456`. Os dois chegam à Home.
2. **Senha errada** (US1, US4): "Usuário ou senha incorretos." com conta existente e inexistente;
   5 erros seguidos com `ana` → "Muitas tentativas. Tente novamente em 15 minutos.", também
   digitando `ana@coffee.dev`.
3. **Boas-vindas** (US5): depois do login, fechar a aba e abrir de novo → boas-vindas com a foto
   (ou "AS") e "Ana Souza"; "Entrar" → Home com 1 toque.
4. **Sessão vencida** (US5): use o atalho de teste
   `SESSION_TTL_SECONDS=60` no `.env`, espere 1 min, abra o app → boas-vindas → "Entrar" → tela
   de senha → Home.
5. **Trocar de conta / Sair** (US5): "Trocar de conta" → login completo; reabrir → Onboarding e
   login completo (sem boas-vindas).
6. **Criar conta** (US2): com foto da galeria ou câmera; senha fraca mostra os requisitos que
   faltam; e-mail e usuário repetidos dizem qual campo; "Confirmando e-mail" → "E-mail
   confirmado" → logado. Sem foto, o avatar mostra as iniciais.
7. **Google e Apple** (US3): cada botão abre a folha simulada; "Continuar" → Home como Bia Google /
   Caio Apple; "Cancelar" volta sem erro. Com a sessão vencida, "Entrar" na boas-vindas repete a
   folha, sem tela de senha.
8. **Esqueci minha senha** (US6): pedir com `ana` → aviso "📬 Caixa de demonstração… seu código é
   ……"; o código também aparece no terminal do servidor; trocar a senha (ex.: `cafe2026`); a senha
   antiga deixa de valer; pedir de novo só depois de 60 s.
9. **Limite por IP**: 20 senhas erradas em contas diferentes → "Muitas tentativas…" também para uma
   conta certa, até passar 15 min.
10. **Sessão expirada no meio do uso** (edge case): com o carrinho cheio, deixar a sessão vencer e
    tocar em "Fazer pedido" → tela de senha por cima; depois de entrar, volta ao pedido com o
    carrinho.
11. **Celular pelo link**: abrir `http://<ip-da-máquina>:5000` no celular, entrar, fechar a aba e
    abrir de novo → boas-vindas (o cookie funciona com o app e o servidor no mesmo IP).

Resultado esperado de cada cenário: o descrito na spec (cenários de aceitação) e no
[contrato](contracts/auth-1.1.0.md).
