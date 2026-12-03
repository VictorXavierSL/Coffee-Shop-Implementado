import 'package:flutter/material.dart';

import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';
import 'password_rules_view_model.dart';

class PasswordRulesComponent extends StatelessWidget {
  const PasswordRulesComponent({super.key, required this.viewModel});

  final PasswordRulesViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final rule in viewModel.rules)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xxs),
            child: Semantics(
              label: '${rule.label}: ${rule.met ? 'cumprido' : 'falta'}',
              excludeSemantics: true,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedSwitcher(
                    duration: AppDurations.fast,
                    child: Icon(
                      rule.met ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                      key: ValueKey(rule.met),
                      size: 16,
                      color: rule.met ? c.success : c.textMuted,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(rule.label, style: AppTypography.caption.copyWith(color: rule.met ? c.textBody : c.textSecondary)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
