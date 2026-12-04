/// Texto seguro para o XML e o PDF (018 R6): tira caracteres de controle e invisíveis e, no XML,
/// escapa `& < > " '`. O servidor nunca lê XML de fora (sem DTD, sem entidades).
abstract final class XmlText {
  /// Controle (menos tab, quebra de linha e retorno), largura zero, direção do texto e BOM.
  static bool hidden(int r) =>
      r <= 0x08 ||
      r == 0x0B ||
      r == 0x0C ||
      (r >= 0x0E && r <= 0x1F) ||
      (r >= 0x7F && r <= 0x9F) ||
      (r >= 0x200B && r <= 0x200F) ||
      (r >= 0x2028 && r <= 0x202E) ||
      (r >= 0x2060 && r <= 0x2064) ||
      r == 0xFEFF;

  /// Sem controle nem invisíveis; quebras de linha e tabulação viram espaço.
  static String clean(String? s) => String.fromCharCodes((s ?? '').runes.where((r) => !hidden(r)))
      .replaceAll(RegExp(r'[\r\n\t]+'), ' ')
      .trim();

  static String escape(String? s) => clean(s)
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&apos;');
}
