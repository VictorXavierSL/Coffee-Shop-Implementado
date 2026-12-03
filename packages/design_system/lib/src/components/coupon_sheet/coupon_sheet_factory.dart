import 'package:flutter/widgets.dart';

import '../action_button/action_button_factory.dart';
import '../text_field/app_text_field_factory.dart';
import 'coupon_sheet_view_model.dart';

/// Dados de um cupom da carteira para a folha.
typedef CouponSheetEntry = ({String code, String rule, DateTime expiresAt});

abstract final class CouponSheetFactory {
  static CouponSheetViewModel make({
    required List<CouponSheetEntry> coupons,
    required ValueChanged<String> onCodeChanged,
    required VoidCallback? onApply,
    required ValueChanged<String> onUse,
    required DateTime now,
    String code = '',
    String? errorText,
    String? appliedCode,
    String? applyingCode,
    bool isLoadingWallet = false,
  }) {
    String validity(DateTime expiresAt) {
      DateTime day(DateTime d) {
        final l = d.toUtc().subtract(const Duration(hours: 3));
        return DateTime.utc(l.year, l.month, l.day);
      }

      final e = day(expiresAt);
      if (e == day(now)) return 'Vence hoje';
      return 'Vence em ${e.day.toString().padLeft(2, '0')}/${e.month.toString().padLeft(2, '0')}';
    }

    final busy = applyingCode != null;
    return CouponSheetViewModel(
      title: 'Adicionar cupom',
      codeField: AppTextFieldFactory.text(
        label: 'Código do cupom',
        hint: 'Ex.: CAFE10',
        initialValue: code,
        errorText: errorText,
        onChanged: onCodeChanged,
        maxLength: 20,
      ),
      applyButton: ActionButtonFactory.primary(
        label: 'Aplicar',
        onPressed: onApply,
        isEnabled: code.trim().isNotEmpty && !busy,
        isLoading: busy && applyingCode == code.trim().toUpperCase(),
      ),
      walletTitle: 'Seus cupons',
      emptyText: 'Você ainda não tem cupons salvos.',
      isLoadingWallet: isLoadingWallet,
      items: [
        for (final c in coupons)
          CouponSheetItemViewModel(
            code: c.code,
            rule: c.rule,
            validityLabel: validity(c.expiresAt),
            isApplied: c.code == appliedCode,
            useButton: c.code == appliedCode
                ? ActionButtonFactory.secondary(label: 'Aplicado', isEnabled: false, expand: false)
                : ActionButtonFactory.primary(
                    label: 'Usar',
                    onPressed: busy ? null : () => onUse(c.code),
                    isLoading: applyingCode == c.code,
                    expand: false,
                  ),
          ),
      ],
    );
  }
}
