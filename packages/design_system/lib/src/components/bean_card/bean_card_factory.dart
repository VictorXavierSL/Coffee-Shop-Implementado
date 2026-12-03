import 'bean_card_view_model.dart';

abstract final class BeanCardFactory {
  /// [origin] e [roast] vazios saem da linha de detalhe.
  static BeanCardViewModel make({required String name, String? origin, String? roast, String? artKey}) {
    final parts = [
      if (origin != null && origin.isNotEmpty) 'Origem: $origin',
      if (roast != null && roast.isNotEmpty) roast,
    ];
    return BeanCardViewModel(name: name, detail: parts.join(' · '), artKey: artKey);
  }
}
