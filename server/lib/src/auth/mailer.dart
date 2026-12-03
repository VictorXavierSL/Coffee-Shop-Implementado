import '../app_context.dart';
import 'session_service.dart';

/// Carteiro (005 research R7), escolhido por `MAILER`.
///
/// - `demo` → [DemoInboxMailer]: grava na tabela `demo_inbox` (lida por `GET /demo/inbox`, só em
///   `DEMO_MODE`) e avisa no terminal **sem** o conteúdo do e-mail.
/// - `smtp` → [SmtpMailer]: lugar do envio real (esqueleto); não grava nada na caixa.
abstract interface class Mailer {
  Future<void> send({required String userId, required String to, required String subject, required String body});
}

class DemoInboxMailer implements Mailer {
  DemoInboxMailer(this.ctx);
  final AppContext ctx;

  @override
  Future<void> send({required String userId, required String to, required String subject, required String body}) async {
    final now = ctx.now().toUtc();
    await ctx.db.query('''
      INSERT INTO demo_inbox (id, user_id, to_address, subject, body, created_at)
      VALUES (@id, @user, @to, @subject, @body, @now)''',
        {'id': SessionService.randomToken(12), 'user': userId, 'to': to, 'subject': subject, 'body': body, 'now': now});
    // Só o aviso: o código nunca vai para o log (SC-008).
    ctx.log('${now.toIso8601String()} e-mail de demonstração na caixa (GET /v1/demo/inbox): "$subject"');
  }
}

/// Esqueleto do envio real: ligar um servidor SMTP aqui (ver `docs/SIMULACOES.md`).
class SmtpMailer implements Mailer {
  SmtpMailer(this.ctx);
  final AppContext ctx;

  @override
  Future<void> send({required String userId, required String to, required String subject, required String body}) async {
    ctx.log('${ctx.now().toUtc().toIso8601String()} MAILER=smtp: envio real ainda não configurado');
  }
}

Mailer mailerFor(AppContext ctx) => ctx.config.mailer == 'smtp' ? SmtpMailer(ctx) : DemoInboxMailer(ctx);
