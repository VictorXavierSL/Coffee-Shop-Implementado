# Quickstart: validar a 031 (onda 3)

**Spec**: [spec.md](spec.md) | **Contrato**: [contracts/search-1.2.0.md](contracts/search-1.2.0.md) |
**Dados**: [data-model.md](data-model.md)

## Pré-requisitos

- A 006 entregue (contrato 1.2.0, grãos e avaliações no seed).
- Servidor de pé (`cd server && dart run bin/server.dart`); a migração `006_search.sql` roda na
  subida e preenche as colunas de busca.
- App: `flutter run -d chrome` ou no celular pelo link (README seção 8).

## Testes automatizados

```bash
flutter analyze
flutter test                              # ViewModels de busca, catálogo e Home; histórico
cd packages/core && flutter test          # SearchText, ProductPage, bateria contra o simulador
cd packages/design_system && flutter test # SearchBar, SearchHistoryList
cd packages/api_contract && dart test
cd server && dart test -j 1               # busca, paginação, catálogo, mais pedidos, texto malicioso
```

## Cenários na tela

| # | Passos | Esperado |
|---|---|---|
| 1 | Na Home, tocar na barra de pesquisa | A barra sobe até o topo em menos de meio segundo, o resto da Home some e o teclado abre (SC-001) |
| 2 | Voltar | A barra desce de volta ao lugar dela |
| 3 | Ligar "reduzir movimento" no sistema e tocar na barra | A busca abre direto, sem a subida |
| 4 | Digitar `mocha` | Mocha Fusi e depois Caffe Mocha, com nota e "a partir de R$" |
| 5 | Digitar `cafe` e depois `Café` | Os dois acham o Americano ("Café longo") |
| 6 | Digitar `latte` | Iced Latte marcado "Indisponível", sem "+"; depois o Caffe Mocha |
| 7 | Digitar `zzz` | "Nenhum café encontrado" com "Ver catálogo"; o botão abre o catálogo |
| 8 | Apagar o campo | As últimas buscas (`zzz`, `latte`, `Café`, `mocha`: `cafe` e `Café` contam como uma só) com "Limpar"; "Limpar" mostra os mais pedidos |
| 9 | No celular, fechar e abrir o app | O histórico continua; na web, depois de recarregar, some (D-A) |
| 10 | Sair e entrar de novo | O histórico está vazio |
| 11 | Digitar `<script>alert(1)</script>` | Aparece como texto no campo e no histórico; nada executa |
| 12 | Tocar na aba "Catálogo" | "7 cafés" com "Todos"; tocar em "Latte" mostra 3 e "3 cafés" |
| 13 | Na Home, escolher a categoria Machiato e tocar em "Ver todos" | O catálogo abre já filtrado em Machiato |
| 14 | Na Home, tocar no botão de filtro | Abre o catálogo (não aparece mais "Filtros avançados chegam na próxima versão") |
| 15 | Na busca, desligar o Wi-Fi e digitar | Tela de sem internet; quando a rede volta, a busca se repete sozinha |
