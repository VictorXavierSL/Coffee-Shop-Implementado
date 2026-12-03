import 'package:core/core.dart';

abstract interface class LegalDocumentServer {
  /// `GET /legal/{type}` (público).
  Future<LegalDocument> load(LegalType type);
}

class DefaultLegalDocumentServer implements LegalDocumentServer {
  DefaultLegalDocumentServer({required LegalRepository legalRepository}) : _legal = legalRepository;
  final LegalRepository _legal;

  @override
  Future<LegalDocument> load(LegalType type) => _legal.document(type);
}
