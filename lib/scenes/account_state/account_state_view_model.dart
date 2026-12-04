import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';

import '../../app/inter_screens/error_catalog.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'account_state_coordinator.dart';

/// Situação da conta mostrada (030).
enum AccountStateKind { underReview, blocked }

/// Inter tela de perfil em análise ou bloqueado (030 US1–US2). A sessão e a conta lembrada já
/// foram esquecidas antes de abrir. Em análise: "Tentar de novo" (refaz a entrada; se continuar, a
/// chave dá mais uma volta) e "Voltar ao login". Bloqueado: o motivo, em texto, e "Voltar ao login".
class AccountStateViewModel extends ChangeNotifier with SafeChangeNotifier {
  AccountStateViewModel({
    required ApiException error,
    required AccountStateCoordinator coordinator,
    Future<User> Function()? retry,
  })  : _coordinator = coordinator,
        _retry = retry {
    _apply(error);
  }

  final AccountStateCoordinator _coordinator;
  final Future<User> Function()? _retry;

  late AccountStateKind _kind;
  String? _reason;
  StateAnimationId _animation = StateAnimationId.accountReview;
  int _playToken = 0;
  bool _retrying = false;

  AccountStateKind get kind => _kind;
  StateAnimationId get animation => _animation;
  int get playToken => _playToken;
  bool get isRetrying => _retrying;

  void _apply(ApiException e) {
    if (e.code == 'account_suspended') {
      _kind = AccountStateKind.blocked;
      _animation = StateAnimationId.accountBlocked;
      final reason = e.details?['reason'];
      _reason = reason is String && reason.trim().isNotEmpty ? reason.trim() : null;
    } else {
      _kind = AccountStateKind.underReview;
    }
  }

  String get title =>
      _kind == AccountStateKind.blocked ? InterScreenTexts.accountBlockedTitle : InterScreenTexts.accountReviewTitle;

  /// Motivo da suspensão (só na bloqueada), sempre como texto.
  String? get reasonText => _reason == null ? null : InterScreenTexts.accountBlockedReason(_reason!);

  String get message =>
      _kind == AccountStateKind.blocked ? InterScreenTexts.accountBlockedHelp : InterScreenTexts.accountReviewMessage;

  /// "Tentar de novo" só na análise e só quando há como refazer a entrada (veio do login).
  bool get canRetry => _kind == AccountStateKind.underReview && _retry != null;

  Future<void> retry() async {
    final again = _retry;
    if (again == null || _retrying) return;
    _retrying = true;
    notifyListeners();
    try {
      final user = await again();
      _coordinator.signedIn(user);
    } on ApiException catch (e) {
      if (e.code == 'account_under_review' || e.code == 'account_suspended') {
        final was = _kind;
        _apply(e);
        // Continua em análise: só mais uma volta da chave. Virou bloqueada: a animação dela.
        _animation = _kind == was && was == AccountStateKind.underReview
            ? StateAnimationId.accountReviewRetry
            : _animation;
        _playToken++;
      } else {
        _coordinator.showMessage(AppMessageFactory.error(ErrorCatalog.resolve(e).title));
      }
    } finally {
      _retrying = false;
      notifyListeners();
    }
  }

  void backToLogin() => _coordinator.goToLogin();

  ActionButtonViewModel get retryButton =>
      ActionButtonFactory.primary(label: 'Tentar de novo', isLoading: _retrying, onPressed: retry);

  ActionButtonViewModel get loginButton => canRetry
      ? ActionButtonFactory.outline(label: 'Voltar ao login', onPressed: _retrying ? null : backToLogin)
      : ActionButtonFactory.primary(label: 'Voltar ao login', onPressed: backToLogin);
}
