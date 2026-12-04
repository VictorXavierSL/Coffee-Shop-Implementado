import 'package:characters/characters.dart';

/// Resultado da limpeza de um texto livre do cliente.
class CleanText {
  const CleanText(this.value, this.problem);

  /// Texto limpo; `null` quando vazio (ou só espaços).
  final String? value;

  /// Regra violada (`type`, `length`); `null` quando aceito.
  final String? problem;
}

/// Regras de texto livre (constitution 1.5.0). O texto é guardado como texto (consultas sempre
/// parametrizadas) e o app só o mostra em `Text`; aqui só se limpa e se mede.
abstract final class TextRules {
  /// Limite do comentário da avaliação (019 FR-003), em caracteres como o cliente vê.
  static const reviewMax = 250;

  /// Limite do comentário da avaliação do pedido.
  static const orderRatingMax = 250;

  // Controle (menos \n), invisíveis de largura zero e marcas de direção (bidi). U+200C e U+200D
  // ficam: o ZWJ une os emojis compostos e o ZWNJ é usado em algumas escritas.
  static final _control = RegExp(r'[\x00-\x09\x0B-\x1F\x7F-\x9F]');
  static final _invisible = RegExp(r'[\u{200B}\u{200E}\u{200F}\u{2060}\u{FEFF}\u{202A}-\u{202E}\u{2066}-\u{2069}]', unicode: true);
  static final _manyBreaks = RegExp(r'\n[ \t]*(\n[ \t]*){3,}');

  /// Comentário da avaliação (019 research R4): tira controle e invisíveis, `\r\n` → `\n`, no
  /// máximo 3 quebras seguidas, `trim`; vazio → `null`; acima de [max] graphemes → `length`.
  static CleanText reviewComment(Object? raw, {int max = reviewMax}) {
    if (raw == null) return const CleanText(null, null);
    if (raw is! String) return const CleanText(null, 'type');
    var s = raw.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    s = s.replaceAll(_control, '').replaceAll(_invisible, '');
    s = s.replaceAllMapped(_manyBreaks, (_) => '\n\n\n');
    s = s.trim();
    if (s.isEmpty) return const CleanText(null, null);
    if (s.characters.length > max) return CleanText(s, 'length');
    return CleanText(s, null);
  }
}
