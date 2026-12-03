import 'package:core/core.dart';
import 'package:design_system/design_system.dart';

import 'api_config.dart';

/// Composition Root (Singleton): o ÚNICO lugar que cria as dependências
/// compartilhadas. As Factories das cenas pegam daqui o que precisam e
/// injetam nos Servers e ViewModels.
///
/// O servidor de demonstração (spec 002) é o padrão; o simulador em memória só entra com
/// `--dart-define=USE_MOCK_API=true` (ver [ApiConfig]).
class AppDependencies {
  AppDependencies._();

  static final AppDependencies instance = AppDependencies._();

  final ThemeController themeController = ThemeController();
  final SessionStore sessionStore = InMemorySessionStore();
  final CartStore cartStore = CartStore();
  final FavoritesStore favoritesStore = FavoritesStore();

  late final ApiClient apiClient = AuthorizedApiClient(
    inner: ApiConfig.useMock ? MockApiClient(demoMode: true) : HttpApiClient(ApiConfig.baseUrl),
    sessionStore: sessionStore,
  );

  late final AuthRepository authRepository =
      AuthRepository(api: apiClient, sessionStore: sessionStore);
  late final CatalogRepository catalogRepository = CatalogRepository(api: apiClient);
  late final OrderRepository orderRepository = OrderRepository(api: apiClient);
  late final HealthRepository healthRepository = HealthRepository(api: apiClient);
}
