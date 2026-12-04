import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'admin_chats_coordinator.dart';
import 'admin_chats_server.dart';
import 'admin_chats_view.dart';
import 'admin_chats_view_model.dart';

abstract final class AdminChatsFactory {
  static Widget make() => AdminChatsView(
        viewModel: AdminChatsViewModel(
          server: DefaultAdminChatsServer(chat: AppDependencies.instance.chatRepository),
          coordinator: DefaultAdminChatsCoordinator(),
        ),
      );
}
