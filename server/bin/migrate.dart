import 'dart:io';

import 'package:coffee_server/server.dart';

/// Só migra (e aplica o seed se o banco estiver vazio). Rode dentro de `server/`.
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
  print(applied.isEmpty ? 'Banco já está na última versão.' : 'Migrações aplicadas: ${applied.join(', ')}');
  if (await SeedBase(ctx.db, ctx.hasher).seedIfEmpty()) print('Seed base aplicado.');
  await ctx.db.close();
}
