import 'package:core/core.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'legal_document_coordinator.dart';
import 'legal_document_server.dart';
import 'legal_document_view.dart';
import 'legal_document_view_model.dart';

abstract final class LegalDocumentFactory {
  static Widget make(LegalType type) => LegalDocumentView(
        viewModel: LegalDocumentViewModel(
          type: type,
          server: DefaultLegalDocumentServer(legalRepository: AppDependencies.instance.legalRepository),
          coordinator: DefaultLegalDocumentCoordinator(),
        ),
      );
}
