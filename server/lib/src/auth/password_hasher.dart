import 'package:bcrypt/bcrypt.dart';

/// Hash de senha com bcrypt (custo `BCRYPT_COST`).
class PasswordHasher {
  PasswordHasher({this.cost = 10}) : _dummyHash = BCrypt.hashpw('senha-falsa-para-tempo-igual', BCrypt.gensalt(logRounds: cost));

  final int cost;

  /// Hash falso, gerado na subida: o login de e-mail inexistente roda o bcrypt contra ele,
  /// para o tempo de resposta ser igual ao de uma conta real (001 research R11 L2).
  final String _dummyHash;

  String hash(String password) => BCrypt.hashpw(password, BCrypt.gensalt(logRounds: cost));

  bool verify(String password, String hash) {
    try {
      return BCrypt.checkpw(password, hash);
    } on Object {
      return false;
    }
  }

  /// Gasta o mesmo tempo de [verify] e sempre devolve `false`.
  bool verifyDummy(String password) {
    verify(password, _dummyHash);
    return false;
  }
}
