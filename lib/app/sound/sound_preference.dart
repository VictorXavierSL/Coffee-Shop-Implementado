import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'preference_store_stub.dart' if (dart.library.js_interop) 'preference_store_web.dart' as web;

/// "Sons do app" (012 FR-007): ligada por padrão, guardada no aparelho (cofre do sistema no celular,
/// `localStorage` na web; constitution 2.3.0).
class SoundPreference extends ValueNotifier<bool> {
  SoundPreference({FlutterSecureStorage? storage, bool persist = true})
      : _storage = storage,
        _persist = persist,
        super(true);

  static const key = 'coffee.sounds_on';
  final FlutterSecureStorage? _storage;
  final bool _persist;

  Future<void> load() async {
    if (!_persist) return;
    try {
      final raw = kIsWeb ? web.readLocal(key) : await (_storage ?? const FlutterSecureStorage()).read(key: key);
      if (raw != null) super.value = raw != 'false';
    } catch (_) {
      // Sem cofre (teste, aparelho sem suporte): fica ligado.
    }
  }

  /// Mudar o valor grava no aparelho (o perfil só inverte o valor).
  @override
  set value(bool on) {
    if (on == super.value) return;
    super.value = on;
    _save(on);
  }

  Future<void> set(bool on) async => value = on;

  Future<void> _save(bool on) async {
    if (!_persist) return;
    try {
      if (kIsWeb) {
        web.writeLocal(key, '$on');
      } else {
        await (_storage ?? const FlutterSecureStorage()).write(key: key, value: '$on');
      }
    } catch (_) {}
  }
}
