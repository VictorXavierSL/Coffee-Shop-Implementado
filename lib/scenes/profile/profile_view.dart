import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/inter_screens/inter_screen_host.dart';
import 'profile_view_model.dart';

/// Tela de usuário (010), fiel à prévia 04 (grupo 6 · Conta).
class ProfileView extends StatefulWidget {
  const ProfileView({super.key, required this.viewModel});

  final ProfileViewModel viewModel;

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  ProfileViewModel get vm => widget.viewModel;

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

  /// Rolagem infinita: perto do fim, pede os próximos 10.
  bool _onScroll(ScrollNotification n) {
    if (n.metrics.extentAfter < 240) vm.loadMore();
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return InterScreenHost(
      controller: vm,
      child: ListenableBuilder(
        listenable: vm,
        builder: (context, _) {
          final c = context.colors;
          final user = vm.user;
          final mug = vm.mug;
          final history = vm.historyState;
          Widget section(String title) => Padding(
                padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.xs),
                child: Text(title, style: AppTypography.title.copyWith(color: c.textPrimary)),
              );
          return Scaffold(
            appBar: TopBarComponent(viewModel: vm.topBar),
            body: user == null
                ? const SizedBox.shrink()
                : NotificationListener<ScrollNotification>(
                    onNotification: _onScroll,
                    child: ListView(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      children: [
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: vm.edit,
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            label: const Text('Editar perfil'),
                          ),
                        ),
                        if (mug != null) Center(child: ProfileMugComponent(viewModel: mug)),
                        const SizedBox(height: AppSpacing.md),
                        Text(user.name,
                            textAlign: TextAlign.center,
                            style: AppTypography.headline.copyWith(color: c.textPrimary)),
                        Text('@${user.username}',
                            textAlign: TextAlign.center,
                            style: AppTypography.body.copyWith(color: c.textSecondary)),
                        const SizedBox(height: AppSpacing.md),
                        for (final row in vm.infoRows)
                          Container(
                            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.border))),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(row.label, style: AppTypography.caption.copyWith(color: c.textSecondary)),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Text(row.value,
                                      textAlign: TextAlign.right,
                                      style: AppTypography.caption.copyWith(color: c.textPrimary)),
                                ),
                              ],
                            ),
                          ),
                        section('Histórico de compras'),
                        for (final tile in vm.historyTiles) ...[
                          OrderHistoryTileComponent(viewModel: tile),
                          const SizedBox(height: AppSpacing.xs),
                        ],
                        if (vm.isLoadingHistory)
                          const SizedBox(
                            height: StateViewComponent.compactSize + AppSpacing.md,
                            child: StateViewComponent(viewModel: StateViewFactory.loadingCompact),
                          )
                        else if (history != null)
                          SizedBox(height: 320, child: StateViewComponent(viewModel: history)),
                        section('Atalhos'),
                        for (final s in vm.shortcuts) ShortcutRowComponent(viewModel: s),
                        if (vm.privacyRows.isNotEmpty) ...[
                          section('Termos, privacidade e créditos'),
                          for (final s in vm.privacyRows) ShortcutRowComponent(viewModel: s),
                        ],
                      ],
                    ),
                  ),
          );
        },
      ),
    );
  }
}
