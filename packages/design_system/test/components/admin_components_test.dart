import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

/// 024 T010: índice do dia, item do menu e linha do registro de ações.
void main() {
  testWidgets('índice mostra valor e rótulo; toque chama a ação', (tester) async {
    var taps = 0;
    await tester.pumpWidget(themed(StatTileComponent(
      viewModel: StatTileFactory.make(value: '3', label: 'Pedidos hoje', icon: Icons.receipt_long, onTap: () => taps++),
    )));
    expect(find.text('3'), findsOneWidget);
    expect(find.text('Pedidos hoje'), findsOneWidget);
    await tester.tap(find.byType(StatTileComponent));
    expect(taps, 1);
  });

  testWidgets('item do menu: contador acima de 99 vira 99+', (tester) async {
    await tester.pumpWidget(themed(AdminMenuTileComponent(
      viewModel: AdminMenuTileFactory.make(
          icon: Icons.fact_check_outlined, title: 'Análises', subtitle: 'Pendentes', count: 120, onTap: () {}),
    )));
    expect(find.text('Análises'), findsOneWidget);
    expect(find.text('99+'), findsOneWidget);
  });

  testWidgets('registro de ações mostra antes e depois em texto simples, no tema escuro', (tester) async {
    await tester.pumpWidget(themed(
      AuditEntryTileComponent(
        viewModel: AuditEntryTileFactory.make(
          actionLabel: 'Avançou a etapa do pedido',
          adminUsername: 'admin',
          dateLabel: '04/12 14:30',
          targetLabel: 'Pedido 1003',
          before: const {'status': 'placed'},
          after: const {'status': 'preparing'},
        ),
      ),
      dark: true,
    ));
    expect(find.text('Avançou a etapa do pedido'), findsOneWidget);
    expect(find.textContaining('placed'), findsWidgets);
    expect(find.textContaining('preparing'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
