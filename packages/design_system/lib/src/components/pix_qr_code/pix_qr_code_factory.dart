import 'pix_qr_code_view_model.dart';

abstract final class PixQrCodeFactory {
  /// QR do Pix aguardando pagamento.
  static PixQrCodeViewModel awaiting({required List<String> rows, double size = 220}) =>
      PixQrCodeViewModel(rows: rows, size: size);

  /// QR de um Pix que não vale mais (expirado, cancelado ou já respondido).
  static PixQrCodeViewModel inactive({required List<String> rows, double size = 220}) =>
      PixQrCodeViewModel(rows: rows, size: size, isFaded: true, semanticLabel: 'QR Code do Pix, não vale mais');
}
