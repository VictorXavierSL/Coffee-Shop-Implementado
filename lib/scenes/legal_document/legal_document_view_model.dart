import 'package:core/core.dart';
import 'package:flutter/foundation.dart';

import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'legal_document_coordinator.dart';
import 'legal_document_server.dart';

/// Termos de Uso, Política de Privacidade ou Créditos (021-A US3). Texto puro, nunca HTML.
class LegalDocumentViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController {
  LegalDocumentViewModel({required this.type, required LegalDocumentServer server, required LegalDocumentCoordinator coordinator})
      : _server = server,
        _coordinator = coordinator;

  final LegalType type;
  final LegalDocumentServer _server;
  final LegalDocumentCoordinator _coordinator;

  LegalDocument? _document;
  LegalDocument? get document => _document;

  String get title => switch (type) {
        LegalType.terms => 'Termos de Uso',
        LegalType.privacy => 'Política de Privacidade',
        LegalType.credits => 'Créditos',
      };

  String? get versionLabel {
    final d = _document;
    if (d == null) return null;
    final date = d.effectiveAt.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return 'Versão ${d.version} · vigente desde ${two(date.day)}/${two(date.month)}/${date.year}';
  }

  Future<void> load() => runBlocking(InterScreenTexts.readingTerms, () => _server.load(type), (LegalDocument d) {
        _document = d;
        notifyListeners();
      });

  void close() => _coordinator.close();
}
