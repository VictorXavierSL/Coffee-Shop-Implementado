import 'dart:async';
import 'dart:js_interop';

@JS('navigator.onLine')
external bool get _onLine;

@JS('window.addEventListener')
external void _addEventListener(String type, JSFunction listener);

@JS('window.removeEventListener')
external void _removeEventListener(String type, JSFunction listener);

bool isOffline() => !_onLine;

Stream<void> onOnline() {
  late final StreamController<void> controller;
  final listener = ((JSAny _) => controller.add(null)).toJS;
  controller = StreamController<void>(
    onListen: () => _addEventListener('online', listener),
    onCancel: () => _removeEventListener('online', listener),
  );
  return controller.stream;
}
