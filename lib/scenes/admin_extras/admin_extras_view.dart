import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/admin_scene.dart';
import '../../app/inter_screens/inter_screen_host.dart';
import 'admin_extras_view_model.dart';

class AdminExtrasView extends StatefulWidget {
  const AdminExtrasView({super.key, required this.viewModel});
  final AdminExtrasViewModel viewModel;

  @override
  State<AdminExtrasView> createState() => _AdminExtrasViewState();
}

class _AdminExtrasViewState extends State<AdminExtrasView> {
  AdminExtrasViewModel get vm => widget.viewModel;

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
            return Scaffold(
              appBar: TopBarComponent(viewModel: vm.topBar),
              body: AdminPage(
                children: [
                  ActionButtonComponent(viewModel: vm.newButton),
                  const SizedBox(height: AppSpacing.sm),
                  for (final r in vm.rows) ...[
                    Material(
                      color: c.surface,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      child: InkWell(
                        onTap: r.onTap,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(r.title, style: AppTypography.titleSmall.copyWith(color: c.textPrimary)),
                                    Text(r.detail, style: AppTypography.caption.copyWith(color: c.textSecondary)),
                                    if (r.lossWarning != null)
                                      Text(r.lossWarning!, style: AppTypography.captionStrong.copyWith(color: c.danger)),
                                  ],
                                ),
                              ),
                              Semantics(
                                label: 'Disponível',
                                child: Switch.adaptive(value: r.available, onChanged: r.onAvailable, activeTrackColor: c.primary),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                  ],
                ],
              ),
            );
          },
        ),
      );
}
