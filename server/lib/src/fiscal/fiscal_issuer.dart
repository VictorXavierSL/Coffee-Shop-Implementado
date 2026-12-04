import 'dart:math';

import 'access_key.dart';

/// Resultado da emissão.
class IssuedInvoice {
  const IssuedInvoice({required this.accessKey, required this.protocol, required this.issuedAt});
  final String accessKey;
  final String protocol;
  final DateTime issuedAt;
}

/// Ponto de extensão da nota (018 FR-009, constitution VII). Para emitir de verdade, implemente
/// esta interface (certificado A1, credenciamento na SEFAZ-TO, CSC do QR, contingência) e troque
/// o [SimulatedFiscalIssuer] em `createContext` (`FISCAL_ISSUER`).
abstract interface class FiscalIssuer {
  Future<IssuedInvoice> issue({required String cnpj, required int series, required int number, required DateTime at});
  Future<void> cancel(String accessKey, String reason);
}

/// NFC-e de demonstração: monta a chave e um protocolo simulado, sem SEFAZ (018 R2, R4).
class SimulatedFiscalIssuer implements FiscalIssuer {
  SimulatedFiscalIssuer({Random? random}) : _random = random ?? Random.secure();
  final Random _random;

  /// Testes: a próxima emissão falha (a nota fica em processamento e o retrier tenta de novo).
  bool failNext = false;

  @override
  Future<IssuedInvoice> issue({required String cnpj, required int series, required int number, required DateTime at}) async {
    if (failNext) {
      failNext = false;
      throw StateError('emissor indisponível');
    }
    final key = AccessKey.build(issuedAt: at, cnpj: cnpj, series: series, number: number, code: _random.nextInt(99999999));
    final protocol = '9${List.generate(14, (_) => _random.nextInt(10)).join()}';
    return IssuedInvoice(accessKey: key, protocol: protocol, issuedAt: at);
  }

  @override
  Future<void> cancel(String accessKey, String reason) async {}
}
