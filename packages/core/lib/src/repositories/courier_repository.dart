import '../api/api_client.dart';
import '../models/courier_models.dart';
import '../models/models.dart';

/// Painel do entregador (028): disponíveis, pegar e devolver, viagem, GPS e marcações.
class CourierRepository {
  CourierRepository({required ApiClient api}) : _api = api;
  final ApiClient _api;

  Future<List<CourierAvailable>> available() async => [
        for (final i in ((await _api.get('/courier/available'))!['items'] as List).cast<Json>()) CourierAvailable.fromJson(i),
      ];

  Future<List<CourierDelivery>> deliveries() async => [
        for (final i in ((await _api.get('/courier/deliveries'))!['items'] as List).cast<Json>()) CourierDelivery.fromJson(i),
      ];

  Future<({List<CourierHistoryItem> items, String? nextCursor})> history({String? cursor}) async {
    final json = (await _api.get('/courier/history', query: {if (cursor != null) 'cursor': cursor}))!;
    return (
      items: [for (final i in (json['items'] as List).cast<Json>()) CourierHistoryItem.fromJson(i)],
      nextCursor: json['nextCursor'] as String?,
    );
  }

  /// `409 already_taken` (outro pegou) ou `409 courier_limit` (já tem 3).
  Future<CourierDelivery> take(String orderId) async =>
      CourierDelivery.fromJson((await _api.post('/courier/deliveries/$orderId/take', const {}))!);

  /// `409 trip_started` depois de iniciar a viagem.
  Future<void> giveBack(String orderId) => _api.post('/courier/deliveries/$orderId/return', const {});

  /// `409 nothing_to_start` sem entrega pega.
  Future<List<CourierDelivery>> startTrip() async => [
        for (final i in ((await _api.post('/courier/trip/start', const {}))!['items'] as List).cast<Json>())
          CourierDelivery.fromJson(i),
      ];

  /// Ponto do GPS; o servidor ignora o que estiver fora de Palmas ou impossível (`202`).
  Future<void> sendPosition(double lat, double lng, DateTime at) =>
      _api.post('/courier/position', {'lat': lat, 'lng': lng, 'at': at.toUtc().toIso8601String()});

  /// Marcação com o id gerado no aparelho e a hora real (o mesmo id não marca duas vezes).
  Future<CourierDelivery> mark(String orderId, {required String markId, required CourierMarkKind kind, required DateTime at}) async =>
      CourierDelivery.fromJson((await _api.post('/courier/deliveries/$orderId/marks', {
        'markId': markId,
        'kind': kind.apiValue,
        'at': at.toUtc().toIso8601String(),
      }))!);
}
