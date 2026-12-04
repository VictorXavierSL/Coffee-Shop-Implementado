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

  /// Frente do cartão no cadastro (011-A): gradiente por bandeira e o texto por cima, iguais nos
  /// dois temas (é a imagem de um cartão).
  (Color, Color) cardGradient(String brand) => switch (brand) {
        'visa' => (AppCardColorValues.visaStart, AppCardColorValues.visaEnd),
        'mastercard' => (AppCardColorValues.mastercardStart, AppCardColorValues.mastercardEnd),
        'elo' => (AppCardColorValues.eloStart, AppCardColorValues.eloEnd),
        _ => (AppCardColorValues.otherStart, AppCardColorValues.otherEnd),
      };
  Color get onCard => AppCardColorValues.onCard;
  Color get onCardMuted => AppCardColorValues.onCardMuted;
}

/// Valores das cores do cartão (011-A), em tons que combinam com o café do app.
abstract final class AppCardColorValues {
  static const visaStart = Color(0xFF1F3A68);
  static const visaEnd = Color(0xFF3B5B92);
  static const mastercardStart = Color(0xFF3A2A25);
  static const mastercardEnd = Color(0xFF8A4B2D);
  static const eloStart = Color(0xFF1E1E1E);
  static const eloEnd = Color(0xFF4A4A4A);
  static const otherStart = Color(0xFF6B4A35);
  static const otherEnd = Color(0xFFC67C4E);
  static const onCard = Color(0xFFFFFFFF);
  static const onCardMuted = Color(0xCCFFFFFF);
}
