import 'package:http/http.dart' as http;

/// Fora da web: cliente comum.
http.Client createPlatformClient() => http.Client();
