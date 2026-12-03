import 'package:flutter/widgets.dart';

import '../../animations/state_animation_id.dart';
import 'coffee_pass_view_model.dart';

abstract final class CoffeePassFactory {
  /// Café passando das recuperações e da volta da internet (1900 ms; coberta em 950).
  static CoffeePassViewModel recovery({VoidCallback? onCovered, VoidCallback? onDone}) => CoffeePassViewModel(
        timeline: StateAnimationId.coffeePass.timeline,
        coveredMark: 'covered',
        onCovered: onCovered,
        onDone: onDone,
      );
}
