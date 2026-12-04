import 'package:core/core.dart';
import 'package:flutter/foundation.dart';
import 'package:share_plus/share_plus.dart';

import 'file_saver/web_download_stub.dart' if (dart.library.js_interop) 'file_saver/web_download_web.dart' as web;

/// Salva ou compartilha um arquivo baixado do servidor (018). Injetado no ViewModel, para os
/// testes usarem um falso.
abstract interface class FileSaver {
  Future<void> save(DownloadedFile file);
}

/// Celular: folha de compartilhar do sistema (salvar em Arquivos, enviar…). Exceção ao
/// princípio X (018 A-2, `share_plus`).
class ShareFileSaver implements FileSaver {
  @override
  Future<void> save(DownloadedFile file) async {
    await SharePlus.instance.share(ShareParams(
      files: [XFile.fromData(Uint8List.fromList(file.bytes), mimeType: file.contentType, name: file.fileName)],
      fileNameOverrides: [file.fileName],
    ));
  }
}

/// Web: link de download (`Blob` + `<a download>`), sem pacote.
class WebFileSaver implements FileSaver {
  @override
  Future<void> save(DownloadedFile file) async =>
      web.download(Uint8List.fromList(file.bytes), file.contentType, file.fileName);
}

/// O salvador da plataforma atual.
FileSaver platformFileSaver() => kIsWeb ? WebFileSaver() : ShareFileSaver();
