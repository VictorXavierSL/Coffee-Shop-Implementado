import 'package:core/core.dart';
import 'package:image_picker/image_picker.dart';

import '../register/register_server.dart' show PickedPhoto, sniffImage;

abstract interface class AdminProductFormServer {
  /// Produto ([id] nulo = novo), categorias, adicionais e grãos.
  Future<(AdminProduct?, List<AdminCategory>, List<AdminExtra>, List<Bean>)> load(String? id);
  Future<AdminProduct> create(Json body);
  Future<AdminProduct> update(String id, Json body);

  /// `DELETE`: só produto nunca vendido (`409 product_sold`).
  Future<void> delete(String id);
  Future<String> uploadImage(String id, PickedPhoto photo);
  Future<PickedPhoto?> pickPhoto();
}

class DefaultAdminProductFormServer implements AdminProductFormServer {
  DefaultAdminProductFormServer({required AdminOperationRepository operation, ImagePicker? picker})
      : _operation = operation,
        _picker = picker ?? ImagePicker();
  final AdminOperationRepository _operation;
  final ImagePicker _picker;

  @override
  Future<(AdminProduct?, List<AdminCategory>, List<AdminExtra>, List<Bean>)> load(String? id) async => (
        id == null ? null : await _operation.product(id),
        await _operation.categories(),
        await _operation.extras(),
        await _operation.beans(),
      );

  @override
  Future<AdminProduct> create(Json body) => _operation.createProduct(body);

  @override
  Future<AdminProduct> update(String id, Json body) => _operation.updateProduct(id, body);

  @override
  Future<void> delete(String id) => _operation.deleteProduct(id);

  @override
  Future<String> uploadImage(String id, PickedPhoto photo) => _operation.uploadImage(id, photo.bytes, contentType: photo.contentType);

  @override
  Future<PickedPhoto?> pickPhoto() async {
    final file = await _picker.pickImage(source: ImageSource.gallery, maxWidth: 1024, maxHeight: 1024, imageQuality: 85);
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    final type = sniffImage(bytes);
    return type == null ? null : PickedPhoto(bytes, type);
  }
}
