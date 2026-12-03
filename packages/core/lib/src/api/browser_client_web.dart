import 'package:http/browser_client.dart';
import 'package:http/http.dart' as http;

/// Web (005 R1): envia e recebe o cookie `cs_remember` do servidor (`withCredentials`). O CORS do
/// servidor só libera credenciais para as origens permitidas.
http.Client createPlatformClient() => BrowserClient()..withCredentials = true;
