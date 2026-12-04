import '../app_context.dart';
import '../http/responses.dart';
import '../legal/legal_service.dart';

/// Dados públicos do usuário no contrato 1.1.0 (sem hash de senha, sem lembrete).
Future<Map<String, Object?>> userJson(AppContext ctx, String id) async {
  final r = await ctx.db.query('''
    SELECT u.id, u.name, u.email, u.username, u.role, u.avatar_id, u.member_since, u.address_title,
           u.address_line, u.provider, u.email_confirmed_at, (u.password_hash IS NOT NULL) AS has_password,
           a.cep, a.street, a.district, a.block, a.lot, a.complement, a.reference, a.point_status,
           a.latitude, a.longitude
      FROM users u LEFT JOIN addresses a ON a.user_id = u.id
     WHERE u.id = @id''', {'id': id});
  final u = r.first.toColumnMap();
  final hasAddress = u['cep'] != null;
  return {
    'id': u['id'],
    'name': u['name'],
    'email': u['email'],
    'username': u['username'],
    'role': u['role'],
    'avatarUrl': u['avatar_id'] == null ? null : '/v1/avatars/${u['avatar_id']}',
    'memberSince': utc(u['member_since'] as DateTime),
    'address': u['address_title'] == null ? null : {'title': u['address_title'], 'line': u['address_line']},
    'provider': u['provider'],
    'emailConfirmed': u['email_confirmed_at'] != null,
    'termsAccepted': await LegalService(ctx).hasAccepted(id),
    'hasAddress': hasAddress,
    'deliveryAddress': hasAddress ? deliveryAddressJson(u) : null,
    'hasPassword': u['has_password'] == true, // 1.5.0 (010)
  };
}

/// Linha do endereço (014-A) no formato do contrato.
Map<String, Object?> deliveryAddressJson(Map<String, dynamic> a) => {
      'cep': a['cep'],
      'street': a['street'],
      'district': a['district'],
      'block': a['block'],
      'lot': a['lot'],
      'complement': a['complement'],
      'reference': a['reference'],
      'city': 'Palmas',
      'state': 'TO',
      'pointStatus': a['point_status'],
      // 1.4.0 (014-B): só o ponto confirmado; o do seed (pendente) fica para a taxa.
      'point': a['point_status'] == 'confirmed' && a['latitude'] != null
          ? {'lat': (a['latitude'] as num).toDouble(), 'lng': (a['longitude'] as num).toDouble()}
          : null,
      'formatted': formatAddress(a['block'] as String, a['street'] as String, a['lot'] as String, a['district'] as String),
    };

/// "Quadra 104 Norte, Alameda 5, Lote 10, Plano Diretor Norte, Palmas-TO" (até 160).
String formatAddress(String block, String street, String lot, String district) {
  final line = '$block, $street, Lote $lot, $district, Palmas-TO';
  return line.length <= 160 ? line : '${line.substring(0, 157)}...';
}

/// Iniciais para a boas-vindas sem foto (US2 cenário 5): primeira letra do primeiro e do último nome.
String initialsOf(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  final first = parts.first.substring(0, 1);
  final last = parts.length > 1 ? parts.last.substring(0, 1) : '';
  return (first + last).toUpperCase();
}
