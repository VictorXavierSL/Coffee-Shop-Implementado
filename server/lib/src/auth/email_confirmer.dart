import 'package:postgres/postgres.dart';

/// Confirmação do e-mail no cadastro (005 research R4, FR-005), atrás de uma interface.
///
/// **Simulado**: o [AutoApproveConfirmer] só marca `users.email_confirmed_at = agora`. Para
/// confirmar de verdade, outra implementação envia um código pelo `Mailer` e só marca depois que
/// a pessoa digitar (documentado em `docs/SIMULACOES.md`).
abstract interface class EmailConfirmer {
  /// Devolve o que vai em `emailConfirmation` na resposta do cadastro.
  Future<String> confirm(TxSession tx, String userId, DateTime now);
}

class AutoApproveConfirmer implements EmailConfirmer {
  const AutoApproveConfirmer();

  @override
  Future<String> confirm(TxSession tx, String userId, DateTime now) async {
    await tx.execute(Sql.named('UPDATE users SET email_confirmed_at = @now WHERE id = @id'),
        parameters: {'now': now, 'id': userId});
    return 'auto_approved';
  }
}
