import 'package:flutter/widgets.dart';

/// Caneca do perfil (010): a foto na superfície do café; sem foto (ou se ela falhar), as iniciais.
@immutable
class ProfileMugViewModel {
  const ProfileMugViewModel({required this.initials, required this.semanticLabel, this.image, this.size = 180, this.onTap});

  final String initials;
  final String semanticLabel;
  final ImageProvider? image;

  /// Altura da caneca (a largura inclui a alça).
  final double size;

  /// Tocar na caneca abre "Trocar foto" (edição).
  final VoidCallback? onTap;
}
