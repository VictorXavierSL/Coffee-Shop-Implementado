import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import 'account_state_view_model.dart';

/// Tela inteira (030): animação tocada uma vez e parada no quadro final, título, motivo e ações.
/// Rola quando o motivo é longo ou a tela é pequena.
class AccountStateView extends StatefulWidget {
  const AccountStateView({super.key, required this.viewModel});
  final AccountStateViewModel viewModel;

  @override
  State<AccountStateView> createState() => _AccountStateViewState();
}

class _AccountStateViewState extends State<AccountStateView> {
  AccountStateViewModel get vm => widget.viewModel;

  @override
  void dispose() {
    vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: false,
        child: Scaffold(
          body: SafeArea(
            child: ListenableBuilder(
              listenable: vm,
              builder: (context, _) {
                final c = context.colors;
                return Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          StateAnimationView(id: vm.animation, dimension: 200, playToken: vm.playToken),
                          const SizedBox(height: AppSpacing.lg),
                          Text(vm.title,
                              textAlign: TextAlign.center,
                              style: AppTypography.headline.copyWith(color: c.textPrimary)),
                          if (vm.reasonText case final reason?) ...[
                            const SizedBox(height: AppSpacing.sm),
                            Text(reason,
                                textAlign: TextAlign.center, style: AppTypography.body.copyWith(color: c.textBody)),
                          ],
                          const SizedBox(height: AppSpacing.sm),
                          Text(vm.message,
                              textAlign: TextAlign.center, style: AppTypography.body.copyWith(color: c.textSecondary)),
                          const SizedBox(height: AppSpacing.xl),
                          if (vm.canRetry) ...[
                            ActionButtonComponent(viewModel: vm.retryButton),
                            const SizedBox(height: AppSpacing.sm),
                          ],
                          ActionButtonComponent(viewModel: vm.loginButton),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      );
}
