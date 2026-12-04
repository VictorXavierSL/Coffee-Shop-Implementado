import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/admin_scene.dart';
import '../../app/inter_screens/inter_screen_host.dart';
import 'admin_categories_view_model.dart';

class AdminCategoriesView extends StatefulWidget {
  const AdminCategoriesView({super.key, required this.viewModel});
  final AdminCategoriesViewModel viewModel;

  @override
  State<AdminCategoriesView> createState() => _AdminCategoriesViewState();
}

class _AdminCategoriesViewState extends State<AdminCategoriesView> {
  AdminCategoriesViewModel get vm => widget.viewModel;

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
          builder: (context, _) => Scaffold(
            appBar: TopBarComponent(viewModel: vm.topBar),
            body: AdminPage(
              children: [
                ActionButtonComponent(viewModel: vm.newButton),
                const SizedBox(height: AppSpacing.sm),
                for (final r in vm.rows) ShortcutRowComponent(viewModel: r),
              ],
            ),
          ),
        ),
      );
}
