import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/app_navigator.dart';
import '../../app/session_expired.dart';
import '../address_form/address_form_factory.dart';

enum PhotoAction { gallery, camera, remove }

abstract interface class ProfileEditCoordinator {
  /// Volta ao perfil com o usuário atualizado.
  void close(User? user);
  Future<bool> confirmDiscard();

  /// "Galeria", "Câmera" ou "Remover foto".
  Future<PhotoAction?> choosePhoto({required bool hasPhoto});

  /// Endereço pela tela da 014 (parte 014-C). `true` = salvou.
  Future<bool> editAddress();
  void showMessage(AppMessageViewModel message);
  void sessionExpired();
}

class DefaultProfileEditCoordinator implements ProfileEditCoordinator {
  @override
  void close(User? user) => AppNavigator.pop<User>(user);

  @override
  Future<bool> confirmDiscard() => AppNavigator.confirm(
        title: 'Descartar alterações?',
        message: 'O que você mudou e não salvou vai se perder.',
        confirmLabel: 'Descartar',
        cancelLabel: 'Continuar editando',
      );

  @override
  Future<PhotoAction?> choosePhoto({required bool hasPhoto}) async {
    final context = AppNavigator.navigatorKey.currentContext;
    if (context == null) return null;
    return showModalBottomSheet<PhotoAction>(
      context: context,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Escolher da galeria'),
              onTap: () => Navigator.of(sheet).pop(PhotoAction.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Tirar com a câmera'),
              onTap: () => Navigator.of(sheet).pop(PhotoAction.camera),
            ),
            if (hasPhoto)
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded),
                title: const Text('Remover foto'),
                onTap: () => Navigator.of(sheet).pop(PhotoAction.remove),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Future<bool> editAddress() async => await AppNavigator.push<bool>(AddressFormFactory.make()) ?? false;

  @override
  void showMessage(AppMessageViewModel message) => AppNavigator.showAppMessage(message);

  @override
  void sessionExpired() => goToLoginAfterSessionExpired();
}
