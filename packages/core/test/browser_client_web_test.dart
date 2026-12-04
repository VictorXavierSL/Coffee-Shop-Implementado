@TestOn('browser')
library;

import 'package:core/src/api/browser_client_web.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/browser_client.dart';

/// 005 T017: na web o cliente envia o cookie `cs_remember` (`withCredentials`).
/// Roda com `flutter test --platform chrome test/browser_client_web_test.dart`.
void main() {
  test('cliente da web com withCredentials ligado', () {
    final client = createPlatformClient();
    expect(client, isA<BrowserClient>());
    expect((client as BrowserClient).withCredentials, isTrue);
  });
}
