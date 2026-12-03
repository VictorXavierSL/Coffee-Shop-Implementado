import 'package:flutter/widgets.dart';

/// Card "GRÃO" do detalhe (006): saco de grãos, nome do grão e a origem.
@immutable
class BeanCardViewModel {
  const BeanCardViewModel({required this.name, required this.detail, this.artKey});

  final String name;

  /// Já formatado pela cena ("Origem: MG · torra média").
  final String detail;

  /// Chave do [BeanBagRegistry]; ausente = saco padrão.
  final String? artKey;
}
