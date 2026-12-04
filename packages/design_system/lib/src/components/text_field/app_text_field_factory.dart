import 'package:flutter/services.dart';

import 'app_text_field_view_model.dart';

abstract final class AppTextFieldFactory {
  static AppTextFieldViewModel email({
    String label = 'E-mail',
    String hint = 'voce@email.com',
    String initialValue = '',
    String? errorText,
    bool isEnabled = true,
    ValueChanged<String>? onChanged,
  }) {
    return AppTextFieldViewModel(
      kind: AppTextFieldKind.email,
      label: label,
      hint: hint,
      initialValue: initialValue,
      errorText: errorText,
      isEnabled: isEnabled,
      onChanged: onChanged,
    );
  }

  static AppTextFieldViewModel password({
    String label = 'Senha',
    String hint = 'Sua senha',
    String initialValue = '',
    String? errorText,
    bool isEnabled = true,
    ValueChanged<String>? onChanged,
    ValueChanged<String>? onSubmitted,
  }) {
    return AppTextFieldViewModel(
      kind: AppTextFieldKind.password,
      label: label,
      hint: hint,
      initialValue: initialValue,
      errorText: errorText,
      isEnabled: isEnabled,
      textInputAction: TextInputAction.done,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
    );
  }

  static AppTextFieldViewModel text({
    required String label,
    String? hint,
    String initialValue = '',
    String? errorText,
    bool isEnabled = true,
    ValueChanged<String>? onChanged,
    int? maxLength,
  }) {
    return AppTextFieldViewModel(
      kind: AppTextFieldKind.text,
      label: label,
      hint: hint,
      initialValue: initialValue,
      errorText: errorText,
      isEnabled: isEnabled,
      onChanged: onChanged,
      maxLength: maxLength,
    );
  }

  /// Campos do cadastro de cartão (011-A).
  static AppTextFieldViewModel card({
    required AppTextFieldKind kind,
    required String label,
    String? hint,
    String? errorText,
    ValueChanged<String>? onChanged,
  }) {
    return AppTextFieldViewModel(kind: kind, label: label, hint: hint, errorText: errorText, onChanged: onChanged);
  }

  /// E-mail ou nome de usuário (005 US1).
  static AppTextFieldViewModel identifier({
    String label = 'E-mail ou usuário',
    String hint = 'voce@email.com ou seu usuário',
    String initialValue = '',
    String? errorText,
    bool isEnabled = true,
    ValueChanged<String>? onChanged,
  }) =>
      AppTextFieldViewModel(
        kind: AppTextFieldKind.identifier,
        label: label,
        hint: hint,
        initialValue: initialValue,
        errorText: errorText,
        isEnabled: isEnabled,
        onChanged: onChanged,
      );

  /// Só dígitos e hífen (CEP, 014-A).
  static AppTextFieldViewModel number({
    required String label,
    String? hint,
    String initialValue = '',
    String? errorText,
    bool isEnabled = true,
    ValueChanged<String>? onChanged,
  }) =>
      AppTextFieldViewModel(
        kind: AppTextFieldKind.number,
        label: label,
        hint: hint,
        initialValue: initialValue,
        errorText: errorText,
        isEnabled: isEnabled,
        onChanged: onChanged,
      );

  /// Valor em R$ ou percentual (Painel de ADM, 025): "12,90".
  static AppTextFieldViewModel money({
    required String label,
    String? hint,
    String initialValue = '',
    String? errorText,
    bool isEnabled = true,
    ValueChanged<String>? onChanged,
  }) =>
      AppTextFieldViewModel(
        kind: AppTextFieldKind.money,
        label: label,
        hint: hint,
        initialValue: initialValue,
        errorText: errorText,
        isEnabled: isEnabled,
        onChanged: onChanged,
      );

  /// Busca escura do cabeçalho da Home.
  static AppTextFieldViewModel search({
    String hint = 'Buscar café',
    String initialValue = '',
    ValueChanged<String>? onChanged,
    ValueChanged<String>? onSubmitted,
  }) {
    return AppTextFieldViewModel(
      kind: AppTextFieldKind.search,
      hint: hint,
      initialValue: initialValue,
      textInputAction: TextInputAction.search,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
    );
  }
}
