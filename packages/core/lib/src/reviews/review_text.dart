import 'package:characters/characters.dart';

/// Texto do comentário da avaliação (019). O limite que vale é o do servidor; no app isto só
/// ajuda (contador "N/250" e corte). Conta caracteres como o cliente vê (graphemes): um emoji
/// composto conta 1.
abstract final class ReviewText {
  static const max = 250;

  // As mesmas regras do `TextRules.reviewComment` do servidor (research R4). U+200C e U+200D
  // ficam: o ZWJ une os emojis compostos.
  static final _control = RegExp(r'[\x00-\x09\x0B-\x1F\x7F-\x9F]');
  static final _invisible =
      RegExp(r'[\u{200B}\u{200E}\u{200F}\u{2060}\u{FEFF}\u{202A}-\u{202E}\u{2066}-\u{2069}]', unicode: true);
  static final _manyBreaks = RegExp(r'\n[ \t]*(\n[ \t]*){3,}');

  /// Quantos caracteres o cliente vê.
  static int count(String text) => text.characters.length;

  /// Corta em [limit] caracteres sem partir um emoji.
  static String clip(String text, [int limit = max]) {
    final chars = text.characters;
    return chars.length <= limit ? text : chars.take(limit).toString();
  }

  /// Limpeza do servidor: sem controle (menos `\n`) nem invisíveis, no máximo 3 quebras
  /// seguidas, sem espaços nas pontas; vazio → `null`.
  static String? clean(String? text) {
    if (text == null) return null;
    var s = text.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    s = s.replaceAll(_control, '').replaceAll(_invisible, '');
    s = s.replaceAllMapped(_manyBreaks, (_) => '\n\n\n').trim();
    return s.isEmpty ? null : s;
  }
}
