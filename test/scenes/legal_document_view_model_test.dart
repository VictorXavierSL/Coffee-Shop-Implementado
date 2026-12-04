import 'package:coffee_shop/app/inter_screens/inter_screen_controller.dart';
import 'package:coffee_shop/scenes/legal_document/legal_document_coordinator.dart';
import 'package:coffee_shop/scenes/legal_document/legal_document_server.dart';
import 'package:coffee_shop/scenes/legal_document/legal_document_view_model.dart';
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

/// 021-A T007: carrega o documento, mostra a versão e "Vigente desde", e o corpo é texto puro.
class _Server implements LegalDocumentServer {
  _Server(this.doc);
  final LegalDocument doc;
  LegalType? asked;

  @override
  Future<LegalDocument> load(LegalType type) async {
    asked = type;
    return doc;
  }
}

class _Coordinator implements LegalDocumentCoordinator {
  bool closed = false;

  @override
  void close() => closed = true;
}

LegalDocument _doc(String body, {DateTime? at}) => LegalDocument(
      type: LegalType.terms,
      version: '1.0',
      title: 'Termos de Uso',
      body: body,
      effectiveAt: at ?? DateTime.utc(2026, 12, 2),
    );

void main() {
  tearDown(InterScreenEnvironment.reset);

  test('carrega o tipo pedido e mostra a versão com "Vigente desde"', () async {
    final server = _Server(_doc('Texto.'));
    final vm = LegalDocumentViewModel(type: LegalType.credits, server: server, coordinator: _Coordinator());
    expect(vm.title, 'Créditos');
    await vm.load();
    expect(server.asked, LegalType.credits);
    expect(vm.versionLabel, 'Versão 1.0 · Vigente desde 02/12/2026');
  });

  test('a data vem do dia gravado, sem voltar um dia no fuso de Palmas', () async {
    final vm = LegalDocumentViewModel(
        type: LegalType.terms, server: _Server(_doc('x', at: DateTime.utc(2026, 12, 2))), coordinator: _Coordinator());
    await vm.load();
    expect(vm.versionLabel, endsWith('02/12/2026'));
  });

  test('## vira subtítulo, - vira item, o resto é parágrafo; linhas vazias somem', () async {
    final vm = LegalDocumentViewModel(
        type: LegalType.terms,
        server: _Server(_doc('## Uso\nTexto do uso.\n\n- Primeiro\n- Segundo')),
        coordinator: _Coordinator());
    await vm.load();
    expect(vm.blocks.map((b) => (b.kind, b.text)), [
      (LegalBlockKind.subtitle, 'Uso'),
      (LegalBlockKind.paragraph, 'Texto do uso.'),
      (LegalBlockKind.item, 'Primeiro'),
      (LegalBlockKind.item, 'Segundo'),
    ]);
  });

  test('<script> no corpo aparece como texto, igual ao que veio', () async {
    const evil = '<script>alert(1)</script> <b>negrito</b>';
    final vm = LegalDocumentViewModel(type: LegalType.terms, server: _Server(_doc(evil)), coordinator: _Coordinator());
    await vm.load();
    expect(vm.blocks.single.text, evil);
    expect(vm.blocks.single.kind, LegalBlockKind.paragraph);
  });

  test('voltar fecha a tela', () {
    final coordinator = _Coordinator();
    LegalDocumentViewModel(type: LegalType.privacy, server: _Server(_doc('x')), coordinator: coordinator).close();
    expect(coordinator.closed, isTrue);
  });
}
