import 'package:flutter/widgets.dart';

import 'app_colors.dart';

/// Tokens das **cenas de estado** da prévia 04 (spec 003), iguais nos temas claro e escuro:
/// o palco escuro (loading, fora do ar, sem internet), o letreiro, o café do pagamento e a fumaça.
///
/// Componentes leem por `context.sceneColors`; os valores ficam em [AppSceneColorValues].
@immutable
class AppSceneColors {
  const AppSceneColors._();

  static const AppSceneColors values = AppSceneColors._();

  /// Gradiente do palco escuro (de cima para baixo).
  Color get stageStart => AppSceneColorValues.stageStart;
  Color get stageEnd => AppSceneColorValues.stageEnd;

  /// Fundo liso do fora do ar.
  Color get stageSolid => AppSceneColorValues.stageSolid;

  /// Títulos sobre o palco (loading, sem internet, pagamento).
  Color get onStage => AppSceneColorValues.onStage;

  /// Título do fora do ar.
  Color get onStageTitle => AppSceneColorValues.onStageTitle;

  /// Texto secundário sobre o gradiente.
  Color get onStageMuted => AppSceneColorValues.onStageMuted;

  /// Texto secundário sobre o fundo liso do fora do ar.
  Color get onStageBody => AppSceneColorValues.onStageBody;

  Color get signBoard => AppSceneColorValues.signBoard;
  Color get signBorder => AppSceneColorValues.signBorder;
  Color get signPole => AppSceneColorValues.signPole;

  /// Xícara "desligada" do fora do ar.
  Color get cupOff => AppSceneColorValues.cupOff;

  /// Café: topo do líquido e da onda; borda da xícara (ellipse escura).
  Color get coffeeTop => AppSceneColorValues.coffeeTop;
  Color get coffeeRim => AppSceneColorValues.coffeeRim;

  /// Fundo atrás do café que sobe no pagamento aprovado.
  Color get latteBackground => AppSceneColorValues.latteBackground;
  Color get cremaLight => AppSceneColorValues.cremaLight;
  Color get cremaMid => AppSceneColorValues.cremaMid;
  Color get cremaEdge => AppColors.coffee;

  /// Fumaça vermelha do pagamento recusado ou estornado.
  Color get smokeBright => AppSceneColorValues.smokeBright;
  Color get smokeBase => AppSceneColorValues.smokeBase;
  Color get smokePuffCenter => AppSceneColorValues.smokePuffCenter;
  Color get smokePuff => AppSceneColorValues.smokePuff;

  /// Banner de promoção (prévia 04): gradiente, xícara do canto e selo "Promo".
  Color get bannerStart => AppCoffeeArtValues.bannerStart;
  Color get bannerEnd => AppCoffeeArtValues.bannerEnd;
  List<(Color?, double)> get bannerCup => AppCoffeeArtValues.bannerCup;
  Color get promoTag => AppColors.red;

  /// Anéis dos quatro cafés "fotografados" (null = `primaryContainer`).
  List<List<(Color?, double)>> get coffeeArt => AppCoffeeArtValues.variants;

  /// Gradiente do palco escuro.
  LinearGradient get stageGradient => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [stageStart, stageEnd],
      );
}
