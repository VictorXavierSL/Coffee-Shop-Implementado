import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/app_dependencies.dart';
import '../../app/app_navigator.dart';
import 'package:core/core.dart';

import '../account_deletion/account_deletion_factory.dart';
import '../data_export/data_export_factory.dart';
import '../legal_document/legal_document_factory.dart';
import '../my_cards/my_cards_factory.dart';
import '../my_coupons/my_coupons_factory.dart';
import 'profile_coordinator.dart';
import 'profile_server.dart';
import 'profile_view.dart';
import 'profile_view_model.dart';

abstract final class ProfileFactory {
  static Widget make() {
    final deps = AppDependencies.instance;
    return SoundZone(
        local: SoundLocal.perfil,
        child: ProfileView(
          viewModel: ProfileViewModel(
            server: DefaultProfileServer(auth: deps.authRepository, profile: deps.profileRepository),
            coordinator: DefaultProfileCoordinator(),
            theme: deps.themeController,
            sounds: deps.soundPreference, // 012: "Sons do app"
            accountShortcuts: [
              (
                icon: Icons.credit_card_rounded,
                label: 'Meus cartões',
                onTap: () => AppNavigator.push<void>(MyCardsFactory.make()),
              ), // 011-B
              (
                icon: Icons.local_offer_outlined,
                label: 'Meus cupons',
                onTap: () => AppNavigator.push<void>(MyCouponsFactory.make()),
              ), // 022-B
            ],
            privacyShortcuts: [
              // 021-B
              (
                icon: Icons.description_outlined,
                label: 'Termos de Uso',
                onTap: () => AppNavigator.push<void>(LegalDocumentFactory.make(LegalType.terms))
              ),
              (
                icon: Icons.privacy_tip_outlined,
                label: 'Política de Privacidade',
                onTap: () => AppNavigator.push<void>(LegalDocumentFactory.make(LegalType.privacy))
              ),
              (
                icon: Icons.favorite_outline_rounded,
                label: 'Créditos',
                onTap: () => AppNavigator.push<void>(LegalDocumentFactory.make(LegalType.credits))
              ),
              (
                icon: Icons.download_rounded,
                label: 'Baixar meus dados',
                onTap: () => AppNavigator.push<void>(DataExportFactory.make())
              ),
              (
                icon: Icons.person_remove_outlined,
                label: 'Excluir conta',
                onTap: () => AppNavigator.push<void>(AccountDeletionFactory.make())
              ),
            ],
            imageFor: (url) {
              final absolute = deps.absoluteUrl(url);
              return absolute == null ? null : NetworkImage(absolute);
            },
          ),
        ));
  }
}
