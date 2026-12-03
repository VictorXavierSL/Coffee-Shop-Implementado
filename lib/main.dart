import 'package:flutter/material.dart';

import 'app/app_dependencies.dart';
import 'app/coffee_app.dart';
import 'app/inter_screens/inter_screen_controller.dart';
import 'app/session_expired.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Tela sem internet: consulta o `GET /health` do servidor para saber quando a rede voltou.
  InterScreenEnvironment.probe = AppDependencies.instance.healthRepository.check;
  // Sessão expirada com conta lembrada → senha por cima; termos novos → aceite por cima (onda 2).
  installSessionHooks();
  runApp(const CoffeeApp());
}
