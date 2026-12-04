import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/admin_scene.dart';
import '../../app/inter_screens/inter_screen_host.dart';
import 'admin_coupon_form_view_model.dart';

class AdminCouponFormView extends StatefulWidget {
  const AdminCouponFormView({super.key, required this.viewModel});
  final AdminCouponFormViewModel viewModel;

  @override
  State<AdminCouponFormView> createState() => _AdminCouponFormViewState();
}

class _AdminCouponFormViewState extends State<AdminCouponFormView> {
  AdminCouponFormViewModel get vm => widget.viewModel;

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
            final usage = vm.usageLabel;
            const gap = SizedBox(height: AppSpacing.sm);
            return Scaffold(
              appBar: TopBarComponent(viewModel: vm.topBar),
              body: !vm.isReady
                  ? const SizedBox.shrink()
                  : AdminPage(
                      children: [
                        if (usage != null) ...[
                          Text(usage, style: AppTypography.titleSmall.copyWith(color: context.colors.textPrimary)),
                          gap,
                        ],
                        AppTextFieldComponent(viewModel: vm.codeField),
                        gap,
                        SegmentedControlComponent(viewModel: vm.kindControl),
                        gap,
                        AppTextFieldComponent(viewModel: vm.valueField),
                        gap,
                        AppTextFieldComponent(viewModel: vm.minField),
                        gap,
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: AppTextFieldComponent(viewModel: vm.startsField)),
                            const SizedBox(width: AppSpacing.xs),
                            Expanded(child: AppTextFieldComponent(viewModel: vm.endsField)),
                          ],
                        ),
                        gap,
                        AppTextFieldComponent(viewModel: vm.ruleField),
                        gap,
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: [for (final c in vm.optionChips) SelectableChipComponent(viewModel: c)],
                        ),
                        const AdminSectionTitle('Compatibilidade'),
                        CompatibilityPickerComponent(viewModel: vm.compatibility),
                        const SizedBox(height: AppSpacing.lg),
                        ActionButtonComponent(viewModel: vm.saveButton),
                      ],
                    ),
            );
          },
        ),
      );
}
