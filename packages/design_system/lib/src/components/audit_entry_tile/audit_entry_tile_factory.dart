import 'dart:convert';

import 'audit_entry_tile_view_model.dart';

abstract final class AuditEntryTileFactory {
  /// [before] e [after] chegam como JSON e viram texto de uma linha por campo, sem formatação rica.
  static AuditEntryTileViewModel make({
    required String actionLabel,
    required String adminUsername,
    required String dateLabel,
    String? targetLabel,
    Map<String, dynamic>? before,
    Map<String, dynamic>? after,
  }) =>
      AuditEntryTileViewModel(
        actionLabel: actionLabel,
        adminLabel: '@$adminUsername',
        dateLabel: dateLabel,
        targetLabel: targetLabel,
        beforeText: _text(before),
        afterText: _text(after),
      );

  static String? _text(Map<String, dynamic>? value) {
    if (value == null || value.isEmpty) return null;
    final lines = [
      for (final e in value.entries) '${e.key}: ${e.value is String ? e.value : jsonEncode(e.value)}',
    ];
    final text = lines.join('\n');
    return text.length > 600 ? '${text.substring(0, 597)}...' : text;
  }
}
