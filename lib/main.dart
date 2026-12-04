import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import 'app/app_dependencies.dart';
import 'app/coffee_app.dart';
import 'app/inter_screens/inter_screen_controller.dart';
import 'app/session_expired.dart';
import 'app/sound/app_sounds_factory.dart' if (dart.library.js_interop) 'app/sound/web_audio_sounds.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Tela sem internet: consulta o `GET /health` do servidor para saber quando a rede voltou.
  InterScreenEnvironment.probe = AppDependencies.instance.healthRepository.check;
  // Sessão expirada com conta lembrada → senha por cima; termos novos → aceite por cima (onda 2).
  installSessionHooks();
  // 012: sons (os testes não passam por aqui e ficam mudos, com o NoSounds do Design System).
  final preference = AppDependencies.instance.soundPreference;
  await preference.load();
  // Celular: audioplayers. Web: Web Audio, liberado no primeiro toque (o iPhone bloqueia o resto).
  AppSounds.instance = await createAppSounds(preference);
  runApp(const CoffeeApp());
}
