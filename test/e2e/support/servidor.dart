import 'package:core/core.dart';

/// 009 T007: o servidor de teste que a esteira subiu, e um "aparelho" que fala com ele.
///
/// A esteira passa a URL e a chave de reset da rodada por `--dart-define`:
/// `ESTEIRA_API_URL` (ex.: http://127.0.0.1:50585/v1) e `ESTEIRA_RESET_KEY`.
class Servidor {
  Servidor._();

  static const url = String.fromEnvironment('ESTEIRA_API_URL');
  static const _chave = String.fromEnvironment('ESTEIRA_RESET_KEY');

  static bool get disponivel => url.isNotEmpty;

  /// FR-003: restaura os dados de demonstração antes de cada fluxo.
  static Future<void> resetar() async {
    final api = HttpApiClient(url);
    final r = await api.send(const ApiRequest(method: HttpMethod.post, path: '/demo/reset', headers: {'X-Demo-Key': _chave}));
    if (r.statusCode != 204) {
      throw StateError('O reset da esteira falhou (${r.statusCode}). A chave da rodada chegou ao teste?');
    }
  }
}

/// Senha das contas de demonstração do seed (ana, davi, admin, entregador...).
const senhaDemo = '123456';

/// Um celular com o app: sessão em memória, cofre do aparelho e os repositórios reais, falando com
/// o servidor de teste por HTTP. "Fechar o app" = [abrir] de novo (sessão nova, mesmo cofre).
class Aparelho {
  Aparelho({ApiClient? rede}) : _rede = rede ?? HttpApiClient(Servidor.url) {
    abrir();
  }

  final ApiClient _rede;
  final vault = MemoryRememberVault();
  late InMemorySessionStore session;
  late ApiClient api;

  late AuthRepository auth;
  late LegalRepository legal;
  late AddressRepository address;
  late CatalogRepository catalog;
  late FavoritesRepository favorites;
  late OrderRepository orders;
  late MapRepository map;
  late CartRepository cart;
  late CardRepository cards;
  late CouponRepository coupons;
  late HealthRepository health;
  late DocumentRepository documents;
  late ReviewRepository reviews;
  late NotificationRepository notifications;
  late ProfileRepository profile;
  late PrivacyRepository privacy;
  late AdminRepository admin;
  late AdminOperationRepository adminOperation;
  late AdminPeopleRepository adminPeople;
  late AdminMonitoringRepository adminMonitoring;
  late CourierRepository courier;
  late ChatRepository chat;

  /// Abre o app: sessão vazia, o mesmo cofre e o mesmo servidor.
  void abrir() {
    session = InMemorySessionStore();
    api = AuthorizedApiClient(inner: _rede, sessionStore: session);
    auth = AuthRepository(api: api, sessionStore: session, vault: vault);
    legal = LegalRepository(api: api, sessionStore: session);
    address = AddressRepository(api: api, sessionStore: session);
    catalog = CatalogRepository(api: api);
    favorites = FavoritesRepository(api: api);
    orders = OrderRepository(api: api);
    map = MapRepository(api: api);
    cart = CartRepository(api: api);
    cards = CardRepository(api: api);
    coupons = CouponRepository(api: api);
    health = HealthRepository(api: api);
    documents = DocumentRepository(api: api);
    reviews = ReviewRepository(api: api);
    notifications = NotificationRepository(api: api);
    profile = ProfileRepository(api: api);
    privacy = PrivacyRepository(api: api);
    admin = AdminRepository(api: api);
    adminOperation = AdminOperationRepository(api: api);
    adminPeople = AdminPeopleRepository(api: api);
    adminMonitoring = AdminMonitoringRepository(api: api);
    courier = CourierRepository(api: api);
    chat = ChatRepository(api: api);
  }

  /// Entra com uma conta do seed (cliente, ADM ou entregador).
  Future<Session> entrar(String identificador, [String senha = senhaDemo]) =>
      auth.login(identifier: identificador, password: senha);
}
