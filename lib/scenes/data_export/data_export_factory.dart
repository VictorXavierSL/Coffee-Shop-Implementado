import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'data_export_coordinator.dart';
import 'data_export_server.dart';
import 'data_export_view.dart';
import 'data_export_view_model.dart';

abstract final class DataExportFactory {
  static Widget make() {
    final deps = AppDependencies.instance;
    return DataExportView(
      viewModel: DataExportViewModel(
        server: DefaultDataExportServer(auth: deps.authRepository, privacy: deps.privacyRepository, saver: deps.fileSaver),
        coordinator: DefaultDataExportCoordinator(),
      ),
    );
  }
}
