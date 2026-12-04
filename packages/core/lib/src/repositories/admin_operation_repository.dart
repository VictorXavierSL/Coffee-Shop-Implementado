import '../api/api_client.dart';
import '../models/admin_operation_models.dart';
import '../models/models.dart';

/// Operação do Painel de ADM (025): cardápio, promoções e cupons, taxas e revisões.
class AdminOperationRepository {
  AdminOperationRepository({required ApiClient api}) : _api = api;
  final ApiClient _api;

  List<T> _items<T>(Json? json, T Function(Json) parse) =>
      [for (final i in (json!['items'] as List)) parse(i as Json)];

  // Cardápio.
  Future<List<AdminProduct>> products({ProductStatus? status}) async => _items(
      await _api.get('/admin/products', query: {if (status != null) 'status': status.apiValue}), AdminProduct.fromJson);
  Future<AdminProduct> product(String id) async => AdminProduct.fromJson((await _api.get('/admin/products/$id'))!);
  Future<AdminProduct> createProduct(Json body) async => AdminProduct.fromJson((await _api.post('/admin/products', body))!);
  Future<AdminProduct> updateProduct(String id, Json body) async =>
      AdminProduct.fromJson((await _api.put('/admin/products/$id', body))!);

  /// `PUT /admin/products/{id}/image`: JPG ou PNG até 5 MB, conferido pelos bytes. Devolve a URL.
  Future<String> uploadImage(String id, List<int> bytes, {required String contentType}) async {
    final response = await _api.send(ApiRequest(
      method: HttpMethod.put,
      path: '/admin/products/$id/image',
      headers: {'Content-Type': contentType},
      bytes: bytes,
    ));
    if (!response.isSuccess) throw ApiException.fromResponse(response);
    return response.body!['imageUrl'] as String;
  }

  /// Só produto nunca vendido; vendido → `409 product_sold` (arquive).
  Future<void> deleteProduct(String id) => _api.delete('/admin/products/$id');

  /// `GET /admin/beans`: grãos para o formulário do produto.
  Future<List<Bean>> beans() async => _items(await _api.get('/admin/beans'), Bean.fromJson);

  Future<List<AdminCategory>> categories() async => _items(await _api.get('/admin/categories'), AdminCategory.fromJson);
  Future<AdminCategory> saveCategory(String name, {String? id}) async => AdminCategory.fromJson(
      (id == null ? await _api.post('/admin/categories', {'name': name}) : await _api.put('/admin/categories/$id', {'name': name}))!);

  Future<List<AdminExtra>> extras() async => _items(await _api.get('/admin/extras'), AdminExtra.fromJson);
  Future<AdminExtra> saveExtra(Json body, {String? id}) async => AdminExtra.fromJson(
      (id == null ? await _api.post('/admin/extras', body) : await _api.put('/admin/extras/$id', body))!);

  // Promoções e cupons.
  Future<List<AdminPromotion>> promotions() async => _items(await _api.get('/admin/promotions'), AdminPromotion.fromJson);
  Future<AdminPromotion> savePromotion(Json body, {String? id}) async => AdminPromotion.fromJson(
      (id == null ? await _api.post('/admin/promotions', body) : await _api.put('/admin/promotions/$id', body))!);

  Future<List<AdminCoupon>> coupons() async => _items(await _api.get('/admin/coupons'), AdminCoupon.fromJson);
  Future<AdminCoupon> coupon(String id) async => AdminCoupon.fromJson((await _api.get('/admin/coupons/$id'))!);
  Future<AdminCoupon> saveCoupon(Json body, {String? id}) async => AdminCoupon.fromJson(
      (id == null ? await _api.post('/admin/coupons', body) : await _api.put('/admin/coupons/$id', body))!);

  // Taxas: a senha vai a cada salvamento (`X-Admin-Password`).
  Future<Fees> fees() async => Fees.fromJson((await _api.get('/admin/fees'))!);
  Future<Fees> saveFees(Fees fees, {required String password}) async =>
      Fees.fromJson((await _api.put('/admin/fees', fees.toJson(), const {}, {'X-Admin-Password': password}))!);

  // Revisões.
  Future<List<ReviewQueueItem>> reviews() async => _items(await _api.get('/admin/reviews'), ReviewQueueItem.fromJson);
  Future<ReviewDetail> review(String orderId) async => ReviewDetail.fromJson((await _api.get('/admin/reviews/$orderId'))!);
  Future<ReviewDetail> decide(String orderId, String decision, String note) async => ReviewDetail.fromJson(
      (await _api.post('/admin/reviews/$orderId/decision', {'decision': decision, 'note': note}))!);
}
