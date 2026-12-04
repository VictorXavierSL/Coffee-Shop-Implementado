import 'dart:typed_data';

/// Fora da web não há link de download; o app usa o `ShareFileSaver`.
Future<void> download(Uint8List bytes, String contentType, String fileName) =>
    Future.error(UnsupportedError('Download por link só na web.'));
