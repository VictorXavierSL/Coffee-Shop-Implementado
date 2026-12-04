import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

/// 026 T008: selo de situação, linha do usuário e linha da moderação.
void main() {
  test('selos da conta: situação, bloqueio por tentativas e papel', () {
    final labels = StatusBadgeFactory.forAccount(status: 'under_review', role: 'entregador', locked: true).map((b) => b.label);
    expect(labels, ['Em análise', 'Bloqueada por tentativas', 'Entregador']);
    expect(StatusBadgeFactory.forAccount(status: 'suspended', role: 'cliente').single.tone, StatusBadgeTone.danger);
  });

  testWidgets('linha do usuário mostra nome, usuário e e-mail como texto; toque abre', (tester) async {
    var taps = 0;
    await tester.pumpWidget(themed(UserRowTileComponent(
      viewModel: UserRowTileFactory.make(
          name: '<script>Ana</script>', username: 'ana', email: 'ana@coffee.dev', status: 'active', role: 'adm', onTap: () => taps++),
    )));
    expect(find.text('<script>Ana</script>'), findsOneWidget);
    expect(find.text('@ana · ana@coffee.dev'), findsOneWidget);
    expect(find.text('ADM'), findsOneWidget);
    await tester.tap(find.byType(UserRowTileComponent));
    expect(taps, 1);
  });

  testWidgets('avaliação pública em destaque mostra "Em destaque" (T012)', (tester) async {
    await tester.pumpWidget(themed(ReviewTileComponent(
      viewModel: ReviewTileFactory.make(authorName: 'Ana S.', rating: 5, dateLabel: '04/12/2026', featured: true),
    )));
    expect(find.text('Em destaque'), findsOneWidget);
  });

  testWidgets('moderação: selos, motivo interno e ações; tema escuro', (tester) async {
    var blocked = 0;
    await tester.pumpWidget(themed(
      RatingModerationTileComponent(
        viewModel: RatingModerationTileFactory.make(
          title: 'Caffe Mocha',
          author: 'Ana S.',
          date: '04/12',
          stars: 4,
          comment: 'Muito bom',
          blocked: true,
          featured: false,
          blockReason: 'Ofensivo',
          actions: [RatingModerationAction(label: 'Desbloquear', onTap: () => blocked++)],
        ),
      ),
      dark: true,
    ));
    expect(find.text('Bloqueada'), findsOneWidget);
    expect(find.text('Motivo interno: Ofensivo'), findsOneWidget);
    await tester.tap(find.text('Desbloquear'));
    expect(blocked, 1);
    expect(tester.takeException(), isNull);
  });
}
