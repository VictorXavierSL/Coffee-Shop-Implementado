import 'dart:js_interop';
import 'dart:typed_data';

// Só `dart:js_interop`, sem pacote (018 T017).
// O nome JS precisa ser `Blob`: sem o @JS, o navegador procuraria uma classe `_Blob`.
@JS('Blob')
extension type _Blob._(JSObject _) implements JSObject {
  external factory _Blob(JSArray<JSAny> parts, _BlobOptions options);
}

extension type _BlobOptions._(JSObject _) implements JSObject {
  external factory _BlobOptions({String type});
}

extension type _Element._(JSObject _) implements JSObject {
  external void setAttribute(String name, String value);
  external void click();
  external void remove();
}

extension type _Body._(JSObject _) implements JSObject {
  external void append(_Element node);
}

@JS('document.createElement')
external _Element _createElement(String tag);

@JS('document.body')
external _Body? get _body;

@JS('URL.createObjectURL')
external String _createObjectUrl(_Blob blob);

@JS('URL.revokeObjectURL')
external void _revokeObjectUrl(String url);

/// Cria um `Blob`, um `<a download>` temporário e clica nele.
Future<void> download(Uint8List bytes, String contentType, String fileName) async {
  final blob = _Blob(<JSAny>[bytes.toJS].toJS, _BlobOptions(type: contentType));
  final url = _createObjectUrl(blob);
  final anchor = _createElement('a')
    ..setAttribute('href', url)
    ..setAttribute('download', fileName)
    ..setAttribute('style', 'display:none');
  _body?.append(anchor);
  anchor.click();
  anchor.remove();
  // Dá tempo ao navegador de começar o download antes de liberar o endereço.
  await Future<void>.delayed(const Duration(seconds: 1));
  _revokeObjectUrl(url);
}
