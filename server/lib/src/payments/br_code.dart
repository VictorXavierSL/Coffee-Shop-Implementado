import 'dart:convert';
import 'dart:math';

/// Código Pix "copia e cola" de demonstração no formato BR Code (EMV-QRCPS), 015 research R2.
///
/// A chave é `pix@coffeeshop.invalid`: o domínio `.invalid` é reservado (RFC 2606) e nunca
/// existe, então o código tem a cara de um Pix real mas **nenhum banco consegue pagá-lo**.
abstract final class BrCode {
  static const key = 'pix@coffeeshop.invalid';
  static const merchantName = 'COFFEE SHOP DEMONSTRACAO';
  static const merchantCity = 'PALMAS';

  /// Monta o código com o valor em centavos e o identificador da cobrança ([txid], 25
  /// caracteres alfanuméricos). Termina com o campo `63` (CRC16 dos dados anteriores).
  static String build(int amountCents, String txid) {
    if (!RegExp(r'^[A-Za-z0-9]{25}$').hasMatch(txid)) {
      throw ArgumentError.value(txid, 'txid', 'precisa de 25 letras ou números');
    }
    final amount = '${amountCents ~/ 100}.${(amountCents % 100).toString().padLeft(2, '0')}';
    final payload = StringBuffer()
      ..write(field('00', '01'))
      ..write(field('26', field('00', 'br.gov.bcb.pix') + field('01', key)))
      ..write(field('52', '0000'))
      ..write(field('53', '986'))
      ..write(field('54', amount))
      ..write(field('58', 'BR'))
      ..write(field('59', merchantName))
      ..write(field('60', merchantCity))
      ..write(field('62', field('05', txid)))
      ..write('6304');
    final text = payload.toString();
    return '$text${crc16(text)}';
  }

  /// Campo EMV: identificador, tamanho com 2 dígitos e valor.
  static String field(String id, String value) => '$id${value.length.toString().padLeft(2, '0')}$value';

  /// CRC16-CCITT (polinômio 0x1021, início 0xFFFF), em 4 hexadecimais maiúsculos.
  static String crc16(String data) {
    var crc = 0xFFFF;
    for (final byte in utf8.encode(data)) {
      crc ^= byte << 8;
      for (var i = 0; i < 8; i++) {
        crc = (crc & 0x8000) != 0 ? ((crc << 1) ^ 0x1021) & 0xFFFF : (crc << 1) & 0xFFFF;
      }
    }
    return crc.toRadixString(16).toUpperCase().padLeft(4, '0');
  }

  static const _alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';

  /// Identificador novo da cobrança (25 caracteres): muda a cada "Gerar novo Pix".
  static String newTxid(Random random) =>
      String.fromCharCodes(List.generate(25, (_) => _alphabet.codeUnitAt(random.nextInt(_alphabet.length))));
}
