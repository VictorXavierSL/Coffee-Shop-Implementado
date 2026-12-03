import 'package:flutter/widgets.dart';

enum AvatarSize {
  small(40),
  medium(64),
  large(96);

  const AvatarSize(this.diameter);
  final double diameter;
}

/// Foto de perfil ou iniciais (005: boas-vindas, tela de senha, cadastro).
@immutable
class AvatarViewModel {
  const AvatarViewModel({required this.initials, this.image, this.size = AvatarSize.medium, this.semanticLabel});

  /// Até 2 letras, mostradas quando não há foto.
  final String initials;

  /// Foto já carregada (rede ou memória). `null` = iniciais.
  final ImageProvider? image;
  final AvatarSize size;
  final String? semanticLabel;
}
