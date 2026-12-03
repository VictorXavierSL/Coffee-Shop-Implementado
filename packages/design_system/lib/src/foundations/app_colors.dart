import 'package:flutter/material.dart';

/// Paleta BRUTA — a única fonte de valores hexadecimais do projeto.
///
/// Os nomes seguem os estilos "Color Foundation" do arquivo Figma
/// "Coffee Shop Mobile App Design (Community)":
///
/// | Figma                                | Constante              |
/// |--------------------------------------|------------------------|
/// | Color Foundation/Brown/Normal        | [brownNormal]          |
/// | Color Foundation/Brown/Light         | [brownLight]           |
/// | Color Foundation/Grey/Normal         | [greyNormal]           |
/// | Color Foundation/Grey/Normal :hover  | [greyNormalHover]      |
/// | Color Foundation/Grey/Normal :active | [greyNormalActive]     |
/// | Color Foundation/Grey/Dark :active   | [greyDarkActive]       |
/// | Color Foundation/Grey/Light :hover   | [greyLightHover]       |
/// | Color Foundation/Grey/Lighter        | [greyLighter]          |
/// | Color Foundation/Surface/White       | [surfaceWhite]         |
/// | Color Foundation/Surface/White :active | [surfaceWhiteActive] |
/// | Color Foundation/Surface/Light       | [surfaceLight]         |
/// | Color Foundation/Surface/Light :active | [surfaceLightActive] |
/// | Color Foundation/Surface/Normal :active | [surfaceNormalActive] |
///
/// Os valores `dark*` são uma EXTENSÃO deste projeto: o Figma original
/// só define o tema claro.
///
/// Componentes NUNCA usam esta classe diretamente — eles leem papéis
/// semânticos via `context.colors` (ver [AppColorTokens]).
abstract final class AppColors {
  // Brown
  static const Color brownNormal = Color(0xFFC67C4E);
  static const Color brownLight = Color(0xFFF9F2ED);
  static const Color brownLightActive = Color(0xFFEDD6C8);

  // Grey
  static const Color greyNormal = Color(0xFF313131);
  static const Color greyNormalHover = Color(0xFF2A2A2A);
  static const Color greyNormalActive = Color(0xFF242424);
  static const Color greyDarkActive = Color(0xFF050505);
  static const Color greyDarkest = Color(0xFF111111);
  static const Color greyLightHover = Color(0xFF909090);
  static const Color greyLighter = Color(0xFFA2A2A2);

  // Surface
  static const Color surfaceWhite = Color(0xFFFFFFFF);
  static const Color surfaceWhiteActive = Color(0xFFEDEDED);
  static const Color surfaceLight = Color(0xFFF9F9F9);
  static const Color surfaceLightActive = Color(0xFFE3E3E3);
  static const Color surfaceNormalActive = Color(0xFFD8D8D8);

  // Feedback (prévia 04: verde e vermelho de feedback; o vermelho do selo "Promo" segue o Figma)
  static const Color red = Color(0xFFED5151);
  static const Color danger = Color(0xFFD6453D);
  static const Color green = Color(0xFF2E9E6A);
  static const Color star = Color(0xFFFBBE21);

  // Dark — extensão do projeto (não existe no Figma)
  static const Color darkBackground = Color(0xFF141110);
  static const Color darkSurface = Color(0xFF211C19);
  static const Color darkSurfaceVariant = Color(0xFF2E2723);
  static const Color darkBorder = Color(0xFF3D342E);
  static const Color darkTextPrimary = Color(0xFFF5EDE8);
  static const Color darkTextBody = Color(0xFFE3D8D1);
  static const Color darkTextSecondary = Color(0xFFA89C94);
  static const Color darkBrownContainer = Color(0xFF3B2A20);
  static const Color darkBrownOnContainer = Color(0xFFE9B48F);
  static const Color darkHeroStart = Color(0xFF080706);
  static const Color darkHeroEnd = Color(0xFF1E1A17);
  static const Color darkHeroSurface = Color(0xFF2A2420);

  // Animações de estado (spec 003; cores da prévia visual-nao-implementado-04)
  static const Color coffee = Color(0xFF7A4527);
  static const Color coffeeLight = Color(0xFF8B5232);
  static const Color coffeeDeep = Color(0xFF4A2A18);
  static const Color coffeeDeepLight = Color(0xFF5A3420);
  static const Color crema = Color(0xFFE9D2BE);
  static const Color milk = Color(0xFFFFF8EE);
  static const Color porcelain = Color(0xFFF5EDE8);
  static const Color porcelainDim = Color(0xFFE9DED6);
  static const Color porcelainLine = Color(0xFFC9B8AC);
  static const Color porcelainLineDark = Color(0xFF6B5546);
  static const Color signGlow = Color(0xFFE2C88F);
  static const Color smoke = Color(0xFF8E1E18);
  static const Color smokeDark = Color(0xFFB3261E);
}

/// Cores FIXAS das cenas de estado da prévia 04 (iguais nos temas claro e escuro): o palco escuro
/// do loading, do fora do ar e do sem internet; o líquido e a fumaça do pagamento.
abstract final class AppSceneColorValues {
  static const Color stageStart = Color(0xFF131313);
  static const Color stageEnd = Color(0xFF3A2A20);
  static const Color stageSolid = Color(0xFF141110);
  static const Color onStage = Color(0xFFFFFFFF);
  static const Color onStageTitle = Color(0xFFF5EDE8);
  static const Color onStageMuted = Color(0xFFC9B8AC);
  static const Color onStageBody = Color(0xFFA89C94);
  static const Color signBoard = Color(0xFF211C19);
  static const Color signBorder = Color(0xFF3D342E);
  static const Color signPole = Color(0xFF555555);
  static const Color cupOff = Color(0xFF6E625B);
  static const Color coffeeTop = Color(0xFF8B5232);
  static const Color coffeeRim = Color(0xFF5A3420);
  static const Color latteBackground = Color(0xFFF3E9E1);
  static const Color cremaLight = Color(0xFFD9A77C);
  static const Color cremaMid = Color(0xFFB9774C);
  static const Color smokeBright = Color(0xFFC8352C);
  static const Color smokeBase = Color(0xFF2A1A18);
  static const Color smokePuffCenter = Color(0xFFE0483E);
  static const Color smokePuff = Color(0xFFB3261E);
}

/// Anéis do café "fotografado" da prévia 04 (`.coffee`, `.c2`, `.c3`, `.c4`), de dentro para fora:
/// (cor, fim do anel em fração do raio). O último anel é o fundo. `null` = `primaryContainer`.
abstract final class AppCoffeeArtValues {
  static const variants = <List<(Color?, double)>>[
    [(Color(0xFFE9D2BE), .265), (Color(0xFF9A5B34), .385), (Color(0xFF5A3420), .485), (Color(0xFFEFE5DC), .605), (null, 1)],
    [(Color(0xFFF2E3D3), .305), (Color(0xFFB47A4E), .405), (Color(0xFF3F2416), .495), (Color(0xFFE7DDD3), .615), (Color(0xFFF3E8DF), 1)],
    [(Color(0xFF7C4A2C), .325), (Color(0xFF4A2A18), .445), (Color(0xFFEADFD5), .585), (Color(0xFFF2E9E1), 1)],
    [(Color(0xFFFFFDF9), .285), (Color(0xFFD9B48E), .405), (Color(0xFF6B3E22), .505), (Color(0xFFEDE3DA), .625), (Color(0xFFF6EEE7), 1)],
  ];

  /// Banner "Leve 2, pague 1": gradiente a 120° e a xícara no canto.
  static const bannerStart = Color(0xFF5C3B28);
  static const bannerEnd = Color(0xFFE8B48F);
  static const bannerCup = <(Color?, double)>[(Color(0xFFE9D2BE), .305), (Color(0xFF7A4527), .445), (Color(0xFFF1E6DC), .605)];
}
