/// O que o comprovante e a nota precisam: o pedido (JSON do contrato, dados do momento da compra),
/// o nome do cliente, o emitente fictício e o protocolo da nota.
class DocumentData {
  const DocumentData({required this.order, required this.customerName, required this.fiscal, this.protocol});

  final Map<String, Object?> order;
  final String customerName;
  final Map<String, String> fiscal;
  final String? protocol;

  Map<String, Object?> get summary => order['summary']! as Map<String, Object?>;
  List<Map<String, Object?>> get items => (order['items']! as List).cast<Map<String, Object?>>();
  Map<String, Object?>? get invoice => order['invoice'] as Map<String, Object?>?;
  Map<String, Object?>? get payment => order['payment'] as Map<String, Object?>?;
  Map<String, Object?>? get cancellation => order['cancellation'] as Map<String, Object?>?;
  bool get isDelivery => order['deliveryType'] == 'deliver';
  bool get invoiceCancelled => invoice?['status'] == 'cancelled';

  static const demoBanner = 'SEM VALOR FISCAL — DOCUMENTO DE DEMONSTRAÇÃO';

  static String money(num v) => 'R\$ ${v.toStringAsFixed(2).replaceAll('.', ',')}';

  /// "Visa •••• 4242", "Pix", "Débito".
  String get paymentLabel {
    final p = payment;
    final method = p?['method'] ?? order['paymentMethod'];
    final last4 = p?['cardLast4'];
    final base = switch (method) { 'pix' => 'Pix', 'credit' => 'Crédito', 'debit' => 'Débito', _ => '$method' };
    if (last4 == null) return base;
    final brand = '${p?['cardBrand'] ?? ''}';
    final name = brand.isEmpty ? base : '${brand[0].toUpperCase()}${brand.substring(1)}';
    return '$name **** $last4';
  }

  static String statusLabel(String? s) => switch (s) {
        'placed' => 'Pedido confirmado',
        'preparing' => 'Preparação',
        'awaiting_courier' => 'Aguardando entregador',
        'on_the_way' => 'Saiu para entrega',
        'at_door' => 'Estamos na porta',
        'delivered' || 'completed' => 'Pedido entregue',
        'ready_for_pickup' => 'Pronto para retirada',
        'picked_up' => 'Pedido retirado',
        'cancelled' => 'Cancelado',
        _ => '$s',
      };

  /// Data no fuso de Palmas (UTC−3), "03/12/2026 10:42".
  static String dateTime(String iso) {
    final d = DateTime.parse(iso).toUtc().subtract(const Duration(hours: 3));
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
  }
}
