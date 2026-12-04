import 'package:flutter/widgets.dart';

/// Um cartão salvo em "Meus cartões" (011-B): mini cartão, bandeira e 4 últimos, nome e validade.
@immutable
class SavedCardTileViewModel {
  const SavedCardTileViewModel({
    required this.title,
    required this.subtitle,
    required this.removeLabel,
    this.isRemoving = false,
    this.onRemove,
  });

  /// "Visa •••• 4242".
  final String title;

  /// "ANA SOUZA · 12/30".
  final String subtitle;

  /// Rótulo do leitor de tela da lixeira ("Remover Visa •••• 4242").
  final String removeLabel;
  final bool isRemoving;
  final VoidCallback? onRemove;
}
