# Research: Mapa de Entrega com Trajetos Reais (008, onda 5)

Decisões do `/speckit-plan` da 008. "D-x" = decisão do dono; "R-x" = decisão técnica deste plano;
"A-x" = **a confirmar com o dono** antes do implement (lista também no fim do plano).

## R1. Escopo da onda 5 e notas cruzadas (ONDAS.md, regras 3 e 7)

| Item da 008 | Onda | Motivo |
|---|---|---|
| Mapa real, trajeto, distância, tempo, loja, destino, entregador simulado sobre o trajeto | 5 | dono da spec |
| US2: confirmar o pino no cadastro de endereço | 5 | é a **014-B**, planejada logo depois, sobre as rotas desta spec |
| FR-017: aberto pelo "Acompanhar pedido" do detalhamento (016), entregador pela etapa | 5 | 016 na mesma onda; até a 016 entrar, o mapa abre pelo resultado do pagamento como hoje |
| FR-009: posição real do entregador por GPS (028) | **7** | o Painel do entregador é da onda 7; aqui só o plano B (movimento simulado) |
| FR-014: sem painel lateral no mapa | 5 | regra já prevista na 007 (research R1 da 007) |
| Sons do mapa | 8 | regra 5 do ONDAS |
| Testes robustos (integração com o serviço real, textos maliciosos, acesso negado) | 7 | decisão do dono, 2026-12-03 |

## A-1. Pacote de mapa no app: `flutter_map` + `latlong2` (a confirmar)

- **Proposta**: `flutter_map` (licença BSD-3, gratuito, sem chave) para desenhar as imagens das
  ruas (camadas de "tiles"), o trajeto (`PolylineLayer`), os marcadores e a atribuição
  (`RichAttributionWidget`); `latlong2` (Apache-2.0) é a dependência dele para coordenadas.
- **Rationale**: é a exceção da emenda 1.2.0 (princípio X): gratuito, licença livre, funciona na
  web, Android e iOS, aproximar/afastar/arrastar prontos (FR-013), e não fala com serviço de
  trajeto (o app só carrega as imagens, FR-003).
- **Alternatives considered**: `google_maps_flutter` (exige chave e conta com cartão, fere FR-006);
  `mapbox_gl` (chave e cadastro); desenhar as ruas no app (já é o plano B, sem ruas reais).
- **Por que a confirmar**: instalar pacote novo depende do dono (regra do projeto).

## A-2. Serviços gratuitos (a confirmar)

- **Proposta**:
  - **Imagens do mapa**: servidor padrão de tiles do OpenStreetMap (`tile.openstreetmap.org`),
    com a atribuição "© colaboradores do OpenStreetMap" sempre visível (FR-007) e o
    `User-Agent`/pacote do app identificado. Endereço configurável (`MAP_TILE_URL`) para trocar
    por outro servidor de tiles sem mudar o app.
  - **Trajeto**: OSRM público (`router.project-osrm.org`, perfil `driving`), pedido **só pelo
    servidor** (FR-003), com `MAP_ROUTE_URL` configurável.
  - **Endereço → ponto**: Nominatim público (`nominatim.openstreetmap.org/search`), 1 pedido por
    segundo no máximo, com `User-Agent` próprio e e-mail de contato **vazio por padrão**
    (`MAP_CONTACT` opcional no `.env`), `MAP_GEOCODE_URL` configurável.
- **Rationale**: os três são gratuitos, sem cartão nem cadastro (FR-006, SC-004), dados abertos do
  OpenStreetMap (assumido na spec). As políticas de uso justo pedem identificação, cache e poucos
  pedidos: o servidor guarda trajetos e pontos (R4) e respeita 1 pedido/s no Nominatim.
- **Riscos**: os servidores públicos do OSRM e do OSM são de demonstração/uso justo; para uso
  real o README dirá como trocar (servidor próprio ou outro provedor) só mudando as variáveis.
- **Alternatives considered**: OpenRouteService e GraphHopper (exigem cadastro e chave);
  Google/Mapbox (exigem cartão).
- **Por que a confirmar**: são serviços de terceiros chamados pela rede.

## R2. Ponto de extensão no servidor (FR-005)

- `MapProvider` (interface) com `route(from, to)` → `{geometry, distanceMeters, durationSeconds,
  source}` e `geocode(DeliveryAddress)` → ponto ou nulo.
- `OsmMapProvider` (real: OSRM + Nominatim, tempo limite de **5 s**, FR-011) e
  `SimulatedMapProvider` (plano B: trajeto aproximado em "L" pelas quadras, a partir da distância
  em linha reta × 1,3, e ponto pelo centro do setor ou pela loja). `MAP_PROVIDER=osm|simulated`.
- Falha ou limite (HTTP 429) do real → o servidor responde com o **plano B** e `source:
  "fallback"`, nunca com 5xx (FR-011, US3). O app mostra o aviso "Mapa simplificado: o serviço de
  mapa não responde no momento." quando `source = fallback`.

## R3. Quem desenha o quê

- Mapa real (`source = osm` ou `cache`): o app desenha as imagens das ruas por `flutter_map` e,
  por cima, o trajeto, a loja, o destino e o entregador que vieram do servidor.
- Plano B (`source = fallback`), ou o app sem conseguir carregar as imagens: o app desenha o
  **mapa simplificado** em `CustomPainter` (componente `SimpleMap` do DS) com a mesma geometria
  aproximada. O aviso aparece e há "Tentar de novo".
- Tiles que não carregam no aparelho (ex.: servidor de tiles bloqueado) com o servidor do app
  bem: depois de **5 s** sem nenhuma imagem, o app troca para o `SimpleMap` (SC-006: até 6 s).

## R4. Cache de trajetos e pontos (FR-008, SC-005)

- Tabela `map_routes` por par (loja, destino arredondado a 5 casas ≈ 1 m): geometria, distância,
  duração, origem e validade de **30 dias**. O pedido guarda a referência do trajeto usado.
- Tabela `map_geocodes` por endereço normalizado (CEP + quadra + lote + rua): ponto ou "não
  achado", validade de 30 dias (não achado: 1 dia), como o cache de CEP da 014-A.
- Trajeto do plano B **não** entra no cache (como o plano B do CEP), para o real voltar sozinho
  (US3 cenário 2).

## R5. Posição do entregador (FR-009, FR-017)

- Calculada **pelo servidor** a cada leitura, sobre a geometria do trajeto:
  - etapas antes de "Saiu para entrega" → na loja;
  - "Saiu para entrega" → fração do trajeto pelo tempo desde a saída ÷ duração estimada
    (limitada a 95%), para o tempo estimado diminuir (US1 cenário 3);
  - "Estamos na porta" e depois → no destino.
- O app pergunta a cada **5 s** com o mapa aberto (mesma regra da 016, FR-005) e anima o
  marcador entre as duas posições sem sair da linha do trajeto (interpolação sobre a geometria).
- Até a 016 trocar os estados (mesma onda), vale o mapeamento dos estados atuais:
  `placed`/`preparing` → loja; `on_the_way` → trajeto; `delivered` → destino.
- Depois da 016 (análise da onda, 2026-12-03): `placed`, `preparing`, `awaiting_courier` → loja;
  `on_the_way` → trajeto; `at_door`, `delivered`, `completed` → destino. Retirada (`ready_for_pickup`,
  `picked_up`) segue a regra 2 do contrato (só a loja, "Retire aqui"); `cancelled` mostra a loja e o
  destino, sem entregador (o detalhamento já não oferece "Acompanhar pedido").
- Com o GPS real (028, onda 7) o servidor passa a usar a última posição recebida quando ela tiver
  até 15 s; senão volta a esta regra.

## A-3. Taxa de entrega pela distância (FR-010) — a confirmar

- Hoje a taxa é fixa (R$ 7,00 cobrada como R$ 5,00, onda 1). A FR-010 pede a taxa **a partir da
  distância do trajeto**.
- **Proposta**: R$ 5,00 até 3 km; + R$ 1,00 por km (ou fração) acima de 3 km; máximo R$ 15,00.
  O "de" riscado continua R$ 2,00 acima (promoção da onda 1). Valores em `settings` (o ADM ajusta
  na 025, onda 7). Exemplo: Taquaralto (~14 km) = R$ 15,00; Plano Diretor Sul (~3 km) = R$ 5,00.
- Sem ponto confirmado (14-A "a confirmar") ou com o plano B, usa a distância aproximada.
- **Por que a confirmar**: muda o valor que o cliente paga; é decisão do dono.

## R6. Coordenadas e dados de demonstração (FR-004)

- Loja: **Praça dos Girassóis**, -10,1845, -48,3336 (valor da spec, centro da praça). O valor
  com mais casas é conferido no OpenStreetMap no implement (tarefa própria). O plano B usa o
  mesmo ponto.
- Pontos do seed com coordenadas reais em Palmas: o endereço da Ana (Plano Diretor Sul), da Bia
  (Plano Diretor Norte) e do Caio (Taquaralto), listados em `docs/SIMULACOES.md`.
- Limites do município: polígono simplificado de Palmas (inclui Taquaralto, Aurenys, Taquari e
  Buritirana) guardado no servidor como constante (`PalmasArea`), com teste de ponto dentro/fora.
  Ponto no lago → o OSRM não acha trajeto → "Não encontramos um caminho até esse ponto. Escolha
  outro." (FR-012).

## R7. Erros e inter telas (004)

- Novos códigos: `422 outside_service_area` (já existe da 014-A) para o ponto fora; `422
  no_route` para ponto sem trajeto; `404 order_not_found` para pedido de outra conta.
- Falha do serviço de mapa **nunca** vira `server_down` (US3 cenário 3, SC-006): o servidor
  responde 200 com `source: fallback`.

## R8. Segurança (constitution 1.5.0 e 1.6.0)

- Entradas de texto desta spec: nenhuma nova do cliente; o endereço vem da 014 (já validado). As
  consultas ao OSRM e ao Nominatim usam **parâmetros codificados** (`Uri` com `queryParameters`),
  nunca texto juntado; as coordenadas são números validados (faixa de Palmas).
- Respostas do serviço de mapa são **dados não confiáveis**: geometria validada (números, até
  5.000 pontos, dentro de uma caixa ao redor de Palmas), texto do serviço nunca repassado ao app.
- Acesso: o mapa de um pedido só para o dono (`404 order_not_found` para os demais).
- Testes maliciosos e de acesso negado: onda 7.
