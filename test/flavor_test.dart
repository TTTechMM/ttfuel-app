import 'package:flutter_test/flutter_test.dart';
import 'package:ttfuel_app/flavor.dart';

void main() {
  group('API base URL', () {
    test('dev talks to the API on the host Mac, as the emulator sees it', () {
      expect(apiBaseUrlFor('dev'), 'http://10.0.2.2:3000/api/v1');
    });

    test('dev can point at the Mac on the LAN for a physical phone', () {
      expect(
        apiBaseUrlFor('dev', override: 'http://192.168.1.20:3000/api/v1'),
        'http://192.168.1.20:3000/api/v1',
      );
    });

    test('prod ignores an override: its URL is set in lib/flavor.dart', () {
      expect(
        apiBaseUrlFor('prod', override: 'http://192.168.1.20:3000/api/v1'),
        apiBaseUrlFor('prod'),
      );
    });

    test('prod uses HTTPS', () {
      expect(Uri.parse(apiBaseUrlFor('prod')).scheme, 'https');
    });

    test('a build without a flavor (tests, plain flutter run) is dev', () {
      expect(apiBaseUrlFor(null), apiBaseUrlFor('dev'));
    });
  });
}
