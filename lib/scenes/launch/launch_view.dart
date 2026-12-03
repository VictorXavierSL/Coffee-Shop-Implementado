import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/inter_screens/inter_screen_host.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import 'launch_view_model.dart';

class LaunchView extends StatefulWidget {
  const LaunchView({super.key, required this.viewModel});

  final LaunchViewModel viewModel;

  @override
  State<LaunchView> createState() => _LaunchViewState();
}

class _LaunchViewState extends State<LaunchView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance
        .addPostFrameCallback((_) => widget.viewModel.start());
  }

  @override
  void dispose() {
    widget.viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: InterScreenHost(
        controller: widget.viewModel,
        // Prévia 04: café fumegante no palco escuro, com o nome da loja e a frase do loading.
        child: const StateViewComponent(
          viewModel: StateViewViewModel(
            kind: StateViewKind.loading,
            title: 'Coffee Shop',
            message: InterScreenTexts.launch,
          ),
        ),
      ),
    );
  }
}
