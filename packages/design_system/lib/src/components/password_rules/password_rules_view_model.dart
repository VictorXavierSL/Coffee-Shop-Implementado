import 'package:flutter/widgets.dart';

/// Um requisito da senha nova e se já foi cumprido.
@immutable
class PasswordRule {
  const PasswordRule({required this.label, required this.met});
  final String label;
  final bool met;
}

/// Lista de requisitos da senha (005 US2 e US6): mostra o que falta enquanto a pessoa digita.
@immutable
class PasswordRulesViewModel {
  const PasswordRulesViewModel({required this.rules});
  final List<PasswordRule> rules;

  bool get allMet => rules.every((r) => r.met);
}
