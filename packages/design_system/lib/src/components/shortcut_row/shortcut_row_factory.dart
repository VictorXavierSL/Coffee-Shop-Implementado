import 'package:flutter/widgets.dart';

import 'shortcut_row_view_model.dart';

abstract final class ShortcutRowFactory {
  static ShortcutRowViewModel make({
    required IconData icon,
    required String label,
    String? trailing,
    bool destructive = false,
    VoidCallback? onTap,
  }) =>
      ShortcutRowViewModel(
        icon: icon,
        label: label,
        trailing: trailing,
        destructive: destructive,
        showChevron: !destructive,
        onTap: onTap,
      );
}
