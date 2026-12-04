import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'admin_chat_detail_coordinator.dart';
import 'admin_chat_detail_server.dart';
import 'admin_chat_detail_view.dart';
import 'admin_chat_detail_view_model.dart';

abstract final class AdminChatDetailFactory {
  static Widget make(String orderId) => AdminChatDetailView(
        viewModel: AdminChatDetailViewModel(
          orderId: orderId,
          server: DefaultAdminChatDetailServer(chat: AppDependencies.instance.chatRepository),
          coordinator: DefaultAdminChatDetailCoordinator(),
        ),
      );
}
