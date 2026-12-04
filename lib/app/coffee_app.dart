import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../scenes/launch/launch_factory.dart';
import 'app_dependencies.dart';
import 'app_navigator.dart';
import 'inter_screens/forced_inter_screen_host.dart';
import 'notifications/notification_banner_host.dart';
import 'notifications/notification_destinations.dart';
import 'notifications/screen_tracker.dart';
import 'sound/transition_sound_observer.dart';

class CoffeeApp extends StatefulWidget {
  const CoffeeApp({super.key});

  @override
  State<CoffeeApp> createState() => _CoffeeAppState();
}

class _CoffeeAppState extends State<CoffeeApp> {
  // 020: em segundo plano o contador não é buscado; na volta, busca na hora.
  late final AppLifecycleListener _lifecycle = AppLifecycleListener(
    onResume: AppDependencies.instance.notificationPoller.resume,
    onHide: AppDependencies.instance.notificationPoller.pause,
  );

  @override
  void initState() {
    super.initState();
    _lifecycle;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  /// Toque no aviso curto: marca como lida e abre o assunto.
  static void _open(AppNotification n) {
    final deps = AppDependencies.instance;
    deps.notificationRepository.markRead(n.id).then((_) => deps.notificationPoller.poll(), onError: (Object _) {});
    NotificationDestinations.open(n);
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppDependencies.instance;
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: deps.themeController,
      builder: (context, mode, _) => MaterialApp(
        title: 'Coffee Shop',
        debugShowCheckedModeBanner: false,
        navigatorKey: AppNavigator.navigatorKey,
        navigatorObservers: [ScreenTracker.instance, TransitionSoundObserver()], // 013
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: mode,
        builder: (context, child) => ForcedInterScreenHost(
          codes: deps.notificationPoller.interScreens,
          child: NotificationBannerHost(
            notifications: deps.notificationPoller.fresh,
            onOpen: _open,
            child: child ?? const SizedBox.shrink(),
          ),
        ),
        home: LaunchFactory.make(),
      ),
    );
  }
}
