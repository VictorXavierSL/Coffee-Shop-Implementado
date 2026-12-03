import 'password_rules_view_model.dart';

abstract final class PasswordRulesFactory {
  /// Regras do servidor (005 R10): 8 a 72 caracteres, ao menos uma letra e um número.
  static PasswordRulesViewModel forPassword(String password) => PasswordRulesViewModel(rules: [
        PasswordRule(label: 'Ao menos 8 caracteres', met: password.length >= 8 && password.length <= 72),
        PasswordRule(label: 'Ao menos uma letra', met: RegExp(r'[A-Za-zÀ-ÿ]').hasMatch(password)),
        PasswordRule(label: 'Ao menos um número', met: RegExp(r'\d').hasMatch(password)),
      ]);
}
