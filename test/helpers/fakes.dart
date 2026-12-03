import 'package:core/core.dart';

/// Dados de teste reutilizados pelos testes das cenas.
final testUser = User(
  id: 'u_test',
  name: 'Teste',
  email: 'teste@coffee.dev',
  memberSince: DateTime(2026, 1, 1),
  address: const Address(title: 'Casa', line: 'Quadra 104 Norte, Palmas-TO'),
);

Product testProduct({
  String id = 'p_1',
  String name = 'Caffe Mocha',
  double medium = 14.90,
  String categoryId = 'latte',
  bool isAvailable = true,
}) {
  return Product(
    id: id,
    name: name,
    subtitle: 'Deep Foam',
    description: 'Descrição',
    categoryId: categoryId,
    rating: 4.8,
    reviewCount: 10,
    isAvailable: isAvailable,
    sizes: [
      ProductSize(code: 'S', price: medium - 2),
      ProductSize(code: 'M', price: medium),
      ProductSize(code: 'L', price: medium + 3),
    ],
  );
}

const unauthorized = ApiException(statusCode: 401, code: 'unauthorized', message: 'Sessão expirada.');
const invalidCredentials =
    ApiException(statusCode: 401, code: 'invalid_credentials', message: 'E-mail ou senha incorretos.');

/// Servidor fora do ar (spec 002, US3): sem rede e erro 500.
const serverError = ApiException(statusCode: 500, code: 'internal_error', message: 'Erro inesperado. Tente novamente.');
const networkDown = ApiException.network;

/// Sem internet no aparelho (spec 004).
const noInternet = ApiException.noInternet;
