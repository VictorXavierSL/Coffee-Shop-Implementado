import 'package:flutter/material.dart';

import '../../animations/state_animation_id.dart';
import '../../animations/state_animation_view.dart';
import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';
import '../action_button/action_button_component.dart';
import 'order_cancelled_view_model.dart';

/// A animação toca uma vez; a mensagem e os botões aparecem no marco `message` (2000 ms).
class OrderCancelledComponent extends StatefulWidget {
  const OrderCancelledComponent({super.key, required this.viewModel});

  final OrderCancelledViewModel viewModel;

  @override
  State<OrderCancelledComponent> createState() => _OrderCancelledComponentState();
}

class _OrderCancelledComponentState extends State<OrderCancelledComponent> {
  bool _done = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final show = _done || reduce;
    return ColoredBox(
      color: c.background,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            children: [
              const Spacer(),
              StateAnimationView(
                id: StateAnimationId.orderCancelled,
                dimension: 200,
                onMark: (m) {
                  if (m == 'message') setState(() => _done = true);
                },
                onCompleted: () => setState(() => _done = true),
              ),
              const SizedBox(height: AppSpacing.md),
              AnimatedOpacity(
                opacity: show ? 1 : 0,
                duration: const Duration(milliseconds: 250),
                child: Text(widget.viewModel.message,
                    textAlign: TextAlign.center, style: AppTypography.headline.copyWith(color: c.textPrimary)),
              ),
              const Spacer(),
              if (show) ...[
                ActionButtonComponent(viewModel: widget.viewModel.primary),
                const SizedBox(height: AppSpacing.sm),
                ActionButtonComponent(viewModel: widget.viewModel.secondary),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
