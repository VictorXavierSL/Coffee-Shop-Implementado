import 'package:flutter/widgets.dart';

enum ProviderKind { google, apple }

/// "Continuar com Google" / "Continuar com Apple" (005 US3).
@immutable
class ProviderButtonViewModel {
  const ProviderButtonViewModel({required this.kind, required this.label, this.onPressed, this.isLoading = false});

  final ProviderKind kind;
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
}
