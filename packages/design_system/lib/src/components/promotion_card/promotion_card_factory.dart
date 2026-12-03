import 'package:flutter/widgets.dart';

import '../action_button/action_button_factory.dart';
import 'promotion_card_view_model.dart';

abstract final class PromotionCardFactory {
  /// [endsAt] em UTC; a validade aparece no dia de Palmas (UTC−3).
  static PromotionCardViewModel make({
    required String tag,
    required String title,
    required String rule,
    required DateTime? endsAt,
    required String couponCode,
    required bool isSaved,
    bool isSaving = false,
    bool hasProducts = false,
    bool isHighlighted = false,
    String? imageSource,
    VoidCallback? onSave,
    VoidCallback? onSeeProducts,
  }) {
    String validity() {
      if (endsAt == null) return 'Por tempo limitado';
      final d = endsAt.toUtc().subtract(const Duration(hours: 3));
      return 'Válido até ${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';
    }

    return PromotionCardViewModel(
      tag: tag,
      title: title,
      rule: rule,
      validityLabel: validity(),
      couponCode: couponCode,
      isHighlighted: isHighlighted,
      imageSource: imageSource,
      saveButton: isSaved
          ? ActionButtonFactory.secondary(label: 'Salvo', isEnabled: false, expand: false)
          : ActionButtonFactory.primary(label: 'Salvar cupom', onPressed: onSave, isLoading: isSaving, expand: false),
      productsButton: hasProducts ? ActionButtonFactory.outline(label: 'Ver cafés', onPressed: onSeeProducts) : null,
    );
  }
}
