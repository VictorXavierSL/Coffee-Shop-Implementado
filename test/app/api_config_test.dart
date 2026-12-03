import 'package:coffee_shop/app/api_config.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('web: mesmo host da página, porta 8080', () {
    expect(ApiConfig.defaultBaseUrl(web: true, page: Uri.parse('http://192.168.0.10:5000/#/')),
        'http://192.168.0.10:8080/v1');
  });

  test('emulador Android usa 10.0.2.2; demais, localhost', () {
    expect(ApiConfig.defaultBaseUrl(web: false, platform: TargetPlatform.android), 'http://10.0.2.2:8080/v1');
    expect(ApiConfig.defaultBaseUrl(web: false, platform: TargetPlatform.windows), 'http://localhost:8080/v1');
  });
}
