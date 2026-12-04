import 'package:flutter/widgets.dart';

import 'stat_tile_view_model.dart';

abstract final class StatTileFactory {
  static StatTileViewModel make({
    required String value,
    required String label,
    required IconData icon,
    bool highlight = false,
    VoidCallback? onTap,
  }) =>
      StatTileViewModel(value: value, label: label, icon: icon, highlight: highlight, onTap: onTap);
}
