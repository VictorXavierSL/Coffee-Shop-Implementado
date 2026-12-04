import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:geolocator/geolocator.dart';

/// Situação da localização no aparelho (028 FR-002).
enum LocationAccess { granted, denied, deniedForever, serviceOff, simulated }

/// Um ponto do GPS com a hora em que foi lido.
typedef LocationFix = ({double lat, double lng, DateTime at});

/// Posição do entregador (028 R7/R8), por interface para os testes. No celular, o GPS real pelo
/// `geolocator`; no navegador, nada é pedido: o servidor usa a posição simulada da 008.
abstract interface class LocationSource {
  /// `true` no navegador: o painel mostra "Posição simulada".
  bool get simulated;

  /// Pede a permissão (com o texto da spec já mostrado pela tela) e diz como ficou.
  Future<LocationAccess> ensureAccess();

  /// Ponto atual; `null` sem permissão ou sem sinal.
  Future<LocationFix?> current();
}

class GeolocatorLocationSource implements LocationSource {
  const GeolocatorLocationSource();

  @override
  bool get simulated => kIsWeb;

  @override
  Future<LocationAccess> ensureAccess() async {
    if (kIsWeb) return LocationAccess.simulated;
    if (!await Geolocator.isLocationServiceEnabled()) return LocationAccess.serviceOff;
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
    return switch (permission) {
      LocationPermission.always || LocationPermission.whileInUse => LocationAccess.granted,
      LocationPermission.deniedForever => LocationAccess.deniedForever,
      _ => LocationAccess.denied,
    };
  }

  @override
  Future<LocationFix?> current() async {
    if (kIsWeb) return null;
    try {
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 8)),
      );
      return (lat: p.latitude, lng: p.longitude, at: p.timestamp.toUtc());
    } on Exception {
      return null;
    }
  }
}
