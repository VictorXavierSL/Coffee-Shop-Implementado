import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/admin_scene.dart';
import '../../app/inter_screens/inter_screen_host.dart';
import 'admin_product_form_view_model.dart';

class AdminProductFormView extends StatefulWidget {
  const AdminProductFormView({super.key, required this.viewModel});
  final AdminProductFormViewModel viewModel;

  @override
  State<AdminProductFormView> createState() => _AdminProductFormViewState();
}

class _AdminProductFormViewState extends State<AdminProductFormView> {
  AdminProductFormViewModel get vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    vm.load();
  }

  @override
  void dispose() {
    vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => InterScreenHost(
        controller: vm,
        child: ListenableBuilder(
          listenable: vm,
          builder: (context, _) {
            final c = context.colors;
            Widget error(String? text) => text == null
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(text, style: AppTypography.caption.copyWith(color: c.danger)),
                  );
            final remove = vm.removeButton;
            return Scaffold(
              appBar: TopBarComponent(viewModel: vm.topBar),
              body: !vm.isReady
                  ? const SizedBox.shrink()
                  : AdminPage(
                      children: [
                        AppTextFieldComponent(viewModel: vm.nameField),
                        const SizedBox(height: AppSpacing.sm),
                        AppTextFieldComponent(viewModel: vm.subtitleField),
                        const SizedBox(height: AppSpacing.sm),
                        AppTextFieldComponent(viewModel: vm.descriptionField),
                        const AdminSectionTitle('Categoria'),
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: [for (final chip in vm.categoryChips) SelectableChipComponent(viewModel: chip)],
                        ),
                        error(vm.categoryError),
                        const AdminSectionTitle('Grão e sabor'),
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: [for (final chip in vm.beanChips) SelectableChipComponent(viewModel: chip)],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: [for (final chip in vm.tasteChips) SelectableChipComponent(viewModel: chip)],
                        ),
                        if (vm.profileFields.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.sm),
                          GridView.count(
                            crossAxisCount: 2,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            mainAxisSpacing: AppSpacing.xs,
                            crossAxisSpacing: AppSpacing.xs,
                            childAspectRatio: 2.2,
                            children: [for (final f in vm.profileFields) AppTextFieldComponent(viewModel: f)],
                          ),
                        ],
                        const AdminSectionTitle('Situação'),
                        SegmentedControlComponent(viewModel: vm.statusControl),
                        const AdminSectionTitle('Tamanhos, preço e custo'),
                        for (final row in vm.sizeRows) ...[
                          PriceCostRowComponent(viewModel: row),
                          const SizedBox(height: AppSpacing.xs),
                        ],
                        error(vm.sizesError),
                        const AdminSectionTitle('Adicionais aceitos'),
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: [for (final chip in vm.extraChips) SelectableChipComponent(viewModel: chip)],
                        ),
                        const AdminSectionTitle('Foto'),
                        Text(vm.photoLabel, style: AppTypography.caption.copyWith(color: c.textSecondary)),
                        const SizedBox(height: AppSpacing.xs),
                        ActionButtonComponent(viewModel: vm.photoButton),
                        const SizedBox(height: AppSpacing.lg),
                        ActionButtonComponent(viewModel: vm.saveButton),
                        if (remove != null) ...[
                          const SizedBox(height: AppSpacing.sm),
                          ActionButtonComponent(viewModel: remove),
                        ],
                      ],
                    ),
            );
          },
        ),
      );
}
