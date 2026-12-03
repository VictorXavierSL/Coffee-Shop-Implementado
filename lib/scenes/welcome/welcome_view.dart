import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/inter_screens/inter_screen_host.dart';
import 'welcome_view_model.dart';

class WelcomeView extends StatefulWidget {
  const WelcomeView({super.key, required this.viewModel});
  final WelcomeViewModel viewModel;

  @override
  State<WelcomeView> createState() => _WelcomeViewState();
}

class _WelcomeViewState extends State<WelcomeView> {
  WelcomeViewModel get vm => widget.viewModel;

  @override
  void dispose() {
    vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InterScreenHost(
      controller: vm,
      child: Scaffold(
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [c.heroStart, c.heroEnd],
            ),
          ),
          child: SafeArea(
            child: ListenableBuilder(
              listenable: vm,
              builder: (context, _) => Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  children: [
                    const Spacer(),
                    AvatarComponent(viewModel: vm.avatar),
                    const SizedBox(height: AppSpacing.lg),
                    Text(vm.greeting, textAlign: TextAlign.center, style: AppTypography.bannerTitle.copyWith(color: c.onHero)),
                    const SizedBox(height: AppSpacing.xs),
                    Text(vm.account.loginHint, style: AppTypography.body.copyWith(color: c.onHeroMuted)),
                    if (vm.message != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      Text(vm.message!, textAlign: TextAlign.center, style: AppTypography.caption.copyWith(color: c.onHero)),
                    ],
                    const Spacer(),
                    ActionButtonComponent(viewModel: vm.enterButton),
                    const SizedBox(height: AppSpacing.sm),
                    TextButton(
                      onPressed: vm.switchAccount,
                      child: Text('Trocar de conta', style: AppTypography.titleSmall.copyWith(color: c.onHero)),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    StudyFooterComponent(viewModel: vm.footer, onDark: true),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
