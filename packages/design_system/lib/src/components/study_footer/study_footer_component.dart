import 'package:flutter/material.dart';

import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';
import 'study_footer_view_model.dart';

class StudyFooterComponent extends StatelessWidget {
  const StudyFooterComponent({super.key, required this.viewModel, this.onDark = false});

  final StudyFooterViewModel viewModel;

  /// Sobre o fundo escuro do herói (login/onboarding).
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final muted = onDark ? c.onHeroMuted : c.textSecondary;
    final link = onDark ? c.onHero : c.primary;
    Widget item(String label, VoidCallback onTap) => Semantics(
          button: true,
          link: true,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxs, vertical: AppSpacing.xs),
              child: Text(label, style: AppTypography.captionStrong.copyWith(color: link, decoration: TextDecoration.underline, decorationColor: link)),
            ),
          ),
        );
    final dot = Text('·', style: AppTypography.caption.copyWith(color: muted));
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(viewModel.note, style: AppTypography.caption.copyWith(color: muted), textAlign: TextAlign.center),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            item('Termos', viewModel.onTerms),
            dot,
            item('Privacidade', viewModel.onPrivacy),
            dot,
            item('Créditos', viewModel.onCredits),
          ],
        ),
      ],
    );
  }
}
