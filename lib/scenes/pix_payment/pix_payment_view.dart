import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/inter_screens/inter_screen_host.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import 'pix_payment_view_model.dart';

/// Tela do Pix (015): a própria espera do pagamento (sem o loading de tela inteira, FR-012).
class PixPaymentView extends StatefulWidget {
  const PixPaymentView({super.key, required this.viewModel});

  final PixPaymentViewModel viewModel;

  @override
  State<PixPaymentView> createState() => _PixPaymentViewState();
}

class _PixPaymentViewState extends State<PixPaymentView> {
  PixPaymentViewModel get vm => widget.viewModel;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Voltou ao app (FR-010): consulta na hora.
    _lifecycle = AppLifecycleListener(onResume: vm.onResume);
    vm.start();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return InterScreenHost(
      controller: vm,
      child: ListenableBuilder(
        listenable: vm,
        builder: (context, _) => PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) vm.leave();
          },
          child: Scaffold(
            appBar: TopBarComponent(viewModel: vm.topBar),
            body: !vm.isLoaded
                ? Center(
                    child: vm.error == null
                        ? const StateViewComponent(viewModel: StateViewFactory.loadingCompact)
                        : Text(vm.error!, textAlign: TextAlign.center),
                  )
                : _PixBody(viewModel: vm),
          ),
        ),
      ),
    );
  }
}

class _PixBody extends StatelessWidget {
  const _PixBody({required this.viewModel});

  final PixPaymentViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final vm = viewModel;
    final charge = vm.charge!;
    final simulate = vm.simulateButton;
    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.xl),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(vm.amountLabel, style: AppTypography.price.copyWith(color: c.textBody)),
            if (charge.isDemo) ...[
              const SizedBox(width: AppSpacing.sm),
              Semantics(
                label: 'Pix de demonstração, nada é cobrado',
                excludeSemantics: true,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 2),
                  decoration: BoxDecoration(
                    color: c.primaryContainer,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Text('Demonstração', style: AppTypography.caption.copyWith(color: c.primary)),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Center(child: PixQrCodeComponent(viewModel: vm.qr!)),
        const SizedBox(height: AppSpacing.md),
        Semantics(
          liveRegion: true,
          child: Column(
            children: [
              Text(
                vm.isAwaiting ? InterScreenTexts.pixAwaiting : '',
                style: AppTypography.titleSmall.copyWith(color: c.textBody),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Expira em ${vm.timeLeftLabel}',
                style: AppTypography.caption.copyWith(color: vm.secondsLeft <= 120 ? c.danger : c.textSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text('Código Pix copia e cola', style: AppTypography.caption.copyWith(color: c.textSecondary)),
        const SizedBox(height: AppSpacing.xs),
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: c.surfaceVariant),
          ),
          // Falhou a cópia: o código fica selecionável ("toque e segure", R6).
          child: vm.copyFailed
              ? SelectableText(charge.code, style: AppTypography.caption.copyWith(color: c.textBody))
              : Text(charge.code,
                  maxLines: 3, overflow: TextOverflow.ellipsis, style: AppTypography.caption.copyWith(color: c.textBody)),
        ),
        const SizedBox(height: AppSpacing.md),
        ActionButtonComponent(viewModel: vm.copyButton),
        if (vm.error != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(vm.error!, textAlign: TextAlign.center, style: AppTypography.caption.copyWith(color: c.danger)),
        ],
        const SizedBox(height: AppSpacing.md),
        Center(child: ActionButtonComponent(viewModel: vm.giveUpButton)),
        if (simulate != null) ...[
          const SizedBox(height: AppSpacing.lg),
          ActionButtonComponent(viewModel: simulate),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Só na demonstração: o banco simulado responde agora.',
            textAlign: TextAlign.center,
            style: AppTypography.caption.copyWith(color: c.textSecondary),
          ),
        ],
      ],
    );
  }
}
