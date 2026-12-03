import 'package:core/core.dart';
import 'package:image_picker/image_picker.dart';

/// Foto escolhida (bytes + tipo pelos bytes mágicos).
class PickedPhoto {
  const PickedPhoto(this.bytes, this.contentType);
  final List<int> bytes;
  final String contentType;
}

abstract interface class RegisterServer {
  /// `GET /legal` — versões que a pessoa está aceitando.
  Future<LegalVersions> currentVersions();

  /// `POST /auth/register`.
  Future<AuthResult> register({
    required String name,
    required String username,
    required String email,
    required String password,
    required LegalVersions acceptedTerms,
  });

  /// `PUT /me/avatar` (depois do cadastro, já com a sessão).
  Future<User> uploadAvatar(PickedPhoto photo);

  /// Galeria ou câmera (`image_picker`, até 1024 px, qualidade 85). `null` = cancelou ou não é
  /// JPG/PNG.
  Future<PickedPhoto?> pickPhoto({required bool camera});
}

class DefaultRegisterServer implements RegisterServer {
  DefaultRegisterServer({required AuthRepository authRepository, required LegalRepository legalRepository, ImagePicker? picker})
      : _auth = authRepository,
        _legal = legalRepository,
        _picker = picker ?? ImagePicker();

  final AuthRepository _auth;
  final LegalRepository _legal;
  final ImagePicker _picker;

  @override
  Future<LegalVersions> currentVersions() => _legal.versions();

  @override
  Future<AuthResult> register({
    required String name,
    required String username,
    required String email,
    required String password,
    required LegalVersions acceptedTerms,
  }) =>
      _auth.register(name: name, username: username, email: email, password: password, acceptedTerms: acceptedTerms);

  @override
  Future<User> uploadAvatar(PickedPhoto photo) => _auth.uploadAvatar(photo.bytes, contentType: photo.contentType);

  @override
  Future<PickedPhoto?> pickPhoto({required bool camera}) async {
    final file = await _picker.pickImage(
      source: camera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    final type = sniffImage(bytes);
    return type == null ? null : PickedPhoto(bytes, type);
  }
}

/// JPEG `FF D8 FF` ou PNG `89 50 4E 47` — o servidor confere de novo.
String? sniffImage(List<int> b) {
  if (b.length >= 3 && b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF) return 'image/jpeg';
  if (b.length >= 4 && b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4E && b[3] == 0x47) return 'image/png';
  return null;
}
