import 'package:design_system/design_system.dart' hide PaymentResultViewModel;
import 'package:flutter/material.dart';

import 'payment_result_view_model.dart';

class PaymentResultView extends StatelessWidget {
  const PaymentResultView({super.key, required this.viewModel});

  final PaymentResultViewModel viewModel;

  @override
  Widget build(BuildContext context) => PopScope(
        // O resultado não some com o "voltar" do sistema: a saída é pelos botões (003 FR-001b).
        canPop: false,
        child: Scaffold(body: PaymentResultComponent(viewModel: viewModel.result)),
      );
}
