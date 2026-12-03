/// Normalização do texto da busca (031 data-model, "Normalização"). A mesma regra existe no
/// servidor (`server/lib/src/catalog/search_text.dart`), testada pela mesma tabela de casos.
///
/// 1. tira caracteres de controle; 2. minúsculas; 3. troca letras acentuadas pela base;
/// 4. junta espaços repetidos e tira os das pontas.
abstract final class SearchText {
  static final _control = RegExp(r'[\x00-\x1F\x7F]');
  static final _spaces = RegExp(r'\s+');

  /// Tamanho do termo aceito pela busca (contrato 1.2.0).
  static const minLength = 2;
  static const maxLength = 50;

  static const _accents = {
    'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', //
    'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e', //
    'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i', //
    'ó': 'o', 'ò': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o', //
    'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u', //
    'ç': 'c', 'ñ': 'n',
  };

  /// Texto pronto para comparar ("  Café  LONGO " → "cafe longo").
  static String normalize(String value) {
    final lower = value.replaceAll(_control, '').toLowerCase();
    final out = StringBuffer();
    for (final rune in lower.runes) {
      final char = String.fromCharCode(rune);
      out.write(_accents[char] ?? char);
    }
    return out.toString().replaceAll(_spaces, ' ').trim();
  }

  /// Termo como o servidor o mede: sem controle e sem espaços nas pontas.
  static String clean(String value) => value.replaceAll(_control, '').trim();

  /// `true` quando o termo já pode ir ao servidor (2 a 50 caracteres depois de [clean]).
  static bool isSearchable(String value) {
    final length = clean(value).length;
    return length >= minLength && length <= maxLength;
  }
}
