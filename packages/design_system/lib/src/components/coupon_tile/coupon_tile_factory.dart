import 'package:flutter/widgets.dart';

import 'coupon_tile_view_model.dart';

abstract final class CouponTileFactory {
  static CouponTileViewModel available({
    required String code,
    required String rule,
    required String dateLabel,
    bool expiresToday = false,
    bool isLoading = false,
    VoidCallback? onUse,
  }) =>
      CouponTileViewModel(
        code: code,
        rule: rule,
        dateLabel: dateLabel,
        badge: expiresToday ? 'Vence hoje' : null,
        isLoading: isLoading,
        onUse: onUse,
      );

  static CouponTileViewModel past({required String code, required String rule, required String dateLabel}) =>
      CouponTileViewModel(code: code, rule: rule, dateLabel: dateLabel, dimmed: true);
}
