import 'package:core/core.dart';

import '../../app/app_dependencies.dart';

abstract interface class AccountDeletionServer {
  Future<AccountDeletionPreview> preview();
  Future<void> delete({String? password, String? word, required bool acceptRefundLoss});

  /// Depois da exclusão: limpa a sessão, o aparelho lembrado, carrinho e favoritos locais.
  Future<void> forgetLocally();
}

class DefaultAccountDeletionServer implements AccountDeletionServer {
  DefaultAccountDeletionServer({required PrivacyRepository privacy}) : _privacy = privacy;
  final PrivacyRepository _privacy;

  @override
  Future<AccountDeletionPreview> preview() => _privacy.preview();

  @override
  Future<void> delete({String? password, String? word, required bool acceptRefundLoss}) =>
      _privacy.delete(password: password, word: word, acceptRefundLoss: acceptRefundLoss);

  @override
  Future<void> forgetLocally() async {
    final deps = AppDependencies.instance;
    deps.notificationPoller.stop();
    deps.cartStore.clear();
    deps.favoritesStore.clear();
    await deps.authRepository.logout(); // o 401 é ignorado; a sessão e o lembrete locais saem
  }
}
