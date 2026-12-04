# Quickstart — 012 (Sons)

1. Gerar os sons (só quando mudar uma receita ou um marco):
   `cd packages/design_system && dart run tool/sounds/generate.dart` → `assets/sounds/*.wav` e `manifest.json`.
2. Testes: `cd packages/design_system && flutter test test/sound` (sincronia e catálogo) e `flutter test`
   na raiz (preferência e cenas).
3. No navegador (`flutter run -d chrome`): tocar em botões de locais diferentes (Home = porcelana,
   carrinho = gota, perfil = caneca…) e ouvir a mesma variação com timbres diferentes; "+"/"−" sobem e
   descem; botão desativado em silêncio.
4. Provocar cada tela de animação (aba Demonstração do ADM: forçar inter tela; pagamento com Mocha Fusi
   para recusado; servidor parado para fora do ar) e ouvir o som junto com a animação.
5. Perfil → "Sons do app" desligado → nada toca, mesmo depois de recarregar.
6. Trocar um som: substituir `assets/sounds/<id>.wav` (mesmo id) e anotar o crédito em `docs/CREDITOS.md`.
