import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Serviço de CEP atrás de uma interface (014-A research R1 e R2, princípio VII).
///
/// - [ViaCepProvider]: `https://viacep.com.br/ws/{cep}/json/`, gratuito, sem chave. O CEP só entra
///   na URL depois de virar 8 dígitos (FR-016). Tempo limite de 5 s (FR-009).
/// - [SimulatedCepProvider]: base de demonstração + faixa de CEPs de Palmas; serve aos testes, à
///   demonstração sem internet (`CEP_PROVIDER=simulated`) e ao modo "fora" dos testes.
///
/// O servidor guarda as consultas (cache de 30 dias em `cep_lookups`) e, se o provedor não
/// responder, cai no plano B (faixa de Palmas) — ver `AddressRoutes`.
abstract interface class CepProvider {
  /// Resultado do CEP (8 dígitos). [CepUnavailable] = o serviço não respondeu (plano B).
  Future<CepLookup> lookup(String cep);
}

class CepLookup {
  const CepLookup.found({required this.city, required this.state, this.street, this.district}) : found = true;
  const CepLookup.notFound()
      : found = false,
        city = null,
        state = null,
        street = null,
        district = null;

  final bool found;
  final String? city;
  final String? state;
  final String? street;
  final String? district;
}

/// O serviço de CEP não respondeu a tempo ou deu erro: o servidor usa o plano B.
class CepUnavailable implements Exception {
  const CepUnavailable(this.reason);
  final String reason;

  @override
  String toString() => 'CepUnavailable($reason)';
}

class ViaCepProvider implements CepProvider {
  ViaCepProvider({http.Client? client, this.baseUrl = 'https://viacep.com.br/ws', this.timeout = const Duration(seconds: 5)})
      : _client = client ?? http.Client();

  final http.Client _client;
  final String baseUrl;
  final Duration timeout;

  /// Quantas consultas foram feitas ao serviço (o quickstart confere o cache por aqui e pelo log).
  int calls = 0;

  @override
  Future<CepLookup> lookup(String cep) async {
    if (!RegExp(r'^\d{8}$').hasMatch(cep)) throw ArgumentError.value(cep, 'cep');
    calls++;
    final http.Response response;
    try {
      response = await _client
          .get(Uri.parse('$baseUrl/$cep/json/'), headers: {'accept': 'application/json'})
          .timeout(timeout);
    } on TimeoutException {
      throw const CepUnavailable('tempo esgotado');
    } on Exception catch (e) {
      throw CepUnavailable(e.runtimeType.toString());
    }
    if (response.statusCode == 400) return const CepLookup.notFound();
    if (response.statusCode != 200) throw CepUnavailable('status ${response.statusCode}');
    final Object? json;
    try {
      json = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw const CepUnavailable('resposta inválida');
    }
    if (json is! Map) throw const CepUnavailable('resposta inválida');
    final Map map = json;
    // O ViaCEP responde {"erro": true} ou {"erro": "true"} para CEP inexistente.
    final erro = map['erro'];
    if (erro == true || erro == 'true') return const CepLookup.notFound();
    String? text(String key) {
      final v = map[key];
      return v is String && v.trim().isNotEmpty ? v.trim() : null;
    }

    final city = text('localidade');
    final state = text('uf');
    if (city == null || state == null) throw const CepUnavailable('resposta incompleta');
    return CepLookup.found(city: city, state: state, street: text('logradouro'), district: text('bairro'));
  }
}

/// Plano B e base de demonstração (014-A R2): CEPs das contas do seed e exemplos de fora de
/// Palmas, conferidos no ViaCEP em 2026-12-02. Fora da base, CEP da faixa de Palmas é aceito sem
/// rua e setor.
class SimulatedCepProvider implements CepProvider {
  SimulatedCepProvider({this.offline = false});

  /// Modo "fora" dos testes: simula o serviço sem responder.
  bool offline;
  int calls = 0;

  static const base = <String, CepLookup>{
    '77006002': CepLookup.found(
        city: 'Palmas', state: 'TO', street: 'Quadra ACSU NE 10 Avenida Siqueira Campos', district: 'Plano Diretor Norte'),
    '77001002': CepLookup.found(city: 'Palmas', state: 'TO', street: 'Praça Girassóis', district: 'Plano Diretor Norte'),
    '77064540': CepLookup.found(city: 'Palmas', state: 'TO', street: 'Rua 1', district: 'Centro (Taquaralto)'),
    '77015202': CepLookup.found(
        city: 'Palmas', state: 'TO', street: 'Quadra ACSU SO 20 Avenida NS 1', district: 'Plano Diretor Sul'),
    '77500564': CepLookup.found(city: 'Porto Nacional', state: 'TO', street: 'Rua 2', district: 'Loteamento São José'),
    '01001000': CepLookup.found(city: 'São Paulo', state: 'SP', street: 'Praça da Sé', district: 'Sé'),
    '77060000': CepLookup.notFound(),
  };

  /// Faixa de CEPs de Palmas usada pelo plano B (documentada em `docs/SIMULACOES.md`).
  static bool inPalmasRange(String cep) {
    final n = int.tryParse(cep);
    return n != null && n >= 77000000 && n <= 77299999;
  }

  @override
  Future<CepLookup> lookup(String cep) async {
    calls++;
    if (offline) throw const CepUnavailable('modo fora (teste)');
    final known = base[cep];
    if (known != null) return known;
    // Fora da base: na faixa de Palmas vale como CEP geral da cidade, sem rua.
    return inPalmasRange(cep) ? const CepLookup.found(city: 'Palmas', state: 'TO') : const CepLookup.notFound();
  }
}
