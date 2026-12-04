import 'package:core/core.dart';

abstract interface class OrderDetailServer {
  /// `GET /orders/{id}` — só consulta (os prazos da entrega valem na leitura).
  Future<Order> order(String id);

  /// `POST /orders/{id}/received` — "Recebi meu café".
  Future<Order> confirmReceived(String id);

  /// `POST /orders/{id}/door-seen` — a animação da porta já tocou.
  Future<void> markDoorSeen(String id);

  /// 017: prévia, cancelar e solicitar o reembolso.
  Future<CancellationQuote> cancellationQuote(String id);
  Future<Order> cancel(String id);
  Future<Order> requestRefund(String id, String idempotencyKey);
  String newIdempotencyKey();

  /// 018: comprovante e NFC-e de demonstração.
  Future<DownloadedFile> receipt(String id);
  Future<DownloadedFile> invoicePdf(String id);
  Future<DownloadedFile> invoiceXml(String id);
}

class DefaultOrderDetailServer implements OrderDetailServer {
  DefaultOrderDetailServer({required OrderRepository orderRepository, required DocumentRepository documentRepository})
      : _orders = orderRepository,
        _documents = documentRepository;
  final OrderRepository _orders;
  final DocumentRepository _documents;

  @override
  Future<DownloadedFile> receipt(String id) => _documents.receipt(id);

  @override
  Future<DownloadedFile> invoicePdf(String id) => _documents.invoicePdf(id);

  @override
  Future<DownloadedFile> invoiceXml(String id) => _documents.invoiceXml(id);

  @override
  Future<Order> order(String id) => _orders.order(id);

  @override
  Future<Order> confirmReceived(String id) => _orders.confirmReceived(id);

  @override
  Future<void> markDoorSeen(String id) => _orders.markDoorSeen(id);

  @override
  Future<CancellationQuote> cancellationQuote(String id) => _orders.cancellationQuote(id);

  @override
  Future<Order> cancel(String id) => _orders.cancel(id);

  @override
  Future<Order> requestRefund(String id, String idempotencyKey) => _orders.requestRefund(id, idempotencyKey: idempotencyKey);

  @override
  String newIdempotencyKey() => OrderRepository.newIdempotencyKey();
}
