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
    this.hasPassword = true,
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

  /// Tem senha local (1.5.0, 010)? `false` em conta Google/Apple que nunca criou: "Criar senha".
  final bool hasPassword;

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
        hasPassword: json['hasPassword'] as bool? ?? true,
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
  const ProductSize({required this.code, required this.price, this.ml});

  /// "S", "M" ou "L" (na tela: P, M e G).
  final String code;
  final double price;

  /// Volume (1.2.0); ausente nos dados antigos → o app não mostra.
  final int? ml;

  factory ProductSize.fromJson(Json json) => ProductSize(
        code: json['code'] as String,
        price: (json['price'] as num).toDouble(),
        ml: json['ml'] as int?,
      );
}

/// Torra do grão (006). Valor desconhecido → [medium].
enum BeanRoast {
  light('light'),
  medium('medium'),
  dark('dark');

  const BeanRoast(this.apiValue);
  final String apiValue;

  static BeanRoast fromApi(String? value) =>
      values.firstWhere((r) => r.apiValue == value, orElse: () => medium);
}

/// Grão do café (006 FR-002): nome, origem, torra e a chave da arte do saco.
@immutable
class Bean {
  const Bean({required this.id, required this.name, required this.origin, required this.roast, required this.illustration});

  final String id;
  final String name;
  final String origin;
  final BeanRoast roast;

  /// Chave da arte do saco no Design System (`BeanBagRegistry`).
  final String illustration;

  factory Bean.fromJson(Json json) => Bean(
        id: json['id'] as String,
        name: json['name'] as String,
        origin: json['origin'] as String,
        roast: BeanRoast.fromApi(json['roast'] as String?),
        illustration: json['illustration'] as String? ?? '',
      );
}

/// Índices de 0 a 5 (passo 0,5). `null` = ausente: o app oculta (diferente de 0).
@immutable
class SensoryProfile {
  const SensoryProfile({this.bitterness, this.sweetness, this.acidity, this.body});

  final double? bitterness;
  final double? sweetness;
  final double? acidity;
  final double? body;

  static double? _index(Object? v) => v is num ? v.toDouble() : null;

  factory SensoryProfile.fromJson(Json json) => SensoryProfile(
        bitterness: _index(json['bitterness']),
        sweetness: _index(json['sweetness']),
        acidity: _index(json['acidity']),
        body: _index(json['body']),
      );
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
    this.bean,
    this.profile,
    this.customization,
    this.canReview = false,
    this.myReview,
  });

  /// Opções de personalização (023); só no detalhe (`GET /products/{id}`).
  final CustomizationOptions? customization;

  /// 019 (só no detalhe): o cliente recebeu um pedido com este café e pode avaliá-lo.
  final bool canReview;

  /// 019 (só no detalhe): a avaliação do cliente, se já fez.
  final MyReview? myReview;

  /// Grão e índices (1.2.0); `null` → o app oculta o cartão ou os índices.
  final Bean? bean;
  final SensoryProfile? profile;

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
        bean: json['bean'] is Map && (json['bean'] as Map)['name'] is String ? Bean.fromJson(json['bean'] as Json) : null,
        profile: json['profile'] is Map ? SensoryProfile.fromJson(json['profile'] as Json) : null,
        customization:
            json['customization'] is Map ? CustomizationOptions.fromJson(json['customization'] as Json) : null,
        canReview: json['canReview'] as bool? ?? false,
        myReview: json['myReview'] is Map ? MyReview.fromJson(json['myReview'] as Json) : null,
      );

  /// Preço "a partir de": o do menor tamanho.
  double get fromPrice => sizes.map((s) => s.price).reduce((a, b) => a < b ? a : b);
}

/// Página de produtos da busca e do catálogo (031).
@immutable
class ProductPage {
  const ProductPage({required this.items, required this.total, this.nextOffset});

  final List<Product> items;
  final int total;
  final int? nextOffset;

  factory ProductPage.fromJson(Json json) => ProductPage(
        items: (json['items'] as List).cast<Json>().map(Product.fromJson).toList(),
        total: json['total'] as int,
        nextOffset: json['nextOffset'] as int?,
      );
}

/// Avaliação só de leitura (006 US2). [authorName] já vem reduzido ("Carla M.").
@immutable
class Review {
  const Review({
    required this.id,
    required this.authorName,
    required this.rating,
    required this.createdAt,
    this.comment,
    this.verifiedPurchase = false,
    this.featured = false,
  });

  final String id;
  final String authorName;
  final int rating;
  final String? comment;
  final DateTime createdAt;

  /// 1.4.0 (019): selo "Comprou este café".
  final bool verifiedPurchase;

  /// 1.6.0 (026): "Em destaque" no topo da lista.
  final bool featured;

  factory Review.fromJson(Json json) => Review(
        id: json['id'] as String,
        authorName: json['authorName'] as String,
        rating: json['rating'] as int,
        comment: json['comment'] as String?,
        createdAt: DateTime.parse(json['createdAt'] as String),
        verifiedPurchase: json['verifiedPurchase'] as bool? ?? false,
        featured: json['featured'] as bool? ?? false,
      );
}

/// Avaliação do próprio cliente (019): de um café ou do pedido.
@immutable
class MyReview {
  const MyReview({required this.rating, this.comment, this.hidden = false, required this.updatedAt});

  final int rating;
  final String? comment;

  /// "Oculta pela moderação" (026).
  final bool hidden;
  final DateTime updatedAt;

  factory MyReview.fromJson(Json json) => MyReview(
        rating: json['rating'] as int,
        comment: json['comment'] as String?,
        hidden: json['status'] == 'hidden',
        updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? DateTime.utc(1970),
      );
}

/// `Order.rating` (019): avaliação do pedido e os cafés ainda sem avaliação.
@immutable
class OrderRatingState {
  const OrderRatingState({required this.orderRated, this.rating, this.pendingProductIds = const []});

  final bool orderRated;
  final MyReview? rating;
  final List<String> pendingProductIds;

  /// Ainda há o que avaliar (convite "Avalie seu pedido").
  bool get hasPending => !orderRated || pendingProductIds.isNotEmpty;

  factory OrderRatingState.fromJson(Json json) => OrderRatingState(
        orderRated: json['orderRated'] as bool? ?? false,
        rating: json['rating'] is Map ? MyReview.fromJson(json['rating'] as Json) : null,
        pendingProductIds: (json['pendingProductIds'] as List? ?? const []).cast<String>(),
      );
}

@immutable
class ReviewPage {
  const ReviewPage({required this.average, required this.total, required this.items, this.nextOffset});

  final double average;
  final int total;
  final List<Review> items;
  final int? nextOffset;

  factory ReviewPage.fromJson(Json json) => ReviewPage(
        average: (json['average'] as num).toDouble(),
        total: json['total'] as int,
        items: (json['items'] as List).cast<Json>().map(Review.fromJson).toList(),
        nextOffset: json['nextOffset'] as int?,
      );
}

enum RecommendationReason { yourOrders, mostOrdered }

/// Indicação do dia (006 US4) e a chance de mostrar o popup, vinda do servidor.
@immutable
class Recommendation {
  const Recommendation({
    required this.product,
    required this.reason,
    required this.chance,
    this.basedOnName,
    this.relation,
  });

  final Product product;
  final RecommendationReason reason;

  /// Café pedido que gerou a indicação (só em [RecommendationReason.yourOrders]).
  final String? basedOnName;

  /// `category` ou `bean`.
  final String? relation;
  final double chance;

  factory Recommendation.fromJson(Json json) => Recommendation(
        product: Product.fromJson(json['product'] as Json),
        reason: json['reason'] == 'your_orders' ? RecommendationReason.yourOrders : RecommendationReason.mostOrdered,
        basedOnName: (json['basedOn'] as Map?)?['name'] as String?,
        relation: json['relation'] as String?,
        chance: (json['chance'] as num).toDouble(),
      );
}

@immutable
class Promotion {
  const Promotion({
    required this.id,
    required this.tag,
    required this.title,
    this.imageUrl,
    this.rule = '',
    this.startsAt,
    this.endsAt,
    this.couponCode,
    this.hasProducts = false,
    this.isSaved = false,
  });

  final String id;
  final String tag;
  final String title;
  final String? imageUrl;

  /// 1.3.0 (022-A): regra em linguagem simples, validade e o cupom da promoção.
  final String rule;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final String? couponCode;

  /// Só alguns cafés participam ("Ver cafés").
  final bool hasProducts;

  /// O cupom já está na carteira ("Salvo").
  final bool isSaved;

  Promotion copyWith({bool? isSaved}) => Promotion(
        id: id,
        tag: tag,
        title: title,
        imageUrl: imageUrl,
        rule: rule,
        startsAt: startsAt,
        endsAt: endsAt,
        couponCode: couponCode,
        hasProducts: hasProducts,
        isSaved: isSaved ?? this.isSaved,
      );

  factory Promotion.fromJson(Json json) => Promotion(
        id: json['id'] as String,
        tag: json['tag'] as String,
        title: json['title'] as String,
        imageUrl: json['imageUrl'] as String?,
        rule: json['rule'] as String? ?? '',
        startsAt: json['startsAt'] == null ? null : DateTime.parse(json['startsAt'] as String),
        endsAt: json['endsAt'] == null ? null : DateTime.parse(json['endsAt'] as String),
        couponCode: json['couponCode'] as String?,
        hasProducts: json['hasProducts'] as bool? ?? false,
        isSaved: json['isSaved'] as bool? ?? false,
      );
}

/// Cupom aplicado (022-A): em `Cart.coupon` e `PriceSummary.coupon`.
@immutable
class AppliedCoupon {
  const AppliedCoupon({required this.code, required this.amount, required this.label});
  final String code;
  final double amount;

  /// "Desconto (CAFE10)".
  final String label;

  factory AppliedCoupon.fromJson(Json json) => AppliedCoupon(
        code: json['code'] as String,
        amount: (json['amount'] as num).toDouble(),
        label: json['label'] as String,
      );
}

enum CouponStatus { available, reserved }

enum CouponOrigin { welcome, promotion, applied }

/// Cupom da carteira da conta (022-A, `GET /me/coupons`).
@immutable
class AccountCoupon {
  const AccountCoupon({
    required this.code,
    required this.rule,
    required this.expiresAt,
    this.status = CouponStatus.available,
    this.origin = CouponOrigin.applied,
    this.expiresToday = false,
  });

  final String code;
  final String rule;
  final DateTime expiresAt;
  final CouponStatus status;
  final CouponOrigin origin;

  /// 1.5.0 (022-B): vence em menos de 24 h ("Vence hoje").
  final bool expiresToday;

  factory AccountCoupon.fromJson(Json json) => AccountCoupon(
        code: json['code'] as String,
        rule: json['rule'] as String,
        expiresAt: DateTime.parse(json['expiresAt'] as String),
        status: CouponStatus.values.firstWhere((s) => s.name == json['status'], orElse: () => CouponStatus.available),
        origin: CouponOrigin.values.firstWhere((o) => o.name == json['origin'], orElse: () => CouponOrigin.applied),
        expiresToday: json['expiresToday'] as bool? ?? false,
      );
}

/// Cupom usado ou vencido nos últimos 90 dias (1.5.0, 022-B).
class CouponHistoryItem {
  const CouponHistoryItem({required this.code, required this.rule, required this.used, required this.date, this.orderId});

  factory CouponHistoryItem.fromJson(Json json) => CouponHistoryItem(
        code: json['code'] as String,
        rule: json['rule'] as String,
        used: json['status'] == 'used',
        date: DateTime.parse(json['date'] as String),
        orderId: json['orderId'] as String?,
      );

  final String code;
  final String rule;

  /// `false`: venceu sem uso.
  final bool used;
  final DateTime date;
  final String? orderId;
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

  /// 1.4.0 (016): pronto, esperando o entregador.
  awaitingCourier('awaiting_courier'),
  onTheWay('on_the_way'),

  /// 1.4.0 (016): o entregador chegou ("Seu café está na porta!").
  atDoor('at_door'),

  /// Entregue para o cliente (1.4.0: falta a outra confirmação; antes era o fim).
  delivered('delivered'),

  /// 1.4.0 (016): concluído (as duas confirmações ou o prazo).
  completed('completed'),

  /// 1.4.0 (016): retirada.
  readyForPickup('ready_for_pickup'),
  pickedUp('picked_up'),

  /// 1.4.0 (016/017): cancelado (motivo em `Order.cancellation`).
  cancelled('cancelled'),

  /// Esperando o banco ou o Pix (1.3.0, 007).
  awaitingPayment('awaiting_payment'),

  /// Recusado, estornado, expirado ou cancelado antes de confirmar (1.3.0): fora do histórico.
  notPaid('not_paid');

  const OrderStatus(this.apiValue);
  final String apiValue;

  /// Quantas das 4 etapas do acompanhamento antigo já foram concluídas (0 enquanto não pago).
  int get completedSteps => switch (this) {
        placed => 1,
        preparing || awaitingCourier => 2,
        onTheWay || readyForPickup => 3,
        atDoor || delivered || completed || pickedUp => 4,
        cancelled || awaitingPayment || notPaid => 0,
      };

  /// Pedido pago e confirmado.
  bool get isConfirmed => this != awaitingPayment && this != notPaid;

  /// Encerrado para o cliente (sem "Acompanhar pedido").
  bool get isClosed => const {delivered, completed, pickedUp, cancelled, notPaid}.contains(this);

  /// Desconhecido → [notPaid] (007 data-model: o app o ignora na lista).
  static OrderStatus fromApi(String value) =>
      values.firstWhere((s) => s.apiValue == value, orElse: () => notPaid);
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
    this.coupon,
  });

  final double subtotal;
  final double deliveryFee;
  final double deliveryFeeOriginal;
  final double discount;
  final double total;
  final String? discountLabel;

  /// 022-A: cupom aplicado (só sobre os produtos; a taxa nunca é descontada).
  final AppliedCoupon? coupon;

  bool get hasDeliveryDiscount => deliveryFeeOriginal > deliveryFee;

  factory PriceSummary.fromJson(Json json) => PriceSummary(
        subtotal: (json['subtotal'] as num).toDouble(),
        deliveryFee: (json['deliveryFee'] as num).toDouble(),
        deliveryFeeOriginal: (json['deliveryFeeOriginal'] as num).toDouble(),
        discount: (json['discount'] as num).toDouble(),
        total: (json['total'] as num).toDouble(),
        discountLabel: json['discountLabel'] as String?,
        coupon: json['coupon'] is Json ? AppliedCoupon.fromJson(json['coupon'] as Json) : null,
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
    this.sizeMl,
    this.imageUrl,
    this.customizationSummary,
  });

  final String productId;
  final String name;
  final String size;
  final int quantity;
  final double unitPrice;

  /// 1.4.0 (016): ml e foto do momento da compra; resumo da personalização (023).
  final int? sizeMl;
  final String? imageUrl;
  final String? customizationSummary;

  double get total => unitPrice * quantity;

  factory OrderLine.fromJson(Json json) => OrderLine(
        productId: json['productId'] as String,
        name: json['name'] as String,
        size: json['size'] as String,
        quantity: json['quantity'] as int,
        unitPrice: (json['unitPrice'] as num).toDouble(),
        sizeMl: json['sizeMl'] as int?,
        imageUrl: json['imageUrl'] as String?,
        customizationSummary: json['customizationSummary'] as String?,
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

/// Progresso da entrega (016). A marcação escondida do entregador nunca chega aqui (FR-025).
@immutable
class DeliveryProgress {
  const DeliveryProgress({
    this.atDoorAt,
    this.doorSeen = false,
    this.customerConfirmed = false,
    this.courierDelivered = false,
    this.absentRetry = false,
  });

  final DateTime? atDoorAt;
  final bool doorSeen;
  final bool customerConfirmed;
  final bool courierDelivered;

  /// "O entregador não encontrou você no endereço. Ele vai tentar de novo em breve."
  final bool absentRetry;

  static const none = DeliveryProgress();

  factory DeliveryProgress.fromJson(Json json) => DeliveryProgress(
        atDoorAt: json['atDoorAt'] is String ? DateTime.tryParse(json['atDoorAt'] as String) : null,
        doorSeen: json['doorSeen'] == true,
        customerConfirmed: json['customerConfirmed'] == true,
        courierDelivered: json['courierDelivered'] == true,
        absentRetry: json['notice'] == 'absent_retry',
      );
}

/// Estado do reembolso do cancelamento (016/017).
enum RefundStatus {
  processing('processing'),
  available('available'),
  requested('requested'),
  refunded('refunded'),
  failed('failed');

  const RefundStatus(this.apiValue);
  final String apiValue;

  static RefundStatus fromApi(String? v) => values.firstWhere((s) => s.apiValue == v, orElse: () => processing);
}

@immutable
class Refund {
  const Refund({
    required this.status,
    required this.amount,
    required this.retainedDeliveryFee,
    required this.retainedCancellationFee,
    required this.method,
    this.cardLast4,
  });

  final RefundStatus status;
  final double amount;
  final double retainedDeliveryFee;
  final double retainedCancellationFee;
  final PaymentMethod method;
  final String? cardLast4;

  factory Refund.fromJson(Json json) => Refund(
        status: RefundStatus.fromApi(json['status'] as String?),
        amount: (json['amount'] as num).toDouble(),
        retainedDeliveryFee: (json['retainedDeliveryFee'] as num? ?? 0).toDouble(),
        retainedCancellationFee: (json['retainedCancellationFee'] as num? ?? 0).toDouble(),
        method: PaymentMethod.fromApi(json['method'] as String?),
        cardLast4: json['cardLast4'] as String?,
      );
}

/// Por que o pedido foi cancelado.
enum CancelReason {
  customer('customer'),
  absent('absent'),
  refused('refused');

  const CancelReason(this.apiValue);
  final String apiValue;

  static CancelReason fromApi(String? v) => values.firstWhere((s) => s.apiValue == v, orElse: () => customer);
}

/// NFC-e de demonstração (018).
@immutable
class Invoice {
  const Invoice({required this.status, this.number, required this.series, this.accessKey, this.issuedAt, this.cancelledAt});

  /// `processing`, `issued`, `cancelled`.
  final String status;
  final int? number;
  final int series;
  final String? accessKey;
  final DateTime? issuedAt;
  final DateTime? cancelledAt;

  factory Invoice.fromJson(Json json) => Invoice(
        status: json['status'] as String? ?? 'processing',
        number: json['number'] as int?,
        series: json['series'] as int? ?? 1,
        accessKey: json['accessKey'] as String?,
        issuedAt: json['issuedAt'] is String ? DateTime.tryParse(json['issuedAt'] as String) : null,
        cancelledAt: json['cancelledAt'] is String ? DateTime.tryParse(json['cancelledAt'] as String) : null,
      );
}

/// Prévia do cancelamento (017): valores pela etapa de agora.
@immutable
class CancellationQuote {
  const CancellationQuote({
    required this.allowed,
    required this.refundAmount,
    required this.retainedDeliveryFee,
    required this.retainedCancellationFee,
    required this.feePercent,
    this.reason,
  });

  final bool allowed;

  /// `already_out`, `not_paid`, `already_cancelled` (`null` quando pode).
  final String? reason;
  final double refundAmount;
  final double retainedDeliveryFee;
  final double retainedCancellationFee;
  final num feePercent;

  factory CancellationQuote.fromJson(Json json) => CancellationQuote(
        allowed: json['allowed'] == true,
        reason: json['reason'] as String?,
        refundAmount: (json['refundAmount'] as num).toDouble(),
        retainedDeliveryFee: (json['retainedDeliveryFee'] as num? ?? 0).toDouble(),
        retainedCancellationFee: (json['retainedCancellationFee'] as num? ?? 0).toDouble(),
        feePercent: json['feePercent'] as num? ?? 10,
      );
}

@immutable
class Cancellation {
  const Cancellation({required this.reason, required this.cancelledAt, this.refund});
  final CancelReason reason;
  final DateTime cancelledAt;
  final Refund? refund;

  factory Cancellation.fromJson(Json json) => Cancellation(
        reason: CancelReason.fromApi(json['reason'] as String?),
        cancelledAt: DateTime.parse(json['cancelledAt'] as String),
        refund: json['refund'] is Json ? Refund.fromJson(json['refund'] as Json) : null,
      );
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
    this.payment,
    this.pix,
    this.delivery = DeliveryProgress.none,
    this.cancellation,
    this.invoice,
    this.rating,
  });

  /// 1.4.0 (018): resumo da nota (null sem pagamento aprovado).
  final Invoice? invoice;

  /// 019: avaliação do pedido; `null` se ainda não foi recebido.
  final OrderRatingState? rating;

  /// 1.4.0 (016): progresso da entrega e cancelamento.
  final DeliveryProgress delivery;
  final Cancellation? cancellation;

  /// Resultado do pagamento (1.3.0); `null` em dados antigos.
  final PaymentInfo? payment;

  /// Cobrança Pix mais recente (015); `null` fora do Pix.
  final PixCharge? pix;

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
        payment: json['payment'] is Json ? PaymentInfo.fromJson(json['payment'] as Json) : null,
        pix: json['pix'] is Json ? PixCharge.fromJson(json['pix'] as Json) : null,
        delivery: json['delivery'] is Json ? DeliveryProgress.fromJson(json['delivery'] as Json) : DeliveryProgress.none,
        cancellation: json['cancellation'] is Json ? Cancellation.fromJson(json['cancellation'] as Json) : null,
        invoice: json['invoice'] is Json ? Invoice.fromJson(json['invoice'] as Json) : null,
        rating: json['rating'] is Json ? OrderRatingState.fromJson(json['rating'] as Json) : null,
      );
}

// ---------------------------------------------------------------------------------- onda 5

/// Ponto geográfico (008).
@immutable
class MapPoint {
  const MapPoint(this.lat, this.lng);
  final double lat;
  final double lng;

  factory MapPoint.fromJson(Json json) => MapPoint((json['lat'] as num).toDouble(), (json['lng'] as num).toDouble());

  Json toJson() => {'lat': lat, 'lng': lng};

  @override
  bool operator ==(Object other) => other is MapPoint && other.lat == lat && other.lng == lng;

  @override
  int get hashCode => Object.hash(lat, lng);
}

/// Trajeto pelas ruas (ou aproximado no plano B).
@immutable
class MapRoute {
  const MapRoute({required this.points, required this.distanceMeters, required this.durationSeconds});
  final List<MapPoint> points;
  final int distanceMeters;
  final int durationSeconds;

  factory MapRoute.fromJson(Json json) => MapRoute(
        points: (json['points'] as List).cast<Json>().map(MapPoint.fromJson).toList(),
        distanceMeters: json['distanceMeters'] as int,
        durationSeconds: json['durationSeconds'] as int,
      );
}

/// De onde veio o trajeto: consultado agora, guardado ou o plano B.
enum MapSource {
  osm('osm'),
  cache('cache'),
  fallback('fallback');

  const MapSource(this.apiValue);
  final String apiValue;

  /// Desconhecido → [fallback] (o app usa o mapa simplificado).
  static MapSource fromApi(String? value) => values.firstWhere((s) => s.apiValue == value, orElse: () => fallback);
}

/// `GET /orders/{id}/map` (008): tudo calculado pelo servidor.
@immutable
class DeliveryMap {
  const DeliveryMap({
    required this.orderId,
    required this.deliveryType,
    required this.store,
    required this.stage,
    required this.stageLabel,
    required this.source,
    this.destination,
    this.route,
    this.courierName,
    this.courierPosition,
    this.etaMinutes,
    this.tileUrl,
    this.attribution,
  });

  final String orderId;
  final DeliveryType deliveryType;
  final MapPoint store;
  final MapPoint? destination;
  final MapRoute? route;
  final String? courierName;
  final MapPoint? courierPosition;
  final String stage;
  final String stageLabel;
  final int? etaMinutes;
  final MapSource source;
  final String? tileUrl;
  final String? attribution;

  bool get isFallback => source == MapSource.fallback || tileUrl == null;

  factory DeliveryMap.fromJson(Json json) {
    final courier = json['courier'];
    return DeliveryMap(
      orderId: json['orderId'] as String,
      deliveryType: DeliveryType.fromApi(json['deliveryType'] as String),
      store: MapPoint.fromJson(json['store'] as Json),
      destination: json['destination'] is Json ? MapPoint.fromJson(json['destination'] as Json) : null,
      route: json['route'] is Json ? MapRoute.fromJson(json['route'] as Json) : null,
      courierName: courier is Json ? courier['name'] as String? : null,
      courierPosition: courier is Json && courier['position'] is Json ? MapPoint.fromJson(courier['position'] as Json) : null,
      stage: json['stage'] as String,
      stageLabel: json['stageLabel'] as String? ?? '',
      etaMinutes: json['etaMinutes'] as int?,
      source: MapSource.fromApi(json['source'] as String?),
      tileUrl: json['tileUrl'] as String?,
      attribution: json['attribution'] as String?,
    );
  }
}

// ---------------------------------------------------------------------------------- onda 4

/// Estado do pagamento (007): `pending → approved | declined`; `approved → refunded`.
enum PaymentStatus {
  pending('pending'),
  approved('approved'),
  declined('declined'),
  refunded('refunded'),

  /// Pix (015): o prazo venceu ou o cliente desistiu. Nada foi cobrado.
  expired('expired'),
  cancelled('cancelled');

  const PaymentStatus(this.apiValue);
  final String apiValue;

  /// Desconhecido (ex.: estados novos de outra versão) → [declined]: nunca parece pago.
  static PaymentStatus fromApi(String? value) =>
      values.firstWhere((s) => s.apiValue == value, orElse: () => declined);
}

/// Resultado do pagamento do pedido (1.3.0). Nunca traz o número do cartão nem o código.
@immutable
class PaymentInfo {
  const PaymentInfo({
    required this.attemptId,
    required this.method,
    required this.status,
    this.reason,
    this.cardBrand,
    this.cardLast4,
  });

  final String attemptId;
  final PaymentMethod method;
  final PaymentStatus status;

  /// Texto para o cliente quando não aprova.
  final String? reason;
  final String? cardBrand;
  final String? cardLast4;

  factory PaymentInfo.fromJson(Json json) => PaymentInfo(
        attemptId: json['attemptId'] as String,
        method: PaymentMethod.fromApi(json['method'] as String?),
        status: PaymentStatus.fromApi(json['status'] as String?),
        reason: json['reason'] as String?,
        cardBrand: json['cardBrand'] as String?,
        cardLast4: json['cardLast4'] as String?,
      );
}

/// Linha do carrinho guardado no servidor (007 D-A): preço sempre do servidor.
@immutable
class CartLine {
  const CartLine({
    required this.lineId,
    required this.productId,
    required this.name,
    required this.size,
    required this.quantity,
    required this.unitPrice,
    required this.lineTotal,
    this.imageUrl,
    this.isAvailable = true,
    this.customization = const Customization(),
    this.customizationSummary,
  });

  /// Personalização canônica (023) e o resumo pronto do servidor.
  final Customization customization;
  final String? customizationSummary;

  final String lineId;
  final String productId;
  final String name;
  final String? imageUrl;

  /// Código do tamanho (`S`, `M`, `L`); a tela mostra P/M/G.
  final String size;
  final int quantity;
  final double unitPrice;
  final double lineTotal;
  final bool isAvailable;

  /// Tamanho na tela: P, M ou G.
  String get sizeLabel => switch (size) { 'S' => 'P', 'L' => 'G', _ => size };

  factory CartLine.fromJson(Json json) => CartLine(
        lineId: json['lineId'] as String,
        productId: json['productId'] as String,
        name: json['name'] as String,
        imageUrl: json['imageUrl'] as String?,
        size: json['size'] as String,
        quantity: json['quantity'] as int,
        unitPrice: (json['unitPrice'] as num).toDouble(),
        lineTotal: (json['lineTotal'] as num).toDouble(),
        isAvailable: json['isAvailable'] as bool? ?? true,
        customization:
            json['customization'] is Map ? Customization.fromJson(json['customization'] as Json) : const Customization(),
        customizationSummary: json['customizationSummary'] as String?,
      );
}

// ------------------------------------------------------------------ personalização (023)

/// Opção de açúcar ou leite.
@immutable
class OptionItem {
  const OptionItem({required this.id, required this.label, this.price = 0});
  final String id;
  final String label;
  final double price;

  factory OptionItem.fromJson(Json json) => OptionItem(
        id: json['id'] as String,
        label: json['label'] as String,
        price: (json['price'] as num? ?? 0).toDouble(),
      );
}

/// Grupo de escolha única (Açúcar ou Leite) com a opção padrão.
@immutable
class OptionGroup {
  const OptionGroup({required this.options, required this.defaultId});
  final List<OptionItem> options;
  final String defaultId;

  OptionItem? byId(String? id) => options.where((o) => o.id == id).firstOrNull;

  factory OptionGroup.fromJson(Json json) => OptionGroup(
        options: (json['options'] as List).cast<Json>().map(OptionItem.fromJson).toList(),
        defaultId: json['defaultId'] as String,
      );
}

/// Adicional com preço por unidade e limite.
@immutable
class ExtraOption {
  const ExtraOption({
    required this.id,
    required this.name,
    required this.price,
    required this.maxQuantity,
    this.isAvailable = true,
  });
  final String id;
  final String name;
  final double price;
  final int maxQuantity;
  final bool isAvailable;

  factory ExtraOption.fromJson(Json json) => ExtraOption(
        id: json['id'] as String,
        name: json['name'] as String,
        price: (json['price'] as num).toDouble(),
        maxQuantity: json['maxQuantity'] as int,
        isAvailable: json['isAvailable'] as bool? ?? true,
      );
}

/// O que um café aceita (só no detalhe do produto).
@immutable
class CustomizationOptions {
  const CustomizationOptions({required this.sugar, this.milk, this.extras = const [], this.noteMaxLength = 100});
  final OptionGroup sugar;

  /// `null` = café sem leite (a seção some).
  final OptionGroup? milk;
  final List<ExtraOption> extras;
  final int noteMaxLength;

  ExtraOption? extra(String id) => extras.where((e) => e.id == id).firstOrNull;

  /// Escolhas padrão deste café.
  Customization get defaults => Customization(sugar: sugar.defaultId, milk: milk?.defaultId);

  /// Prévia do que soma ao preço do tamanho (leite + adicionais); o valor que vale é o do servidor.
  double extrasPrice(Customization c) {
    var cents = ((milk?.byId(c.milk)?.price ?? 0) * 100).round();
    for (final e in c.extras.entries) {
      cents += ((extra(e.key)?.price ?? 0) * 100).round() * e.value;
    }
    return cents / 100;
  }

  factory CustomizationOptions.fromJson(Json json) => CustomizationOptions(
        sugar: OptionGroup.fromJson(json['sugar'] as Json),
        milk: json['milk'] is Map ? OptionGroup.fromJson(json['milk'] as Json) : null,
        extras: (json['extras'] as List? ?? const []).cast<Json>().map(ExtraOption.fromJson).toList(),
        noteMaxLength: json['noteMaxLength'] as int? ?? 100,
      );
}

/// Escolhas do cliente para um item. Campo ausente = padrão do café.
@immutable
class Customization {
  const Customization({this.sugar, this.milk, this.extras = const {}, this.note});
  final String? sugar;
  final String? milk;

  /// id do adicional → quantidade (> 0).
  final Map<String, int> extras;
  final String? note;

  Customization copyWith({String? sugar, String? milk, Map<String, int>? extras, String? note, bool clearNote = false}) =>
      Customization(
        sugar: sugar ?? this.sugar,
        milk: milk ?? this.milk,
        extras: extras ?? this.extras,
        note: clearNote ? null : (note ?? this.note),
      );

  Json toJson() => {
        if (sugar != null) 'sugar': sugar,
        if (milk != null) 'milk': milk,
        'extras': [
          for (final e in extras.entries)
            if (e.value > 0) {'id': e.key, 'quantity': e.value},
        ],
        if (note != null && note!.trim().isNotEmpty) 'note': note,
      };

  factory Customization.fromJson(Json json) => Customization(
        sugar: json['sugar'] as String?,
        milk: json['milk'] as String?,
        extras: {
          for (final e in (json['extras'] as List? ?? const []).cast<Json>()) e['id'] as String: e['quantity'] as int,
        },
        note: json['note'] as String?,
      );
}

/// Aviso que veio com o carrinho (ex.: cupom que saiu, 022; adicional removido, 023).
@immutable
class CartNotice {
  const CartNotice({required this.code, required this.message});
  final String code;
  final String message;

  factory CartNotice.fromJson(Json json) =>
      CartNotice(code: json['code'] as String, message: json['message'] as String);
}

/// Carrinho da conta (`GET /me/cart`): o app só espelha a última resposta.
@immutable
class Cart {
  const Cart({
    required this.lines,
    required this.count,
    required this.deliveryType,
    required this.summary,
    this.notices = const [],
    this.pendingPayment,
    this.cancellationFeePercent = 10,
  });

  /// 1.4.0 (017 FR-010): taxa de cancelamento depois do preparo, para o aviso do pedido.
  final num cancellationFeePercent;

  /// Cupom aplicado (022-A), o mesmo de `summary.coupon`.
  AppliedCoupon? get coupon => summary.coupon;

  /// Pix da conta ainda aguardando (015 US3): "Ver Pix" e "Fazer pedido" desativado.
  final PendingPayment? pendingPayment;

  final List<CartLine> lines;

  /// Unidades no carrinho (o número da sacola).
  final int count;
  final DeliveryType deliveryType;
  final PriceSummary summary;
  final List<CartNotice> notices;

  bool get isEmpty => lines.isEmpty;

  /// Alguma linha ficou indisponível (o pedido não sai até ela sair).
  bool get hasUnavailable => lines.any((l) => !l.isAvailable);

  factory Cart.fromJson(Json json) => Cart(
        lines: ((json['lines'] as List?) ?? const []).cast<Json>().map(CartLine.fromJson).toList(),
        count: json['count'] as int? ?? 0,
        deliveryType: DeliveryType.fromApi(json['deliveryType'] as String? ?? 'deliver'),
        summary: PriceSummary.fromJson(json['summary'] as Json),
        notices: ((json['notices'] as List?) ?? const []).cast<Json>().map(CartNotice.fromJson).toList(),
        pendingPayment:
            json['pendingPayment'] is Json ? PendingPayment.fromJson(json['pendingPayment'] as Json) : null,
        cancellationFeePercent: json['cancellationFeePercent'] as num? ?? 10,
      );
}

/// Pix pendente da conta (015, `Cart.pendingPayment`).
@immutable
class PendingPayment {
  const PendingPayment({required this.orderId, required this.expiresAt});
  final String orderId;
  final DateTime expiresAt;

  factory PendingPayment.fromJson(Json json) => PendingPayment(
        orderId: json['orderId'] as String,
        expiresAt: DateTime.parse(json['expiresAt'] as String),
      );
}

/// Situação da cobrança Pix (015). Desconhecida → [declined]: nunca parece paga.
enum PixStatus {
  awaiting('awaiting'),
  paid('paid'),
  declined('declined'),
  expired('expired'),
  cancelled('cancelled');

  const PixStatus(this.apiValue);
  final String apiValue;

  bool get isFinal => this != awaiting;

  static PixStatus fromApi(String? value) => values.firstWhere((s) => s.apiValue == value, orElse: () => declined);
}

/// Matriz do QR Code gerada pelo servidor (1 = módulo escuro).
@immutable
class QrMatrix {
  const QrMatrix({required this.size, required this.rows});
  final int size;
  final List<String> rows;

  bool isDark(int x, int y) => y < rows.length && x < rows[y].length && rows[y].codeUnitAt(x) == 0x31;

  factory QrMatrix.fromJson(Json json) =>
      QrMatrix(size: json['size'] as int, rows: (json['rows'] as List).cast<String>());
}

/// Cobrança Pix (015): valor, código copia e cola, QR do mesmo texto e prazo.
@immutable
class PixCharge {
  const PixCharge({
    required this.orderId,
    required this.status,
    required this.amount,
    required this.code,
    required this.qr,
    required this.expiresAt,
    required this.secondsLeft,
    this.isDemo = true,
  });

  final String orderId;
  final PixStatus status;
  final double amount;
  final String code;
  final QrMatrix qr;
  final DateTime expiresAt;

  /// Calculado pelo servidor: a contagem da tela recomeça daqui a cada resposta.
  final int secondsLeft;
  final bool isDemo;

  factory PixCharge.fromJson(Json json) => PixCharge(
        orderId: json['orderId'] as String,
        status: PixStatus.fromApi(json['status'] as String?),
        amount: (json['amount'] as num).toDouble(),
        code: json['code'] as String,
        qr: QrMatrix.fromJson(json['qr'] as Json),
        expiresAt: DateTime.parse(json['expiresAt'] as String),
        secondsLeft: json['secondsLeft'] as int? ?? 0,
        isDemo: json['isDemo'] as bool? ?? true,
      );
}

/// Bandeira do cartão salvo.
enum CardBrand {
  visa('visa', 'Visa'),
  mastercard('mastercard', 'Mastercard'),
  elo('elo', 'Elo'),
  other('other', 'Cartão');

  const CardBrand(this.apiValue, this.label);
  final String apiValue;
  final String label;

  static CardBrand fromApi(String? value) => values.firstWhere((b) => b.apiValue == value, orElse: () => other);
}

/// Cartão salvo (007 D-B): só bandeira, 4 últimos, nome e validade.
@immutable
class SavedCard {
  const SavedCard({
    required this.id,
    required this.brand,
    required this.last4,
    required this.holderName,
    required this.expiryMonth,
    required this.expiryYear,
  });

  final String id;
  final CardBrand brand;
  final String last4;
  final String holderName;
  final int expiryMonth;
  final int expiryYear;

  /// "Visa •••• 4242"
  String get label => '${brand.label} •••• $last4';

  /// "12/30"
  String get expiry => '${expiryMonth.toString().padLeft(2, '0')}/${(expiryYear % 100).toString().padLeft(2, '0')}';

  factory SavedCard.fromJson(Json json) => SavedCard(
        id: json['id'] as String,
        brand: CardBrand.fromApi(json['brand'] as String?),
        last4: json['last4'] as String,
        holderName: json['holderName'] as String,
        expiryMonth: json['expiryMonth'] as int,
        expiryYear: json['expiryYear'] as int,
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
  credits('credits'),

  /// 017: políticas de cancelamento e reembolso (só leitura, sem aceite).
  cancellation('cancellation');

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
    this.point,
  });

  /// Ponto confirmado no mapa (014-B); `null` enquanto pendente.
  final MapPoint? point;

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
        point: json['point'] is Json ? MapPoint.fromJson(json['point'] as Json) : null,
      );

  /// Cópia com o ponto escolhido no mapa (vai no `PUT`).
  DeliveryAddress withPoint(MapPoint? point) => DeliveryAddress(
        cep: cep,
        street: street,
        district: district,
        block: block,
        lot: lot,
        formatted: formatted,
        complement: complement,
        reference: reference,
        city: city,
        state: state,
        pointConfirmed: pointConfirmed,
        point: point,
      );

  Json toRequestJson() => {
        'cep': cep,
        'street': street,
        'district': district,
        'block': block,
        'lot': lot,
        if (complement != null && complement!.isNotEmpty) 'complement': complement,
        if (reference != null && reference!.isNotEmpty) 'reference': reference,
        if (point != null) 'point': point!.toJson(),
      };
}

/// `POST /me/address/locate` (014-B): ponto provável do endereço.
@immutable
class AddressLocation {
  const AddressLocation({required this.point, required this.found, required this.source, this.tileUrl, this.attribution});
  final MapPoint point;

  /// `false` = centro do setor ou a loja: o cliente arrasta o pino.
  final bool found;
  final MapSource source;
  final String? tileUrl;
  final String? attribution;

  factory AddressLocation.fromJson(Json json) => AddressLocation(
        point: MapPoint.fromJson(json['point'] as Json),
        found: json['found'] == true,
        source: MapSource.fromApi(json['source'] as String?),
        tileUrl: json['tileUrl'] as String?,
        attribution: json['attribution'] as String?,
      );
}

/// `POST /me/address/preview` (014-B): trajeto, distância e taxa até o pino.
@immutable
class RoutePreview {
  const RoutePreview({required this.destination, required this.route, required this.distanceMeters, required this.deliveryFee, required this.source});
  final MapPoint destination;
  final MapRoute route;
  final int distanceMeters;
  final double deliveryFee;
  final MapSource source;

  factory RoutePreview.fromJson(Json json) => RoutePreview(
        destination: MapPoint.fromJson(json['destination'] as Json),
        route: MapRoute.fromJson(json['route'] as Json),
        distanceMeters: json['distanceMeters'] as int,
        deliveryFee: (json['deliveryFee'] as num).toDouble(),
        source: MapSource.fromApi(json['source'] as String?),
      );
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

// ------------------------------------------------------------------ 020: notificações

/// Destino de uma notificação: a tela e o pedido (020).
enum NotificationScreen {
  orderDetail('order_detail'),
  pix('pix'),
  orderRating('order_rating'),
  chat('chat'),
  unknown('unknown');

  const NotificationScreen(this.apiValue);
  final String apiValue;

  static NotificationScreen fromApi(Object? value) =>
      values.firstWhere((s) => s.apiValue == value, orElse: () => NotificationScreen.unknown);
}

/// Notificação do cliente (020). Título e texto vêm prontos do servidor (texto puro).
@immutable
class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.screen,
    this.orderId,
    required this.read,
    required this.createdAt,
  });

  final String id;

  /// `order_confirmed`, `pix_expiring`… (tipo desconhecido continua aparecendo, compatível).
  final String type;
  final String title;
  final String body;
  final NotificationScreen screen;
  final String? orderId;
  final bool read;
  final DateTime createdAt;

  AppNotification copyWith({bool? read}) => AppNotification(
        id: id,
        type: type,
        title: title,
        body: body,
        screen: screen,
        orderId: orderId,
        read: read ?? this.read,
        createdAt: createdAt,
      );

  factory AppNotification.fromJson(Json json) {
    final link = (json['link'] as Map?)?.cast<String, dynamic>() ?? const {};
    return AppNotification(
      id: json['id'] as String,
      type: json['type'] as String? ?? 'unknown',
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      screen: NotificationScreen.fromApi(link['screen']),
      orderId: link['orderId'] as String?,
      read: json['read'] as bool? ?? false,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.utc(1970),
    );
  }
}

/// Página de notificações (020): 20 por vez, `nextCursor` nulo no fim.
@immutable
class NotificationPage {
  const NotificationPage({required this.items, this.nextCursor});

  final List<AppNotification> items;
  final String? nextCursor;

  factory NotificationPage.fromJson(Json json) => NotificationPage(
        items: [
          for (final i in (json['items'] as List? ?? const [])) AppNotification.fromJson((i as Map).cast<String, dynamic>()),
        ],
        nextCursor: json['nextCursor'] as String?,
      );
}

/// Um pedido no histórico do perfil (010, `GET /me/orders`).
@immutable
class OrderSummary {
  const OrderSummary({
    required this.id,
    required this.number,
    required this.createdAt,
    required this.status,
    required this.itemsSummary,
    required this.itemCount,
    required this.total,
    required this.paymentMethod,
    this.cardLast4,
  });

  final String id;

  /// Número mostrado ao cliente ("1001").
  final String number;
  final DateTime createdAt;
  final OrderStatus status;

  /// "Caffe Mocha M ×2 + 1 item", montado no servidor.
  final String itemsSummary;
  final int itemCount;
  final double total;
  final PaymentMethod paymentMethod;
  final String? cardLast4;

  factory OrderSummary.fromJson(Json json) => OrderSummary(
        id: json['id'] as String,
        number: json['number'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
        status: OrderStatus.fromApi(json['status'] as String),
        itemsSummary: json['itemsSummary'] as String,
        itemCount: (json['itemCount'] as num).toInt(),
        total: (json['total'] as num).toDouble(),
        paymentMethod: PaymentMethod.fromApi(json['paymentMethod'] as String?),
        cardLast4: json['cardLast4'] as String?,
      );
}

/// Página do histórico (010): 10 por vez, `nextCursor` nulo no fim.
@immutable
class OrderHistoryPage {
  const OrderHistoryPage({required this.items, this.nextCursor});

  final List<OrderSummary> items;
  final String? nextCursor;

  factory OrderHistoryPage.fromJson(Json json) => OrderHistoryPage(
        items: [
          for (final i in (json['items'] as List? ?? const [])) OrderSummary.fromJson((i as Map).cast<String, dynamic>()),
        ],
        nextCursor: json['nextCursor'] as String?,
      );
}
