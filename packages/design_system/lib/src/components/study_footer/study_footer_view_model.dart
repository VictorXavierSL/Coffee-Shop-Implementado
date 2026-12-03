import 'package:flutter/widgets.dart';

/// Rodapé "projeto de estudo" com os links de Termos, Política e Créditos (021-A, prévia 04).
@immutable
class StudyFooterViewModel {
  const StudyFooterViewModel({
    required this.note,
    required this.onTerms,
    required this.onPrivacy,
    required this.onCredits,
  });

  final String note;
  final VoidCallback onTerms;
  final VoidCallback onPrivacy;
  final VoidCallback onCredits;
}
