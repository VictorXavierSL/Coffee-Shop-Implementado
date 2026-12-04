import 'dart:io';

import 'package:coffee_server/server.dart';
import 'package:shelf/shelf_io.dart' as io;

/// Sobe o servidor: lê a configuração, conecta, migra, aplica o seed (se vazio) e escuta.
/// Rode dentro de `server/`: `dart run bin/server.dart`.
Future<void> main() async {
  final Config config;
  try {
    config = Config.fromEnvironment();
  } on ConfigException catch (e) {
    stderr.writeln(e);
    exit(1);
  }
  final ctx = createContext(config);
  try {
    await ctx.db.connect();
  } on DatabaseUnavailable {
    stderr.writeln(ctx.db.unavailableMessage);
    await ctx.db.close();
    exit(1);
  }
  final applied = await ctx.db.migrate();
  if (applied.isNotEmpty) print('Migrações aplicadas: ${applied.join(', ')}');
  if (await SeedBase(ctx.db, ctx.hasher).seedIfEmpty()) print('Seed base aplicado.');
  if (await SeedBase(ctx.db, ctx.hasher).upgradeIfOutdated()) {
    print('Base de uma onda anterior: restaurada ao seed atual.');
  }
  // Contas de demonstração (senha 123456; Bia e Caio entram pelo Google/Apple simulado).
  print('Contas de demonstração: ana (cliente), bia (Google), caio (Apple), davi (sem endereço), '
      'admin (ADM, só com senha), entregador (entregador, só com senha), cliente_analise (em análise), cliente_bloqueado (bloqueado).');
  await ctx.db.cleanup(ctx.now());

  // 015: liquida e expira o Pix a cada segundo (research R3).
  final pixSettler = PixSettler(ctx)..start();
  final deliverySweeper = DeliverySweeper(ctx)..start(); // 016: prazos da entrega
  final cancellationSettler = CancellationSettler(ctx)..start(); // 017: banco simulado do cancelamento
  final invoiceRetrier = InvoiceRetrier(ctx)..start(); // 018: notas pendentes e as que faltam
  final status = StatusRoutes(ctx)..start(); // 027: saúde dos serviços a cada 30 s
  final server = await io.serve(buildHandler(ctx, status: status), InternetAddress.anyIPv4, config.port);
  print('Coffee Shop API ${Config.contractVersion} em http://0.0.0.0:${server.port}/v1'
      '${config.demoMode ? ' (modo de demonstração ligado)' : ''}');

  // Ctrl+C: fecha o servidor e o pool.
  ProcessSignal.sigint.watch().first.then((_) async {
    pixSettler.stop();
    deliverySweeper.stop();
    cancellationSettler.stop();
    invoiceRetrier.stop();
    await server.close();
    await ctx.db.close();
    exit(0);
  });
}
