import 'package:flutter/widgets.dart';

import '../notification_tile/notification_tile_factory.dart';
import 'notification_banner_view_model.dart';

abstract final class NotificationBannerFactory {
  static NotificationBannerViewModel make({
    required String type,
    required String title,
    required String body,
    int extraCount = 0,
    VoidCallback? onTap,
    VoidCallback? onDismiss,
  }) =>
      NotificationBannerViewModel(
        icon: NotificationTileFactory.iconFor(type),
        title: title,
        body: body,
        extraCount: extraCount < 0 ? 0 : extraCount,
        onTap: onTap,
        onDismiss: onDismiss,
      );
}
