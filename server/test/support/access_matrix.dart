import 'package:api_contract/api_contract.dart';

/// 009 T009 (research R5): quem pode chamar cada operação do `openapi.yaml`.
///
/// O grupo sai do contrato: `security: []` é pública; o resto pelo começo do caminho. Caminho que
/// não cai em nenhum grupo reprova a esteira (rota nova sem dono definido).
enum Grupo {
  /// `security: []`: qualquer um, com ou sem sessão.
  publica,

  /// Qualquer conta ativa com sessão (cliente, entregador ou ADM): `/me`, `/orders`, catálogo...
  conta,

  /// Só o entregador (`/courier/*`).
  entregador,

  /// Só o ADM (`/admin/*` e as `/demo/*` que pedem papel).
  adm,
}

const _prefixosDeConta = [
  '/me',
  '/orders',
  '/products',
  '/catalog',
  '/categories',
  '/promotions',
  '/cep',
  '/legal',
  '/avatars',
  '/product-images',
  '/auth',
];

/// O grupo da operação, ou `null` quando o caminho é desconhecido.
Grupo? grupoDe(ContractOperation op) {
  final p = op.pathTemplate;
  if (op.isPublic) return Grupo.publica;
  if (p.startsWith('/admin/') || p.startsWith('/demo/')) return Grupo.adm;
  if (p.startsWith('/courier/')) return Grupo.entregador;
  for (final prefixo in _prefixosDeConta) {
    if (p == prefixo || p.startsWith('$prefixo/') || p.startsWith('$prefixo?')) return Grupo.conta;
  }
  return null;
}

/// Operações sobre um recurso de um cliente (pedido, cartão, linha do carrinho, avaliação): outro
/// cliente recebe `404`, sem revelar que o recurso existe.
bool deOutroCliente(ContractOperation op) =>
    op.pathTemplate.startsWith('/orders/{id}') || op.pathTemplate == '/me/cards/{id}';
