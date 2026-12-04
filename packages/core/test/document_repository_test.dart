import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

/// 018 T016: `DocumentRepository` e `DownloadedFile` contra o simulador.
void main() {
  test('nome do arquivo vem do servidor, sem barras nem controle', () {
    expect(DownloadedFile.fileNameFrom('attachment; filename="comprovante-ord_1.pdf"', 'x.pdf'), 'comprovante-ord_1.pdf');
    expect(DownloadedFile.fileNameFrom('attachment; filename="../../etc/passwd"', 'x.pdf'), 'etcpasswd');
    expect(DownloadedFile.fileNameFrom(null, 'x.pdf'), 'x.pdf');
  });

  group('no simulador', () {
    late ApiClient api;
    late MockDatabase db;
    setUp(() async {
      db = MockDatabase();
      final store = InMemorySessionStore();
      api = AuthorizedApiClient(inner: MockApiClient(database: db, latency: Duration.zero, demoMode: true), sessionStore: store);
      await AuthRepository(api: api, sessionStore: store).login(identifier: 'ana@coffee.dev', password: '123456');
    });

    test('pedido aprovado: nota emitida, PDF e XML baixam; pendente não tem comprovante', () async {
      await CartRepository(api: api).add('p_caffe_mocha');
      final orders = OrderRepository(api: api);
      final order = await orders.checkout(
        deliveryType: DeliveryType.pickUp,
        paymentMethod: PaymentMethod.pix,
        idempotencyKey: OrderRepository.newIdempotencyKey(),
      );
      final docs = DocumentRepository(api: api);
      await expectLater(docs.receipt(order.id),
          throwsA(isA<ApiException>().having((e) => e.code, 'code', 'receipt_not_available')));
      await (await AdminRepository.signInDemo(MockApiClient(database: db, latency: Duration.zero, demoMode: true))).settlePix(order.id);
      final invoice = await docs.invoice(order.id);
      expect((invoice.status, invoice.accessKey?.length), ('issued', 44));
      final receipt = await docs.receipt(order.id);
      expect((String.fromCharCodes(receipt.bytes.take(5)), receipt.contentType), ('%PDF-', 'application/pdf'));
      final xml = await docs.invoiceXml(order.id);
      expect((xml.contentType, xml.fileName.endsWith('.xml')), ('application/xml', true));
      expect((await docs.invoicePdf(order.id)).bytes, isNotEmpty);
    });
  });
}
