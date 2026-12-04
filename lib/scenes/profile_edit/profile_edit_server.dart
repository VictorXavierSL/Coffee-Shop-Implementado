import 'package:core/core.dart';
import 'package:image_picker/image_picker.dart';

import '../register/register_server.dart' show PickedPhoto, sniffImage;

abstract interface class ProfileEditServer {
  /// `GET /me` (depois de salvar o endereço).
  Future<User> me();

  /// `PATCH /me` — só os campos que mudaram.
  Future<User> update({String? name, String? username});

  /// `PUT /me/email` — [password] quando a conta tem senha.
  Future<User> changeEmail({required String email, String? password});

  /// `PUT /me/password` — encerra as outras sessões.
  Future<void> changePassword({String? currentPassword, required String newPassword});

  /// Rotas da foto da 005.
  Future<User> uploadAvatar(PickedPhoto photo);
  Future<User> removeAvatar();

  /// Galeria ou câmera (como no cadastro). `null` = cancelou ou não é JPG/PNG.
  Future<PickedPhoto?> pickPhoto({required bool camera});
}

class DefaultProfileEditServer implements ProfileEditServer {
  DefaultProfileEditServer({required ProfileRepository profile, required AuthRepository auth, ImagePicker? picker})
      : _profile = profile,
        _auth = auth,
        _picker = picker ?? ImagePicker();

  final ProfileRepository _profile;
  final AuthRepository _auth;
  final ImagePicker _picker;

  @override
  Future<User> me() => _auth.me();

  @override
  Future<User> update({String? name, String? username}) => _profile.update(name: name, username: username);

  @override
  Future<User> changeEmail({required String email, String? password}) =>
      _profile.changeEmail(email: email, password: password);

  @override
  Future<void> changePassword({String? currentPassword, required String newPassword}) =>
      _profile.changePassword(currentPassword: currentPassword, newPassword: newPassword);

  @override
  Future<User> uploadAvatar(PickedPhoto photo) => _auth.uploadAvatar(photo.bytes, contentType: photo.contentType);

  @override
  Future<User> removeAvatar() => _auth.removeAvatar();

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
