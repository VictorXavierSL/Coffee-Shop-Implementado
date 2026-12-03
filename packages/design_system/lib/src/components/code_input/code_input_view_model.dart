import 'package:flutter/widgets.dart';

/// Campo do código de 6 dígitos (recuperação de senha, 005 US6).
@immutable
class CodeInputViewModel {
  const CodeInputViewModel({
    required this.onChanged,
    this.length = 6,
    this.errorText,
    this.autofocus = false,
    this.semanticLabel = 'Código de 6 dígitos',
  });

  final int length;
  final ValueChanged<String> onChanged;
  final String? errorText;
  final bool autofocus;
  final String semanticLabel;
}
