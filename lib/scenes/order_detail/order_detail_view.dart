import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/inter_screens/inter_screen_host.dart';
import 'order_detail_view_model.dart';

class OrderDetailView extends StatefulWidget {
  const OrderDetailView({super.key, required this.viewModel});

  final OrderDetailViewModel viewModel;

  @override
  State<OrderDetailView> createState() => _OrderDetailViewState();
}

class _OrderDetailViewState extends State<OrderDetailView> with WidgetsBindingObserver {
  OrderDetailViewModel get vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    vm.load().then((_) => vm.startPolling());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) =>
      vm.setPaused(state != AppLifecycleState.resumed);

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return InterScreenHost(
      controller: vm,
      child: ListenableBuilder(
        listenable: vm,
        builder: (context, _) {
          final state = vm.contentState;
          final c = context.colors;
          return Stack(
            children: [
              Scaffold(
                appBar: TopBarComponent(viewModel: vm.topBar),
                body: state != null
                    ? StateViewComponent(viewModel: state)
                    : vm.order == null
                        ? const SizedBox.shrink()
                        : RefreshIndicator(
                            onRefresh: vm.refresh,
                            child: ListView(
                              padding: const EdgeInsets.all(AppSpacing.md),
                              children: [
                                if (vm.progress != null) ProgressStepsComponent(viewModel: vm.progress!),
                                if (vm.statusMessage != null)
                                  Text(vm.statusMessage!, style: AppTypography.title.copyWith(color: c.textPrimary)),
                                if (vm.updateError != null) ...[
                                  const SizedBox(height: AppSpacing.xs),
                                  Text(vm.updateError!, style: AppTypography.caption.copyWith(color: c.danger)),
                                ],
                                if (vm.showRateInvite) ...[
                                  const SizedBox(height: AppSpacing.sm),
                                  Container(
                                    padding: const EdgeInsets.all(AppSpacing.sm),
                                    decoration: BoxDecoration(
                                      color: c.primaryContainer,
                                      borderRadius: BorderRadius.circular(AppRadius.lg),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(Icons.star_rounded, color: c.star),
                                        const SizedBox(width: AppSpacing.xs),
                                        Expanded(
                                          child: Text('Avalie seu pedido',
                                              style: AppTypography.titleSmall.copyWith(color: c.onPrimaryContainer)),
                                        ),
                                        TextButton(onPressed: vm.openRating, child: const Text('Avaliar')),
                                      ],
                                    ),
                                  ),
                                ],
                                const SizedBox(height: AppSpacing.md),
                                for (final item in vm.items) ...[
                                  OrderItemTileComponent(viewModel: item),
                                  const SizedBox(height: AppSpacing.sm),
                                ],
                                const Divider(),
                                for (final (label, value) in vm.summaryRows)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
                                    child: Row(
                                      children: [
                                        Expanded(child: Text(label, style: AppTypography.body.copyWith(color: c.textSecondary))),
                                        Text(value, style: AppTypography.body.copyWith(color: c.textPrimary)),
                                      ],
                                    ),
                                  ),
                                const SizedBox(height: AppSpacing.xs),
                                Text('Pagamento: ${vm.paymentLabel}', style: AppTypography.caption.copyWith(color: c.textSecondary)),
                                if (vm.refundLabel != null) ...[
                                  const SizedBox(height: AppSpacing.sm),
                                  Text(vm.refundLabel!, style: AppTypography.titleSmall.copyWith(color: c.textPrimary)),
                                ],
                                if (vm.canRequestRefund) ...[
                                  const SizedBox(height: AppSpacing.sm),
                                  ActionButtonComponent(viewModel: vm.refundButton),
                                ],
                                if (vm.hasDocuments) ...[
                                  const SizedBox(height: AppSpacing.md),
                                  ActionButtonComponent(viewModel: vm.receiptButton),
                                  const SizedBox(height: AppSpacing.sm),
                                  ActionButtonComponent(viewModel: vm.invoiceButton),
                                  if (vm.invoiceOpen) ...[
                                    const SizedBox(height: AppSpacing.xs),
                                    Row(
                                      children: [
                                        Expanded(child: ActionButtonComponent(viewModel: vm.invoicePdfButton)),
                                        const SizedBox(width: AppSpacing.sm),
                                        Expanded(child: ActionButtonComponent(viewModel: vm.invoiceXmlButton)),
                                      ],
                                    ),
                                  ],
                                  if (vm.downloadError != null)
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(vm.downloadError!,
                                              style: AppTypography.caption.copyWith(color: c.danger)),
                                        ),
                                        TextButton(onPressed: vm.retryDownload, child: const Text('Tentar de novo')),
                                      ],
                                    ),
                                ],
                                const SizedBox(height: AppSpacing.lg),
                                if (vm.canConfirmReceived) ...[
                                  ActionButtonComponent(viewModel: vm.receivedButton),
                                  const SizedBox(height: AppSpacing.sm),
                                ],
                                if (vm.canRate) ...[
                                  ActionButtonComponent(viewModel: vm.rateButton),
                                  const SizedBox(height: AppSpacing.sm),
                                ],
                                if (vm.canTrack) ...[
                                  ActionButtonComponent(viewModel: vm.trackButton),
                                  const SizedBox(height: AppSpacing.sm),
                                ],
                                if (vm.canCancel) ...[
                                  ActionButtonComponent(viewModel: vm.cancelButton),
                                  const SizedBox(height: AppSpacing.sm),
                                ],
                                if (vm.showPoliciesLink)
                                  TextButton(
                                    onPressed: vm.openPolicies,
                                    child: const Text('Políticas de cancelamento e reembolso'),
                                  ),
                                if (vm.isDelivery) ...[
                                  ActionButtonComponent(viewModel: vm.chatButton),
                                  if (!vm.chatOpenYet)
                                    Text(OrderDetailViewModel.chatHint,
                                        style: AppTypography.caption.copyWith(color: c.textSecondary)),
                                ],
                              ],
                            ),
                          ),
              ),
              if (vm.showCancelled) Positioned.fill(child: OrderCancelledComponent(viewModel: vm.cancelledScreen)),
              if (vm.showDoor)
                Positioned.fill(
                  child: Semantics(
                    label: 'Seu café está na porta!',
                    child: StateAnimationView(id: StateAnimationId.deliveryAtDoor, onCompleted: vm.doorFinished),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
