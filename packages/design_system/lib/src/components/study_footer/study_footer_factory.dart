import 'package:flutter/widgets.dart';

import 'study_footer_view_model.dart';

abstract final class StudyFooterFactory {
  static StudyFooterViewModel make({
    required VoidCallback onTerms,
    required VoidCallback onPrivacy,
    required VoidCallback onCredits,
  }) =>
      StudyFooterViewModel(
        note: 'Projeto de estudo · sem fins comerciais',
        onTerms: onTerms,
        onPrivacy: onPrivacy,
        onCredits: onCredits,
      );
}
