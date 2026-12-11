import 'package:customer_app/core/config/app_config.dart';
import 'package:customer_app/core/constants/api_endpoints.dart';
import 'package:customer_app/core/network/dio_client.dart';
import 'package:customer_app/core/storage/token_store.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

/// An in-memory keystore, so the client can be built without a platform
/// channel behind `flutter_secure_storage`.
class _MemoryStorage extends FlutterSecureStorage {
  const _MemoryStorage();

  @override
  Future<String?> read({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => null;
}

void main() {
  group('API base URL', () {
    test('is the configured development server, with the /api/v1 prefix', () {
      expect(AppConfig.apiBaseUrl, 'http://192.168.0.88:5000/api/v1');
    });

    test('the origin drops the prefix, for sockets and media', () {
      expect(AppConfig.apiOrigin, 'http://192.168.0.88:5000');
      expect(AppConfig.socketUrl, 'http://192.168.0.88:5000');
    });

    test('a stored media path is rehosted onto the configured origin', () {
      expect(
        AppConfig.resolveMediaUrl('/uploads/vehicles/ab12.jpg'),
        'http://192.168.0.88:5000/uploads/vehicles/ab12.jpg',
      );
      // A URL written by an admin working at localhost still has to load here.
      expect(
        AppConfig.resolveMediaUrl('http://localhost:5000/uploads/a.jpg'),
        'http://192.168.0.88:5000/uploads/a.jpg',
      );
    });

    test('every request resolves against the configured base URL', () {
      final client = DioClient(
        tokenStore: TokenStore(storage: const _MemoryStorage()),
        onSessionExpired: () async {},
      );
      expect(client.dio.options.baseUrl, 'http://192.168.0.88:5000/api/v1');

      final resolved = Uri.parse(client.dio.options.baseUrl + ApiEndpoints.login)
          .toString();
      expect(resolved, 'http://192.168.0.88:5000/api/v1/auth/login');
    });
  });

  group('debug logging', () {
    late List<String> lines;
    late DebugPrintCallback original;

    setUp(() {
      lines = [];
      original = debugPrint;
      debugPrint = (message, {wrapWidth}) {
        if (message != null) lines.add(message);
      };
    });

    tearDown(() => debugPrint = original);

    /// Builds a client whose adapter answers without touching the network.
    DioClient clientReturning(int status, {String path = '/auth/login'}) {
      final client = DioClient(
        tokenStore: TokenStore(storage: const _MemoryStorage()),
        onSessionExpired: () async {},
      );
      client.dio.httpClientAdapter = _StubAdapter(status);
      return client;
    }

    test('logs the complete URL, the method and the status code', () async {
      final client = clientReturning(200);

      await client.dio.post<dynamic>(
        ApiEndpoints.login,
        data: {'identifier': '9000000000', 'password': 'secret'},
      );

      final request = lines.firstWhere((line) => line.contains('-->'));
      final response = lines.firstWhere((line) => line.contains('<--'));

      // The complete URL, not the relative path.
      expect(request, contains('http://192.168.0.88:5000/api/v1/auth/login'));
      expect(request, contains('POST'));
      // The password must never reach the log.
      expect(request, isNot(contains('secret')));
      expect(request, contains('***'));

      expect(response, contains('200'));
      expect(response, contains('POST'));
      expect(response, contains('http://192.168.0.88:5000/api/v1/auth/login'));
    });

    test('logs the status code of a failed call', () async {
      final client = clientReturning(401);

      await expectLater(
        client.dio.post<dynamic>(ApiEndpoints.login, data: const {}),
        throwsA(isA<DioException>()),
      );

      final error = lines.firstWhere((line) => line.contains('ERROR'));
      expect(error, contains('401'));
      expect(error, contains('http://192.168.0.88:5000/api/v1/auth/login'));
    });

    test('a GET logs the URL with no trailing separator', () async {
      final client = clientReturning(200);
      await client.dio.get<dynamic>(ApiEndpoints.vehicles);

      final request = lines.firstWhere((line) => line.contains('-->'));
      expect(request, endsWith('/api/v1/vehicles'));
    });
  });
}

/// Answers every request with a fixed status and an empty JSON body.
class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.status);

  final int status;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return ResponseBody.fromString(
      '{}',
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }
}
