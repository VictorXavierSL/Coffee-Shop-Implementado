import 'package:flutter/widgets.dart';

import '../avatar/avatar_factory.dart';
import 'profile_mug_view_model.dart';

abstract final class ProfileMugFactory {
  static ProfileMugViewModel make({required String name, ImageProvider? image, double size = 180, VoidCallback? onTap}) =>
      ProfileMugViewModel(
        initials: AvatarFactory.initialsOf(name),
        semanticLabel: 'Foto de $name na caneca',
        image: image,
        size: size,
        onTap: onTap,
      );
}
