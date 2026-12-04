import 'package:design_system/design_system.dart' hide CartPanelViewModel;
import 'package:flutter/material.dart';

import 'cart_panel_view_model.dart';

class CartPanelView extends StatefulWidget {
  const CartPanelView({super.key, required this.viewModel});

  final CartPanelViewModel viewModel;

  @override
  State<CartPanelView> createState() => _CartPanelViewState();
}

class _CartPanelViewState extends State<CartPanelView> {
  @override
  void initState() {
    super.initState();
    widget.viewModel.start();
  }

  @override
  void dispose() {
    widget.viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.viewModel,
        builder: (_, __) => CartPanelComponent(viewModel: widget.viewModel.panel),
      );
}
