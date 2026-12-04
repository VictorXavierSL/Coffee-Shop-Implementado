import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';

import 'api_config.dart';
import 'file_saver.dart';
import 'location/location_source.dart';
import 'location/navigation_launcher.dart';
import 'notifications/notification_poller.dart';
import 'pending_marks.dart';
import 'sound/sound_preference.dart';
import 'recommendation_lottery.dart';
import 'secure_search_history.dart';
import 'secure_storage_vault.dart';

/// Composition Root (Singleton): o ÚNICO lugar que cria as dependências
/// compartilhadas. As Factories das cenas pegam daqui o que precisam e
/// injetam nos Servers e ViewModels.
///
/// O servidor de demonstração (spec 002) é o padrão; o simulador em memória só entra com
/// `--dart-define=USE_MOCK_API=true` (ver [ApiConfig]).
class AppDependencies {
  AppDependencies._();

  static final AppDependencies instance = AppDependencies._();

  /// Simulador em memória: `--dart-define=USE_MOCK_API=true` ou, nos testes de fluxo da tela
  /// inteira, ligado antes do primeiro uso.
  @visibleForTesting
  static bool simulate = ApiConfig.useMock;

  final ThemeController themeController = ThemeController();
  final SessionStore sessionStore = InMemorySessionStore();
  /// Carrinho da conta (007 D-A): espelho do servidor.
  late final CartStore cartStore = CartStore(repository: cartRepository);

  /// Conta lembrada (005 R1): cookie `HttpOnly` na web, Keystore/Keychain no celular. Com o
  /// simulador, em memória.
  late final RememberVault rememberVault = simulate
      ? MemoryRememberVault()
      : (kIsWeb ? const CookieVault() : SecureStorageVault());

  late final ApiClient apiClient = AuthorizedApiClient(
    inner: simulate ? MockApiClient(demoMode: true) : HttpApiClient(ApiConfig.baseUrl),
    sessionStore: sessionStore,
  );

  late final AuthRepository authRepository =
      AuthRepository(api: apiClient, sessionStore: sessionStore, vault: rememberVault);
  late final LegalRepository legalRepository = LegalRepository(api: apiClient, sessionStore: sessionStore);
  late final AddressRepository addressRepository = AddressRepository(api: apiClient, sessionStore: sessionStore);
  late final CatalogRepository catalogRepository = CatalogRepository(api: apiClient);
  late final FavoritesRepository favoritesRepository = FavoritesRepository(api: apiClient);

  /// Favoritos da conta, gravados no servidor com atualização otimista (006 R5).
  late final FavoritesStore favoritesStore = FavoritesStore(repository: favoritesRepository);

  /// Histórico de buscas do aparelho (031 R6): cofre do sistema no celular, memória na web e no
  /// simulador.
  late final SearchHistoryStore searchHistory =
      (kIsWeb || simulate) ? MemorySearchHistory() : SecureSearchHistory();

  /// Sorteio do popup da indicação do dia (006 R7), uma vez por abertura do app.
  final RecommendationLottery recommendationLottery = RecommendationLottery();

  late final OrderRepository orderRepository = OrderRepository(api: apiClient);
  late final MapRepository mapRepository = MapRepository(api: apiClient);
  late final CartRepository cartRepository = CartRepository(api: apiClient);
  late final CardRepository cardRepository = CardRepository(api: apiClient);
  late final CouponRepository couponRepository = CouponRepository(api: apiClient);
  late final HealthRepository healthRepository = HealthRepository(api: apiClient);
  late final DocumentRepository documentRepository = DocumentRepository(api: apiClient);
  late final ReviewRepository reviewRepository = ReviewRepository(api: apiClient);
  late final NotificationRepository notificationRepository = NotificationRepository(api: apiClient);
  late final ProfileRepository profileRepository = ProfileRepository(api: apiClient); // 010
  late final PrivacyRepository privacyRepository = PrivacyRepository(api: apiClient); // 021-B
  late final AdminRepository adminRepository = AdminRepository(api: apiClient); // 024
  late final AdminOperationRepository adminOperationRepository = AdminOperationRepository(api: apiClient); // 025
  late final AdminPeopleRepository adminPeopleRepository = AdminPeopleRepository(api: apiClient); // 026
  late final AdminMonitoringRepository adminMonitoringRepository = AdminMonitoringRepository(api: apiClient); // 027
  late final CourierRepository courierRepository = CourierRepository(api: apiClient); // 028
  late final ChatRepository chatRepository = ChatRepository(api: apiClient); // 029

  /// 012: "Sons do app" (ligada por padrão; guardada no aparelho).
  late final SoundPreference soundPreference = SoundPreference(persist: !simulate);

  /// 028: fila das marcações do entregador sem internet, GPS e o app de navegação (trocáveis nos testes).
  final PendingMarks pendingMarks = PendingMarks();
  LocationSource locationSource = const GeolocatorLocationSource();
  NavigationLauncher navigationLauncher = const UrlNavigationLauncher();

  /// Contador e novas notificações (020): começa na Home, para no "Sair" e na sessão expirada.
  late final NotificationPoller notificationPoller = NotificationPoller(repository: notificationRepository);

  /// Salvar o comprovante e a nota (018): link de download na web, folha de compartilhar no celular.
  FileSaver fileSaver = platformFileSaver();

  /// Endereço base das fotos (`/v1/avatars/...` vem relativo do servidor).
  String? absoluteUrl(String? path) {
    if (path == null) return null;
    if (path.startsWith('http')) return path;
    if (simulate) return null;
    final base = Uri.parse(ApiConfig.baseUrl);
    return base.replace(path: path).toString();
  }
}
