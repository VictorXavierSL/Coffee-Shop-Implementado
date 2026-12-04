import 'package:core/core.dart';

abstract interface class AdminRatingsServer {
  Future<AdminRatingPage> page({required String kind, bool? blocked, bool? featured, String? cursor});
  Future<AdminRating> block(String id, String reason);
  Future<AdminRating> unblock(String id);
  Future<AdminRating> feature(String id);
  Future<void> delete(String id);
}

class DefaultAdminRatingsServer implements AdminRatingsServer {
  DefaultAdminRatingsServer({required AdminPeopleRepository people}) : _people = people;
  final AdminPeopleRepository _people;

  @override
  Future<AdminRatingPage> page({required String kind, bool? blocked, bool? featured, String? cursor}) =>
      _people.ratings(kind: kind, blocked: blocked, featured: featured, cursor: cursor);
  @override
  Future<AdminRating> block(String id, String reason) => _people.block(id, reason);
  @override
  Future<AdminRating> unblock(String id) => _people.unblock(id);
  @override
  Future<AdminRating> feature(String id) => _people.feature(id);
  @override
  Future<void> delete(String id) => _people.deleteRating(id);
}
