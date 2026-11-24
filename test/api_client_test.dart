import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ttfuel_app/api/api_client.dart';
import 'package:ttfuel_app/api/api_failure.dart';
import 'package:ttfuel_app/session/token_store.dart';

import 'support/harness.dart';

void main() {
  late FakeApi api;
  late ApiClient client;

  setUp(() {
    api = FakeApi();
    final container = ProviderContainer(
      overrides: [
        httpAdapterProvider.overrideWithValue(api),
        tokenStoreProvider.overrideWithValue(InMemoryTokenStore()),
      ],
    );
    addTearDown(container.dispose);
    client = container.read(apiClientProvider);
  });

  test('a 400 with field errors becomes FieldErrors keyed by field', () async {
    api.on('POST', '/transactions', 400, {
      'message': 'Validation failed',
      'errors': {
        'totalLiter': ['Total liter cannot exceed 120.00 L.'],
        'literPrice': ['Required.', 'Must be at least 0.01.'],
      },
    });

    final failure = await _failureOf(client.post('/transactions', {}));

    expect(failure, isA<FieldErrors>());
    failure as FieldErrors;
    expect(failure.message, 'Validation failed');
    expect(failure.errors, {
      'totalLiter': ['Total liter cannot exceed 120.00 L.'],
      'literPrice': ['Required.', 'Must be at least 0.01.'],
    });
  });

  test('a 400 without field errors keeps its message', () async {
    api.on('DELETE', '/transactions/1', 400, {'message': 'Already deleted.'});

    final failure = await _failureOf(client.delete('/transactions/1'));

    expect(failure, isA<FieldErrors>());
    expect(failure.message, 'Already deleted.');
    expect((failure as FieldErrors).errors, isEmpty);
  });

  test('403 is Forbidden and 404 is NotFound', () async {
    api
      ..on('GET', '/company', 403, {'message': 'Forbidden'})
      ..on('GET', '/users/9', 404, {'message': 'Not found'});

    expect(await _failureOf(client.get('/company')), isA<Forbidden>());
    expect(await _failureOf(client.get('/users/9')), isA<NotFound>());
  });

  test('an unexpected status is UnknownFailure', () async {
    api.on('GET', '/stations', 500, {'message': 'Internal server error'});

    expect(await _failureOf(client.get('/stations')), isA<UnknownFailure>());
  });
}

Future<ApiFailure> _failureOf(Future<Object?> call) async {
  try {
    await call;
  } on ApiFailure catch (failure) {
    return failure;
  }
  fail('expected an ApiFailure');
}
