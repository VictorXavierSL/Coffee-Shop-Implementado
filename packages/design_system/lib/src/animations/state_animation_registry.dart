import 'package:flutter/material.dart';

import '../foundations/app_theme.dart';
import 'account_blocked/account_blocked.dart';
import 'account_review/account_review.dart';
import 'coffee_pass/coffee_pass.dart';
import 'delivery_at_door/delivery_at_door.dart';
import 'order_cancelled/order_cancelled.dart';
import 'coffee_spilled/coffee_spilled.dart';
import 'coffee_spilled_recover/coffee_spilled_recover.dart';
import 'coffee_spilled_retry_fail/coffee_spilled_retry_fail.dart';
import 'coffee_steaming/coffee_steaming.dart';
import 'common/state_painter.dart';
import 'cup_empty/cup_empty.dart';
import 'cup_empty_recover/cup_empty_recover.dart';
import 'no_internet/no_internet.dart';
import 'no_internet_return/no_internet_return.dart';
import 'payment_failure/payment_failure.dart';
import 'payment_success/payment_success.dart';
import 'server_down/server_down.dart';
import 'server_down_recover/server_down_recover.dart';
import 'server_down_retry_fail/server_down_retry_fail.dart';
import 'state_animation_id.dart';

/// Desenha o quadro do instante [ms] (ms desde o início) de uma animação.
typedef StateAnimationBuilder = Widget Function(BuildContext context, double ms);

/// Registro `id → desenho` (spec 003 A3, US5).
///
/// Trocar a animação de um id = `register(id, outroBuilder)`; nenhuma cena muda. Sem builder,
/// vale a ilustração estática do id e, se ela também faltar, um ícone do Material.
class StateAnimationRegistry {
  StateAnimationRegistry._() {
    resetToDefaults();
  }

  static final StateAnimationRegistry instance = StateAnimationRegistry._();

  final _builders = <StateAnimationId, StateAnimationBuilder>{};
  final _statics = <StateAnimationId, WidgetBuilder>{};

  /// Registra (ou troca) o desenho de [id]. [staticBuilder] é a ilustração parada.
  void register(StateAnimationId id, StateAnimationBuilder builder, {WidgetBuilder? staticBuilder}) {
    _builders[id] = builder;
    if (staticBuilder != null) _statics[id] = staticBuilder;
  }

  /// Tira o desenho animado de [id] (e a ilustração, se [alsoStatic]).
  void unregister(StateAnimationId id, {bool alsoStatic = false}) {
    _builders.remove(id);
    if (alsoStatic) _statics.remove(id);
  }

  bool hasBuilder(StateAnimationId id) => _builders.containsKey(id);

  /// O desenho de [id], com o fallback estático → ícone.
  StateAnimationBuilder resolve(StateAnimationId id) {
    final builder = _builders[id];
    if (builder != null) return builder;
    final still = _statics[id];
    if (still != null) return (context, _) => still(context);
    return (context, _) => FittedBox(
          child: Icon(fallbackIcon(id), size: 96, color: context.colors.textSecondary),
        );
  }

  static IconData fallbackIcon(StateAnimationId id) => switch (id) {
        StateAnimationId.serverDown ||
        StateAnimationId.serverDownRecover ||
        StateAnimationId.serverDownRetryFail =>
          Icons.cloud_off_rounded,
        StateAnimationId.noInternet || StateAnimationId.noInternetReturn => Icons.wifi_off_rounded,
        StateAnimationId.paymentSuccess => Icons.check_circle_outline_rounded,
        StateAnimationId.paymentFailure => Icons.cancel_outlined,
        StateAnimationId.cupEmpty || StateAnimationId.cupEmptyRecover => Icons.coffee_outlined,
        StateAnimationId.deliveryAtDoor => Icons.delivery_dining_rounded,
        StateAnimationId.accountReview || StateAnimationId.accountReviewRetry => Icons.manage_search_rounded,
        StateAnimationId.accountBlocked => Icons.block_rounded,
        _ => Icons.local_cafe_outlined,
      };

  /// Volta aos desenhos do Design System (Flutter puro, a partir da prévia 04).
  void resetToDefaults() {
    _builders.clear();
    _statics.clear();
    final painters = <StateAnimationId, StatePainter Function(double ms, BuildContext context)>{
      StateAnimationId.coffeeSteaming: (ms, c) => CoffeeSteamingPainter(ms: ms, colors: c.colors),
      StateAnimationId.coffeeSpilled: (ms, c) => CoffeeSpilledPainter(ms: ms, colors: c.colors),
      StateAnimationId.coffeeSpilledRecover: (ms, c) => CoffeeSpilledRecoverPainter(ms: ms, colors: c.colors),
      StateAnimationId.coffeeSpilledRetryFail: (ms, c) => CoffeeSpilledRetryFailPainter(ms: ms, colors: c.colors),
      StateAnimationId.cupEmpty: (ms, c) => CupEmptyPainter(ms: ms, colors: c.colors),
      StateAnimationId.cupEmptyRecover: (ms, c) => CupEmptyRecoverPainter(ms: ms, colors: c.colors),
      StateAnimationId.serverDown: (ms, c) => ServerDownPainter(ms: ms, colors: c.colors),
      StateAnimationId.serverDownRecover: (ms, c) => ServerDownRecoverPainter(ms: ms, colors: c.colors),
      StateAnimationId.serverDownRetryFail: (ms, c) => ServerDownRetryFailPainter(ms: ms, colors: c.colors),
      StateAnimationId.noInternet: (ms, c) => NoInternetPainter(ms: ms, colors: c.colors),
      StateAnimationId.noInternetReturn: (ms, c) => NoInternetReturnPainter(ms: ms, colors: c.colors),
      StateAnimationId.paymentSuccess: (ms, c) => PaymentSuccessPainter(ms: ms, colors: c.colors),
      StateAnimationId.paymentFailure: (ms, c) => PaymentFailurePainter(ms: ms, colors: c.colors),
      StateAnimationId.coffeePass: (ms, c) => CoffeePassPainter(ms: ms, colors: c.colors),
      StateAnimationId.deliveryAtDoor: (ms, c) => DeliveryAtDoorPainter(ms: ms, colors: c.colors),
      StateAnimationId.orderCancelled: (ms, c) => OrderCancelledPainter(ms: ms, colors: c.colors),
      StateAnimationId.accountReview: (ms, c) => AccountReviewPainter(ms: ms, colors: c.colors), // 030
      StateAnimationId.accountReviewRetry: (ms, c) => AccountReviewRetryPainter(ms: ms, colors: c.colors),
      StateAnimationId.accountBlocked: (ms, c) => AccountBlockedPainter(ms: ms, colors: c.colors),
    };
    for (final entry in painters.entries) {
      final id = entry.key;
      final make = entry.value;
      _builders[id] = (context, ms) => CustomPaint(painter: make(ms, context), size: Size.infinite);
      // Ilustração parada = quadro final.
      _statics[id] = (context) =>
          CustomPaint(painter: make(id.timeline.durationMs.toDouble(), context), size: Size.infinite);
    }
  }
}
