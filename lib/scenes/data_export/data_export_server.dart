import 'package:core/core.dart';

import '../../app/file_saver.dart';

abstract interface class DataExportServer {
  /// Conta com senha pede a senha; Google/Apple usa a autorização simulada.
  bool get hasPassword;

  /// `POST /me/data-export` e salva o arquivo (021-B).
  Future<void> exportAndSave({String? password});
}

class DefaultDataExportServer implements DataExportServer {
  DefaultDataExportServer({required AuthRepository auth, required PrivacyRepository privacy, required FileSaver saver})
      : _auth = auth,
        _privacy = privacy,
        _saver = saver;
  final AuthRepository _auth;
  final PrivacyRepository _privacy;
  final FileSaver _saver;

  @override
  bool get hasPassword => _auth.currentUser?.hasPassword ?? true;

  @override
  Future<void> exportAndSave({String? password}) async => _saver.save(await _privacy.export(password: password));
}
