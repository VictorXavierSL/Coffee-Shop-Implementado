import 'package:flutter/widgets.dart';

/// Situação mostrada no selo da linha (025 R1).
enum AdminProductTileStatus { active, unavailable, archived }

/// Uma linha da lista do cardápio no Painel de ADM (025 US1): nome, categoria, preços por tamanho,
/// selo da situação e o aviso de prejuízo quando algum tamanho custa mais do que vende.
@immutable
class AdminProductTileViewModel {
  const AdminProductTileViewModel({
    required this.name,
    required this.categoryLabel,
    required this.pricesLabel,
    required this.status,
    required this.statusLabel,
    this.lossWarning,
    this.onTap,
  });

  final String name;

  /// "Gelados".
  final String categoryLabel;

  /// "P R$ 9,90 · M R$ 12,90 · G R$ 15,90".
  final String pricesLabel;
  final AdminProductTileStatus status;

  /// "Ativo", "Indisponível" ou "Arquivado".
  final String statusLabel;

  /// "Este tamanho dá prejuízo." (ou `null`).
  final String? lossWarning;
  final VoidCallback? onTap;
}
