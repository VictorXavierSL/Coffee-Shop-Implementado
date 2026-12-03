import 'dart:convert';

import 'package:core/core.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Histórico de buscas no celular (031 R6, decisão D-A): o mesmo `flutter_secure_storage` do
/// lembrete de conta, na chave `coffee.search_history`. Nunca vai ao servidor; o logout limpa.
class SecureSearchHistory implements SearchHistoryStore {
  SecureSearchHistory([FlutterSecureStorage? storage]) : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  static const _key = 'coffee.search_history';

  @override
  Future<List<String>> read() async {
    final raw = await _storage.read(key: _key);
    if (raw == null) return const [];
    try {
      final list = jsonDecode(raw);
      if (list is! List) return const [];
      return list.whereType<String>().take(SearchHistoryStore.maxEntries).toList();
    } on FormatException {
      return const [];
    }
  }

  @override
  Future<void> add(String term) async {
    final next = SearchHistoryStore.merge(await read(), term);
    await _storage.write(key: _key, value: jsonEncode(next));
  }

  @override
  Future<void> clear() => _storage.delete(key: _key);
}
