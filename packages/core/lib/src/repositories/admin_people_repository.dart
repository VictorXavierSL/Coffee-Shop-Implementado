import '../api/api_client.dart';
import '../models/admin_people_models.dart';

/// Pessoas do Painel de ADM (026): usuários, entregadores e moderação das avaliações, e a análise
/// da 030 (T007). As ações sensíveis levam a senha do ADM a cada vez (`X-Admin-Password`).
class AdminPeopleRepository {
  AdminPeopleRepository({required ApiClient api}) : _api = api;
  final ApiClient _api;

  static Map<String, String> _pwd(String password) => {'X-Admin-Password': password};

  Future<AdminUserPage> users({String? q, AccountStatus? status, bool locked = false, AdminRole? role, String? cursor}) async =>
      AdminUserPage.fromJson((await _api.get('/admin/users', query: {
        if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
        if (locked) 'status': 'locked' else if (status != null) 'status': status.apiValue,
        if (role != null) 'role': role.apiValue,
        if (cursor != null) 'cursor': cursor,
      }))!);

  Future<AdminUserDetail> user(String id) async => AdminUserDetail.fromJson((await _api.get('/admin/users/$id'))!);

  /// O código vai pela caixa da 005; conta Google/Apple → `409 no_password`.
  Future<void> sendPasswordReset(String id) => _api.post('/admin/users/$id/password-reset', const {});

  Future<void> unlock(String id) => _api.post('/admin/users/$id/unlock', const {});

  Future<AdminUserDetail> suspend(String id, String reason, {required String password}) async => AdminUserDetail.fromJson(
      (await _api.post('/admin/users/$id/suspend', {'reason': reason}, _pwd(password)))!);

  Future<AdminUserDetail> reactivate(String id, {required String password}) async =>
      AdminUserDetail.fromJson((await _api.post('/admin/users/$id/reactivate', const {}, _pwd(password)))!);

  /// 030 T007: "Colocar em análise" (nota interna opcional, até 500).
  Future<AdminUserDetail> startReview(String id, {String? note, required String password}) async => AdminUserDetail.fromJson(
      (await _api.post('/admin/users/$id/review', {if (note != null) 'note': note}, _pwd(password)))!);

  /// 030 T007: "Encerrar análise".
  Future<AdminUserDetail> endReview(String id, {required String password}) async =>
      AdminUserDetail.fromJson((await _api.post('/admin/users/$id/review/end', const {}, _pwd(password)))!);

  Future<AdminUserDetail> setRole(String id, AdminRole role, {required String password}) async => AdminUserDetail.fromJson(
      (await _api.put('/admin/users/$id/role', {'role': role.apiValue}, const {}, _pwd(password)))!);

  Future<AdminUserPage> couriers({String? q, String? cursor}) async => AdminUserPage.fromJson((await _api.get('/admin/couriers', query: {
        if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
        if (cursor != null) 'cursor': cursor,
      }))!);

  Future<AdminUserDetail> courier(String id) async => AdminUserDetail.fromJson((await _api.get('/admin/couriers/$id'))!);

  Future<AdminRatingPage> ratings({
    String kind = 'product',
    String? productId,
    int? rating,
    bool? withComment,
    bool? blocked,
    bool? featured,
    String? cursor,
  }) async =>
      AdminRatingPage.fromJson((await _api.get('/admin/ratings', query: {
        'kind': kind,
        if (productId != null) 'productId': productId,
        if (rating != null) 'rating': '$rating',
        if (withComment != null) 'withComment': '$withComment',
        if (blocked != null) 'blocked': '$blocked',
        if (featured != null) 'featured': '$featured',
        if (cursor != null) 'cursor': cursor,
      }))!);

  Future<AdminRating> block(String id, String reason) async =>
      AdminRating.fromJson((await _api.post('/admin/ratings/$id/block', {'reason': reason}))!);
  Future<AdminRating> unblock(String id) async => AdminRating.fromJson((await _api.post('/admin/ratings/$id/unblock', const {}))!);
  Future<AdminRating> feature(String id) async => AdminRating.fromJson((await _api.post('/admin/ratings/$id/feature', const {}))!);
  Future<void> deleteRating(String id) => _api.delete('/admin/ratings/$id');
}
