import 'package:flutter/foundation.dart';

/// Modelos de domínio. Cada um sabe se construir a partir do JSON da API
/// (`fromJson`) — o formato está no contrato (`packages/api_contract/openapi.yaml`).
///
/// Leitura tolerante: campos desconhecidos são ignorados e valores novos de enum caem
/// num padrão, para o app não quebrar quando o contrato ganhar algo compatível.

typedef Json = Map<String, dynamic>;

/// Papel da conta. Rotas por papel chegam na onda 7 (024).
enum UserRole {
  cliente('cliente'),
  adm('adm'),
  entregador('entregador');

  const UserRole(this.apiValue);
  final String apiValue;

  static UserRole fromApi(String? value) =>
      values.firstWhere((r) => r.apiValue == value, orElse: () => cliente);
}

@immutable
class User {
  const User({
    required this.id,
    required this.name,
    required this.email,
    required this.memberSince,
    this.username = '',
    this.role = UserRole.cliente,
    this.avatarUrl,
    this.address,
    this.provider = AuthProvider.password,
    this.emailConfirmed = true,
    this.termsAccepted = true,
    this.deliveryAddress,
  });

  final String id;
  final String name;
  final String email;

  /// Nome de usuário (login por usuário chega na 005).
  final String username;
  final UserRole role;
  final String? avatarUrl;
  final DateTime memberSince;
  final Address? address;

  /// Como a conta entra (005): senha, Google ou Apple.
  final AuthProvider provider;
  final bool emailConfirmed;

  /// Aceitou as versões vigentes dos Termos e da Política (021-A)? Ausente = `true` (onda 1).
  final bool termsAccepted;

  /// Endereço de entrega estruturado (014-A); `null` = precisa cadastrar.
  final DeliveryAddress? deliveryAddress;

  bool get hasAddress => deliveryAddress != null;

  factory User.fromJson(Json json) => User(
        id: json['id'] as String,
        name: json['name'] as String,
        email: json['email'] as String,
        username: json['username'] as String? ?? '',
        role: UserRole.fromApi(json['role'] as String?),
        avatarUrl: json['avatarUrl'] as String?,
        memberSince: DateTime.parse(json['memberSince'] as String),
        address: json['address'] == null ? null : Address.fromJson(json['address'] as Json),
        provider: AuthProvider.fromApi(json['provider'] as String?),
        emailConfirmed: json['emailConfirmed'] as bool? ?? true,
        termsAccepted: json['termsAccepted'] as bool? ?? true,
        deliveryAddress: json['deliveryAddress'] is Map
            ? DeliveryAddress.fromJson((json['deliveryAddress'] as Map).cast<String, dynamic>())
            : null,
      );
}

@immutable
class Address {
  const Address({required this.title, required this.line, this.note});

  /// Ex.: "Casa".
  final String title;

  /// Ex.: "Quadra 104 Norte, Alameda 5, Lote 10, Plano Diretor Norte, Palmas-TO".
  final String line;
  final String? note;

  factory Address.fromJson(Json json) => Address(
        title: json['title'] as String,
        line: json['line'] as String,
        note: json['note'] as String?,
      );

  Json toJson() => {'title': title, 'line': line, if (note != null) 'note': note};

  Address copyWith({String? note}) => Address(title: title, line: line, note: note ?? this.note);
}

@immutable
class Session {
  const Session({required this.token, required this.user, this.expiresAt});

  final String token;
  final User user;

  /// Validade do token (contrato 1.0.0); depois dela o servidor responde `401`.
  final DateTime? expiresAt;

  factory Session.fromJson(Json json) => Session(
        token: json['token'] as String,
        user: User.fromJson(json['user'] as Json),
        expiresAt: json['expiresAt'] == null ? null : DateTime.parse(json['expiresAt'] as String),
      );

  Session copyWith({User? user}) => Session(token: token, user: user ?? this.user, expiresAt: expiresAt);
}

@immutable
class ProductCategory {
  const ProductCategory({required this.id, required this.name});

  final String id;
  final String name;

  factory ProductCategory.fromJson(Json json) =>
      ProductCategory(id: json['id'] as String, name: json['name'] as String);
}

@immutable
class ProductSize {
  const ProductSize({required this.code, required this.price});

  /// "S", "M" ou "L".
  final String code;
  final double price;

  factory ProductSize.fromJson(Json json) =>
      ProductSize(code: json['code'] as String, price: (json['price'] as num).toDouble());
}

@immutable
class Product {
  const Product({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.description,
    required this.categoryId,
    required this.rating,
    required this.reviewCount,
    required this.sizes,
    this.imageUrl,
    this.features = const [],
    this.isAvailable = true,
  });

  final String id;
  final String name;
  final String subtitle;
  final String description;
  final String categoryId;
  final double rating;
  final int reviewCount;
  final String? imageUrl;
  final List<ProductSize> sizes;

  /// Códigos de diferenciais: "fast_delivery", "quality_bean", "extra_milk".
  final List<String> features;
  final bool isAvailable;

  /// Preço de vitrine: o do tamanho "M" ou, se não houver, o primeiro.
  double get displayPrice =>
      sizes.firstWhere((s) => s.code == 'M', orElse: () => sizes.first).price;

  double priceFor(String sizeCode) =>
      sizes.firstWhere((s) => s.code == sizeCode, orElse: () => sizes.first).price;

  factory Product.fromJson(Json json) => Product(
        id: json['id'] as String,
        name: json['name'] as String,
        subtitle: json['subtitle'] as String,
        description: json['description'] as String,
        categoryId: json['categoryId'] as String,
        rating: (json['rating'] as num).toDouble(),
        reviewCount: json['reviewCount'] as int,
        imageUrl: json['imageUrl'] as String?,
        sizes: (json['sizes'] as List).cast<Json>().map(ProductSize.fromJson).toList(),
        features: (json['features'] as List? ?? const []).cast<String>(),
        isAvailable: json['isAvailable'] as bool? ?? true,
      );
}

@immutable
class Promotion {
  const Promotion({required this.id, required this.tag, required this.title, this.imageUrl});

  final String id;
  final String tag;
  final String title;
  final String? imageUrl;

  factory Promotion.fromJson(Json json) => Promotion(
        id: json['id'] as String,
        tag: json['tag'] as String,
        title: json['title'] as String,
        imageUrl: json['imageUrl'] as String?,
      );
}

enum DeliveryType {
  deliver('deliver'),
  pickUp('pick_up');

  const DeliveryType(this.apiValue);
  final String apiValue;

  static DeliveryType fromApi(String value) =>
      values.firstWhere((t) => t.apiValue == value, orElse: () => deliver);
}

/// Formas de pagamento do contrato 1.0.0 — sempre pagas no app, sem dinheiro (007).
enum PaymentMethod {
  pix('pix', 'Pix'),
  credit('credit', 'Cartão de crédito'),
  debit('debit', 'Cartão de débito');

  const PaymentMethod(this.apiValue, this.label);
  final String apiValue;

  /// Nome exibido na tela.
  final String label;

  static PaymentMethod fromApi(String? value) =>
      values.firstWhere((m) => m.apiValue == value, orElse: () => pix);
}

enum OrderStatus {
  placed('placed'),
  preparing('preparing'),
  onTheWay('on_the_way'),
  delivered('delivered');

  const OrderStatus(this.apiValue);
  final String apiValue;

  /// Quantas das 4 etapas já foram concluídas.
  int get completedSteps => index + 1;

  static OrderStatus fromApi(String value) =>
      values.firstWhere((s) => s.apiValue == value, orElse: () => placed);
}

/// Item do carrinho (estado local do app, ainda não enviado à API).
@immutable
class CartItem {
  const CartItem({required this.product, required this.sizeCode, required this.quantity});

  final Product product;
  final String sizeCode;
  final int quantity;

  /// Chave única: o mesmo produto em tamanhos diferentes são itens diferentes.
  String get key => '${product.id}:$sizeCode';
  double get unitPrice => product.priceFor(sizeCode);
  double get total => unitPrice * quantity;

  CartItem copyWith({int? quantity}) =>
      CartItem(product: product, sizeCode: sizeCode, quantity: quantity ?? this.quantity);

  Json toOrderJson() => {'productId': product.id, 'size': sizeCode, 'quantity': quantity};
}

/// Resumo de valores devolvido por `POST /orders/quote` e dentro do pedido.
@immutable
class PriceSummary {
  const PriceSummary({
    required this.subtotal,
    required this.deliveryFee,
    required this.deliveryFeeOriginal,
    required this.discount,
    required this.total,
    this.discountLabel,
  });

  final double subtotal;
  final double deliveryFee;
  final double deliveryFeeOriginal;
  final double discount;
  final double total;
  final String? discountLabel;

  bool get hasDeliveryDiscount => deliveryFeeOriginal > deliveryFee;

  factory PriceSummary.fromJson(Json json) => PriceSummary(
        subtotal: (json['subtotal'] as num).toDouble(),
        deliveryFee: (json['deliveryFee'] as num).toDouble(),
        deliveryFeeOriginal: (json['deliveryFeeOriginal'] as num).toDouble(),
        discount: (json['discount'] as num).toDouble(),
        total: (json['total'] as num).toDouble(),
        discountLabel: json['discountLabel'] as String?,
      );
}

@immutable
class OrderLine {
  const OrderLine({
    required this.productId,
    required this.name,
    required this.size,
    required this.quantity,
    required this.unitPrice,
  });

  final String productId;
  final String name;
  final String size;
  final int quantity;
  final double unitPrice;

  factory OrderLine.fromJson(Json json) => OrderLine(
        productId: json['productId'] as String,
        name: json['name'] as String,
        size: json['size'] as String,
        quantity: json['quantity'] as int,
        unitPrice: (json['unitPrice'] as num).toDouble(),
      );
}

@immutable
class Courier {
  const Courier({required this.name, required this.phone});

  final String name;
  final String phone;

  factory Courier.fromJson(Json json) =>
      Courier(name: json['name'] as String, phone: json['phone'] as String);
}

@immutable
class Order {
  const Order({
    required this.id,
    required this.status,
    required this.deliveryType,
    required this.items,
    required this.summary,
    required this.paymentMethod,
    required this.createdAt,
    required this.estimatedMinutes,
    this.address,
    this.courier,
  });

  final String id;
  final OrderStatus status;
  final DeliveryType deliveryType;
  final Address? address;
  final List<OrderLine> items;
  final PriceSummary summary;
  final PaymentMethod paymentMethod;
  final DateTime createdAt;
  final int estimatedMinutes;
  final Courier? courier;

  factory Order.fromJson(Json json) => Order(
        id: json['id'] as String,
        status: OrderStatus.fromApi(json['status'] as String),
        deliveryType: DeliveryType.fromApi(json['deliveryType'] as String),
        address: json['address'] == null ? null : Address.fromJson(json['address'] as Json),
        items: (json['items'] as List).cast<Json>().map(OrderLine.fromJson).toList(),
        summary: PriceSummary.fromJson(json['summary'] as Json),
        paymentMethod: PaymentMethod.fromApi(json['paymentMethod'] as String?),
        createdAt: DateTime.parse(json['createdAt'] as String),
        estimatedMinutes: json['estimatedMinutes'] as int,
        courier: json['courier'] == null ? null : Courier.fromJson(json['courier'] as Json),
      );
}

// ---------------------------------------------------------------------------------- onda 2

/// Como a conta entra (005).
enum AuthProvider {
  password('password'),
  google('google'),
  apple('apple');

  const AuthProvider(this.apiValue);
  final String apiValue;

  static AuthProvider fromApi(String? value) =>
      values.firstWhere((p) => p.apiValue == value, orElse: () => password);
}

/// Resposta do login, do cadastro, do Google/Apple e do `resume` (005): sessão + lembrete.
@immutable
class AuthResult {
  const AuthResult({required this.session, this.rememberToken, this.emailConfirmation});

  final Session session;

  /// Lembrete do aparelho quando pedido no corpo (`"remember": "body"`, celular). Na web vem no
  /// cookie `cs_remember` e fica `null` aqui.
  final String? rememberToken;

  /// Só no cadastro: `auto_approved` (simulado, 005 R4).
  final String? emailConfirmation;

  factory AuthResult.fromJson(Json json) => AuthResult(
        session: Session.fromJson(json),
        rememberToken: json['rememberToken'] as String?,
        emailConfirmation: json['emailConfirmation'] as String?,
      );
}

/// A conta lembrada neste aparelho (boas-vindas, 005 US5).
@immutable
class RememberedAccount {
  const RememberedAccount({
    required this.name,
    required this.initials,
    required this.loginHint,
    required this.provider,
    required this.sessionActive,
    this.avatarUrl,
  });

  final String name;
  final String? avatarUrl;
  final String initials;

  /// O que a pessoa digitou no login (e-mail ou usuário).
  final String loginHint;
  final AuthProvider provider;

  /// A sessão ainda vale: "Entrar" basta; senão a tela de senha (ou o provedor).
  final bool sessionActive;

  factory RememberedAccount.fromJson(Json json) => RememberedAccount(
        name: json['name'] as String,
        avatarUrl: json['avatarUrl'] as String?,
        initials: json['initials'] as String? ?? '?',
        loginHint: json['loginHint'] as String? ?? '',
        provider: AuthProvider.fromApi(json['provider'] as String?),
        sessionActive: json['sessionActive'] as bool? ?? false,
      );
}

/// Tipo de documento legal (021-A).
enum LegalType {
  terms('terms'),
  privacy('privacy'),
  credits('credits');

  const LegalType(this.apiValue);
  final String apiValue;

  static LegalType fromApi(String? value) => values.firstWhere((t) => t.apiValue == value, orElse: () => terms);
}

@immutable
class LegalDocument {
  const LegalDocument({
    required this.type,
    required this.version,
    required this.title,
    required this.body,
    required this.effectiveAt,
    this.changesSummary,
  });

  final LegalType type;
  final String version;
  final String title;

  /// Texto puro (o app mostra como texto, nunca como HTML).
  final String body;
  final DateTime effectiveAt;

  /// Resumo do que mudou (versão nova, 021-A US2).
  final String? changesSummary;

  factory LegalDocument.fromJson(Json json) => LegalDocument(
        type: LegalType.fromApi(json['type'] as String?),
        version: json['version'] as String,
        title: json['title'] as String,
        body: json['body'] as String,
        effectiveAt: DateTime.parse(json['effectiveAt'] as String),
        changesSummary: json['changesSummary'] as String?,
      );
}

/// Versões vigentes dos Termos e da Política (para aceitar).
@immutable
class LegalVersions {
  const LegalVersions({required this.terms, required this.privacy});
  final String terms;
  final String privacy;

  Json toJson() => {'termsVersion': terms, 'privacyVersion': privacy};

  factory LegalVersions.fromJson(Json json) => LegalVersions(
        terms: (json['terms'] as Map)['version'] as String,
        privacy: (json['privacy'] as Map)['version'] as String,
      );

  /// A partir de `details` de `409 terms_outdated` / `403 terms_acceptance_required`.
  static LegalVersions? fromDetails(Json? details) {
    final t = details?['termsVersion'];
    final p = details?['privacyVersion'];
    return t is String && p is String ? LegalVersions(terms: t, privacy: p) : null;
  }
}

/// Endereço de entrega (014-A). Só Palmas-TO.
@immutable
class DeliveryAddress {
  const DeliveryAddress({
    required this.cep,
    required this.street,
    required this.district,
    required this.block,
    required this.lot,
    required this.formatted,
    this.complement,
    this.reference,
    this.city = 'Palmas',
    this.state = 'TO',
    this.pointConfirmed = false,
  });

  /// 8 dígitos, sem hífen.
  final String cep;
  final String street;
  final String district;
  final String block;
  final String lot;
  final String? complement;
  final String? reference;
  final String city;
  final String state;

  /// O ponto no mapa foi confirmado (014-B)? Na 014-A fica `false` (`pending`).
  final bool pointConfirmed;

  /// "Quadra 104 Norte, Alameda 5, Lote 10, Plano Diretor Norte, Palmas-TO".
  final String formatted;

  /// CEP com hífen: `77006-002`.
  String get cepLabel => cep.length == 8 ? '${cep.substring(0, 5)}-${cep.substring(5)}' : cep;

  factory DeliveryAddress.fromJson(Json json) => DeliveryAddress(
        cep: json['cep'] as String,
        street: json['street'] as String,
        district: json['district'] as String,
        block: json['block'] as String,
        lot: json['lot'] as String,
        complement: json['complement'] as String?,
        reference: json['reference'] as String?,
        city: json['city'] as String? ?? 'Palmas',
        state: json['state'] as String? ?? 'TO',
        pointConfirmed: json['pointStatus'] == 'confirmed',
        formatted: json['formatted'] as String? ?? '',
      );

  Json toRequestJson() => {
        'cep': cep,
        'street': street,
        'district': district,
        'block': block,
        'lot': lot,
        if (complement != null && complement!.isNotEmpty) 'complement': complement,
        if (reference != null && reference!.isNotEmpty) 'reference': reference,
      };
}

/// Resultado de `GET /cep/{cep}` (014-A).
@immutable
class CepResult {
  const CepResult({required this.cep, this.street, this.district, this.fromFallback = false});

  final String cep;

  /// Rua e setor do serviço de CEP; `null` = a pessoa digita (CEP geral ou plano B).
  final String? street;
  final String? district;

  /// O serviço de CEP não respondeu e o servidor usou a faixa de Palmas (plano B).
  final bool fromFallback;

  factory CepResult.fromJson(Json json) => CepResult(
        cep: json['cep'] as String,
        street: json['street'] as String?,
        district: json['district'] as String?,
        fromFallback: json['source'] == 'fallback',
      );
}
