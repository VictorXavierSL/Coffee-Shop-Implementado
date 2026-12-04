import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'admin_chats_coordinator.dart';
import 'admin_chats_server.dart';
import 'admin_chats_view.dart';
import 'admin_chats_view_model.dart';

abstract final class AdminChatsFactory {
  static Widget make() => SoundZone(
      local: SoundLocal.adm,
      child: AdminChatsView(
        viewModel: AdminChatsViewModel(
          server: DefaultAdminChatsServer(chat: AppDependencies.instance.chatRepository),
          coordinator: DefaultAdminChatsCoordinator(),
        ),
      ));
}
