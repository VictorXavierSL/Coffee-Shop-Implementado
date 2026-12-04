import 'package:core/core.dart';

abstract interface class ProfileServer {
  /// `GET /me`.
  Future<User> me();

  /// `GET /me/orders?cursor=` — 10 por vez, mais novo primeiro.
  Future<OrderHistoryPage> history({String? cursor});
}

class DefaultProfileServer implements ProfileServer {
  DefaultProfileServer({required AuthRepository auth, required ProfileRepository profile})
      : _auth = auth,
        _profile = profile;

  final AuthRepository _auth;
  final ProfileRepository _profile;

  @override
  Future<User> me() => _auth.me();

  @override
  Future<OrderHistoryPage> history({String? cursor}) => _profile.history(cursor: cursor);
}
