import 'package:flutter/widgets.dart';

import 'admin_menu_tile_view_model.dart';

abstract final class AdminMenuTileFactory {
  static AdminMenuTileViewModel make({
    required IconData icon,
    required String title,
    String? subtitle,
    int? count,
    VoidCallback? onTap,
  }) =>
      AdminMenuTileViewModel(
        icon: icon,
        title: title,
        subtitle: subtitle,
        badge: count == null || count <= 0 ? null : (count > 99 ? '99+' : '$count'),
        onTap: onTap,
      );
}
