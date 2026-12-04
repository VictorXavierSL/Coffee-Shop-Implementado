import 'package:core/core.dart';
import 'package:flutter/foundation.dart';

import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'legal_document_coordinator.dart';
import 'legal_document_server.dart';

enum LegalBlockKind { subtitle, item, paragraph }

/// Um pedaço do corpo: `## ` vira subtítulo, `- ` vira item, o resto é parágrafo. O texto é
/// sempre exibido como texto (`<script>` aparece como está, nunca é interpretado).
class LegalBlock {
  const LegalBlock(this.kind, this.text);
  final LegalBlockKind kind;
  final String text;

  static List<LegalBlock> parse(String body) => [
        for (final raw in body.split('\n'))
          if (raw.trim().isNotEmpty)
            if (raw.trimLeft().startsWith('## '))
              LegalBlock(LegalBlockKind.subtitle, raw.trimLeft().substring(3).trim())
            else if (raw.trimLeft().startsWith('- '))
              LegalBlock(LegalBlockKind.item, raw.trimLeft().substring(2).trim())
            else
              LegalBlock(LegalBlockKind.paragraph, raw.trim()),
      ];
}

/// Termos de Uso, Política de Privacidade ou Créditos (021-A US3). Texto puro, nunca HTML.
class LegalDocumentViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController {
  LegalDocumentViewModel({required this.type, required LegalDocumentServer server, required LegalDocumentCoordinator coordinator})
      : _server = server,
        _coordinator = coordinator;

  final LegalType type;
  final LegalDocumentServer _server;
  final LegalDocumentCoordinator _coordinator;

  LegalDocument? _document;
  List<LegalBlock> _blocks = const [];
  LegalDocument? get document => _document;
  List<LegalBlock> get blocks => _blocks;

  String get title => switch (type) {
        LegalType.terms => 'Termos de Uso',
        LegalType.privacy => 'Política de Privacidade',
        LegalType.credits => 'Créditos',
        LegalType.cancellation => 'Políticas de cancelamento e reembolso',
      };

  String? get versionLabel {
    final d = _document;
    if (d == null) return null;
    // A vigência é uma data do calendário (o servidor grava 00:00 UTC do dia): lida em UTC, para
    // um aparelho em Palmas (UTC−3) não mostrar o dia anterior.
    final date = d.effectiveAt.toUtc();
    String two(int n) => n.toString().padLeft(2, '0');
    return 'Versão ${d.version} · Vigente desde ${two(date.day)}/${two(date.month)}/${date.year}';
  }

  Future<void> load() => runBlocking(InterScreenTexts.readingTerms, () => _server.load(type), (LegalDocument d) {
        _document = d;
        _blocks = LegalBlock.parse(d.body);
        notifyListeners();
      });

  void close() => _coordinator.close();
}
