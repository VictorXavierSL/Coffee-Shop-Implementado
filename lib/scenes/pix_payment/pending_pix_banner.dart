import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/inter_screens/inter_screen_texts.dart';

/// "Você tem um Pix aguardando pagamento" com "Ver Pix" (015 US3), no pedido e no painel.
class PendingPixBanner extends StatelessWidget {
  const PendingPixBanner({super.key, required this.onView});

  final VoidCallback onView;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: c.primaryContainer,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: [
          Icon(Icons.qr_code_2_rounded, color: c.primary),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(InterScreenTexts.pixPending, style: AppTypography.titleSmall.copyWith(color: c.textBody)),
                Text(InterScreenTexts.pixPendingMessage,
                    style: AppTypography.caption.copyWith(color: c.textSecondary)),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          ActionButtonComponent(viewModel: ActionButtonFactory.outline(label: 'Ver Pix', onPressed: onView)),
        ],
      ),
    );
  }
}
