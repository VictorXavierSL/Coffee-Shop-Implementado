import 'dart:js_interop';

@JS('localStorage.getItem')
external JSString? _getItem(JSString key);

@JS('localStorage.setItem')
external void _setItem(JSString key, JSString value);

/// Na web, `localStorage` (não é dado sensível; sem pacote, 012 R6).
String? readLocal(String key) {
  try {
    return _getItem(key.toJS)?.toDart;
  } catch (_) {
    return null;
  }
}

void writeLocal(String key, String value) {
  try {
    _setItem(key.toJS, value.toJS);
  } catch (_) {}
}
