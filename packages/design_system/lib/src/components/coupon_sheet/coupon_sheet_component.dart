import 'package:flutter/material.dart';

import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';
import '../action_button/action_button_component.dart';
import '../text_field/app_text_field_component.dart';
import 'coupon_sheet_view_model.dart';

class CouponSheetComponent extends StatelessWidget {
  const CouponSheetComponent({super.key, required this.viewModel});

  final CouponSheetViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final vm = viewModel;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(vm.title, style: AppTypography.headline.copyWith(color: c.textPrimary)),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: AppTextFieldComponent(viewModel: vm.codeField)),
              const SizedBox(width: AppSpacing.sm),
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.lg),
                child: SizedBox(width: 112, child: ActionButtonComponent(viewModel: vm.applyButton)),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(vm.walletTitle, style: AppTypography.title.copyWith(color: c.textBody)),
          const SizedBox(height: AppSpacing.sm),
          if (vm.isLoadingWallet)
            const Padding(
              padding: EdgeInsets.all(AppSpacing.md),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (vm.items.isEmpty)
            Text(vm.emptyText, style: AppTypography.body.copyWith(color: c.textSecondary))
          else
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: vm.items.length,
                separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
                itemBuilder: (context, i) => _Item(item: vm.items[i]),
              ),
            ),
        ],
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({required this.item});

  final CouponSheetItemViewModel item;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: item.isApplied ? c.primaryContainer : c.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: item.isApplied ? c.primary : c.surfaceVariant),
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              label: '${item.code}, ${item.rule}, ${item.validityLabel}',
              excludeSemantics: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.code, style: AppTypography.titleSmall.copyWith(color: c.primary, letterSpacing: 1)),
                  Text(item.rule, style: AppTypography.caption.copyWith(color: c.textBody)),
                  const SizedBox(height: 2),
                  Text(item.validityLabel, style: AppTypography.caption.copyWith(color: c.textSecondary)),
                ],
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          ActionButtonComponent(viewModel: item.useButton),
        ],
      ),
    );
  }
}
