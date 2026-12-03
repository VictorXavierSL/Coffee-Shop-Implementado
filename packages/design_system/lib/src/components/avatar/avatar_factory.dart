import 'package:flutter/widgets.dart';

import 'avatar_view_model.dart';

abstract final class AvatarFactory {
  /// Iniciais a partir do nome: primeira letra do primeiro e do último nome.
  static String initialsOf(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    return (parts.first[0] + (parts.length > 1 ? parts.last[0] : '')).toUpperCase();
  }

  static AvatarViewModel make({required String name, ImageProvider? image, AvatarSize size = AvatarSize.medium}) =>
      AvatarViewModel(initials: initialsOf(name), image: image, size: size, semanticLabel: 'Foto de $name');
}
