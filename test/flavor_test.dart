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

  group('the Web App', () {
    test(
      'dev talks to the API on the Mac, as a browser on the Mac sees it',
      () {
        expect(apiBaseUrlFor('dev', web: true), 'http://localhost:3000/api/v1');
        expect(apiBaseUrlFor(null, web: true), 'http://localhost:3000/api/v1');
      },
    );

    test('dev can point at the Mac on the LAN for an iPhone', () {
      expect(
        apiBaseUrlFor(
          'dev',
          web: true,
          override: 'http://192.168.1.20:3000/api/v1',
        ),
        'http://192.168.1.20:3000/api/v1',
      );
    });

    test('prod uses the prod URL and ignores an override', () {
      expect(
        apiBaseUrlFor(
          'prod',
          web: true,
          override: 'http://192.168.1.20:3000/api/v1',
        ),
        prodApiBaseUrl,
      );
    });
  });

  group('build flavor', () {
    test('Android builds use their platform flavor', () {
      expect(flavorOf(platformFlavor: 'prod'), 'prod');
      expect(flavorOf(platformFlavor: 'dev', define: 'prod'), 'dev');
    });

    test('web builds, which have no platform flavor, use FLAVOR', () {
      expect(flavorOf(define: 'prod'), 'prod');
    });

    test('a build with neither has no flavor, which counts as dev', () {
      expect(flavorOf(), isNull);
    });
  });
}
