import 'dart:io';

import 'package:coffee_server/server.dart';

/// Restaura o banco ao seed base e imprime o tempo gasto. Rode dentro de `server/`.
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
  await ctx.db.migrate();
  final took = await SeedBase(ctx.db, ctx.hasher).reset();
  await ctx.db.cleanup(ctx.now());
  print('Banco restaurado ao seed base em ${(took.inMilliseconds / 1000).toStringAsFixed(2)} s.');
  await ctx.db.close();
}
