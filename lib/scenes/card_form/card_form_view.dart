import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import 'card_form_view_model.dart';

class CardFormView extends StatefulWidget {
  const CardFormView({super.key, required this.viewModel});
  final CardFormViewModel viewModel;

  @override
  State<CardFormView> createState() => _CardFormViewState();
}

class _CardFormViewState extends State<CardFormView> {
  CardFormViewModel get vm => widget.viewModel;

  @override
  void dispose() {
    vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) vm.leave();
      },
      child: Scaffold(
        body: SafeArea(
          child: ListenableBuilder(
            listenable: vm,
            builder: (context, _) => Column(
              children: [
                TopBarComponent(viewModel: vm.topBar),
                Expanded(
                  child: AutofillGroup(
                    child: ListView(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      children: [
                        CardPreviewComponent(viewModel: vm.preview),
                        const SizedBox(height: AppSpacing.xs),
                        Text('Cartão só de demonstração: o formato é conferido, mas nada é cobrado.',
                            style: AppTypography.caption.copyWith(color: c.textSecondary)),
                        const SizedBox(height: AppSpacing.lg),
                        AppTextFieldComponent(viewModel: vm.numberField),
                        const SizedBox(height: AppSpacing.md),
                        AppTextFieldComponent(viewModel: vm.holderField),
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: AppTextFieldComponent(
                                  viewModel: vm.expiryField),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child:
                                  AppTextFieldComponent(viewModel: vm.cvvField),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: ActionButtonComponent(viewModel: vm.saveButton),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
