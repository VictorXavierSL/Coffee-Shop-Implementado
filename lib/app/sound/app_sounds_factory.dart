import 'package:design_system/design_system.dart';

import 'audioplayers_sounds.dart';
import 'sound_preference.dart';

/// No celular e no computador (app instalado), os sons usam o `audioplayers`. Na web, o
/// `web_audio_sounds.dart` entra no lugar deste arquivo (import condicional em `main.dart`).
Future<AppSounds> createAppSounds(SoundPreference preference) async {
  final sounds = AudioplayersSounds(preference: preference);
  await sounds.init();
  return sounds;
}
