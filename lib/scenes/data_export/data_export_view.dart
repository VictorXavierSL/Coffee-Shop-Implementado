import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import 'data_export_view_model.dart';

class DataExportView extends StatefulWidget {
  const DataExportView({super.key, required this.viewModel});
  final DataExportViewModel viewModel;

  @override
  State<DataExportView> createState() => _DataExportViewState();
}

class _DataExportViewState extends State<DataExportView> {
  DataExportViewModel get vm => widget.viewModel;

  @override
  void dispose() {
    vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: vm,
        builder: (context, _) {
          final c = context.colors;
          return Scaffold(
            appBar: TopBarComponent(viewModel: vm.topBar),
            body: ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                Text(DataExportViewModel.intro, style: AppTypography.body.copyWith(color: c.textSecondary)),
                const SizedBox(height: AppSpacing.lg),
                if (vm.needsPassword) ...[
                  AppTextFieldComponent(viewModel: vm.passwordField),
                  const SizedBox(height: AppSpacing.md),
                ],
                ActionButtonComponent(viewModel: vm.button),
              ],
            ),
          );
        },
      );
}
