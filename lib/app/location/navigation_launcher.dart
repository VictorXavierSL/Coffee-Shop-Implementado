import 'package:url_launcher/url_launcher.dart';

/// "Abrir no app de navegação" (028 FR-005), por interface para os testes.
abstract interface class NavigationLauncher {
  /// `false` quando nenhum app abriu o destino.
  Future<bool> open(double lat, double lng);
}

class UrlNavigationLauncher implements NavigationLauncher {
  const UrlNavigationLauncher();

  @override
  Future<bool> open(double lat, double lng) async {
    // Link universal do Google Maps: abre o app no celular e o site no navegador.
    final uri = Uri.https('www.google.com', '/maps/dir/', {'api': '1', 'destination': '$lat,$lng', 'travelmode': 'driving'});
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on Exception {
      return false;
    }
  }
}
