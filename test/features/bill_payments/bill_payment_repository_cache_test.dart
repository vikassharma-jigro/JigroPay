import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:jigrotech/core/cache/hive_cache_service.dart';
import 'package:jigrotech/core/errors/exceptions.dart';
import 'package:jigrotech/core/errors/failures.dart';
import 'package:jigrotech/core/errors/result.dart';
import 'package:jigrotech/core/network/api_client.dart';
import 'package:jigrotech/features/bill_payments/data/models/biller_model.dart';
import 'package:jigrotech/features/bill_payments/data/repositories/bill_payment_repository_impl.dart';

class FakeApiClient implements ApiClient {
  int getCallCount = 0;
  String? lastPath;
  Future<Response> Function(String path)? onGet;

  @override
  Future<Response> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    getCallCount++;
    lastPath = path;
    if (onGet != null) {
      return onGet!(path);
    }
    return Response(
      requestOptions: RequestOptions(path: path),
      statusCode: 200,
      data: const {'data': []},
    );
  }

  @override
  void throwIfError(Response response) {
    final statusCode = response.statusCode ?? 0;
    if (statusCode >= 400) {
      throw ServerException(
        message: 'Server error',
        statusCode: statusCode,
      );
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FailingWriteHiveCacheService implements HiveCacheService {
  FailingWriteHiveCacheService(this._delegate);
  final HiveCacheService _delegate;

  @override
  bool get isInitialized => _delegate.isInitialized;

  @override
  Future<void> initialize() => _delegate.initialize();

  @override
  Future<void> save({
    required String key,
    required dynamic data,
    required Duration ttl,
  }) async {
    // Simulate a silent cache write failure (no-op).
  }

  @override
  Map<String, dynamic>? get(String key) => _delegate.get(key);

  @override
  bool isFresh(String key) => _delegate.isFresh(key);

  @override
  Future<void> delete(String key) => _delegate.delete(key);

  @override
  Future<void> clear() => _delegate.clear();

  @override
  void setBoxForTesting(Box? box) => _delegate.setBoxForTesting(box);
}

void main() {
  late Directory tempDir;
  late Box box;
  late HiveCacheService cacheService;
  late FakeApiClient fakeApiClient;
  late BillPaymentRepositoryImpl repository;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('jigropay_hive_test_');
    Hive.init(tempDir.path);
  });

  tearDownAll(() async {
    await Hive.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  setUp(() async {
    box = await Hive.openBox('test_service_cache');
    await box.clear();
    cacheService = HiveCacheService.instance;
    cacheService.setBoxForTesting(box);
    fakeApiClient = FakeApiClient();
    repository = BillPaymentRepositoryImpl(
      apiClient: fakeApiClient,
      cacheService: cacheService,
      cacheTtl: const Duration(hours: 24),
    );
  });

  tearDown(() async {
    await box.clear();
    await box.close();
    cacheService.setBoxForTesting(null);
  });

  group('HiveCacheService', () {
    test('stores UTC timestamps and reports freshness accurately', () async {
      await cacheService.save(
        key: 'services_electricity',
        data: [
          {'opcode': 'JVVNL', 'name': 'JVVNL'},
        ],
        ttl: const Duration(hours: 1),
      );

      final entry = cacheService.get('services_electricity');
      expect(entry, isNotNull);
      expect(entry!['cachedAt'].toString(), endsWith('Z'));
      expect(entry['expiresAt'].toString(), endsWith('Z'));
      expect(cacheService.isFresh('services_electricity'), isTrue);
    });

    test('returns null / false safely when uninitialized', () async {
      cacheService.setBoxForTesting(null);
      await cacheService.save(
        key: 'k',
        data: const [],
        ttl: const Duration(hours: 1),
      );
      expect(cacheService.get('k'), isNull);
      expect(cacheService.isFresh('k'), isFalse);
      await cacheService.delete('k');
      await cacheService.clear();
    });
  });

  group('BillPaymentRepositoryImpl caching', () {
    test('Scenario B: cache miss fetches API, parses, and saves to Hive', () async {
      fakeApiClient.onGet = (path) async => Response(
        requestOptions: RequestOptions(path: path),
        statusCode: 200,
        data: {
          'data': [
            {'opcode': 'JVVNL', 'name': 'Jaipur Vidyut', 'state': 'Rajasthan'},
          ],
        },
      );

      final result = await repository.fetchBillersByType(
        serviceType: 'electricity',
      );

      expect(fakeApiClient.getCallCount, 1);
      expect(fakeApiClient.lastPath, 'ekyc/operators/electricity');
      expect(result, isA<Success<List<BillerModel>>>());
      final billers = result.dataOrNull!;
      expect(billers, hasLength(1));
      expect(billers.first.opcode, 'JVVNL');

      expect(cacheService.isFresh('services_electricity'), isTrue);
      final cached = cacheService.get('services_electricity');
      expect(cached?['data'], isA<List>());
    });

    test('Scenario A: fresh cache returns cached data without API call', () async {
      await cacheService.save(
        key: 'services_dth',
        data: [
          {'opcode': 'TATA', 'name': 'Tata Play'},
        ],
        ttl: const Duration(hours: 24),
      );

      final result = await repository.fetchBillersByType(serviceType: 'dth');

      expect(fakeApiClient.getCallCount, 0);
      expect(result, isA<Success<List<BillerModel>>>());
      expect(result.dataOrNull!.first.name, 'Tata Play');
    });

    test('Scenario C (API succeeds): expired cache fetches fresh data and updates Hive', () async {
      await box.put('services_gas', {
        'data': [
          {'opcode': 'OLD', 'name': 'Old Gas Provider'},
        ],
        'cachedAt': DateTime.now()
            .toUtc()
            .subtract(const Duration(hours: 48))
            .toIso8601String(),
        'expiresAt': DateTime.now()
            .toUtc()
            .subtract(const Duration(hours: 24))
            .toIso8601String(),
      });

      fakeApiClient.onGet = (path) async => Response(
        requestOptions: RequestOptions(path: path),
        statusCode: 200,
        data: {
          'data': [
            {'opcode': 'NEW', 'name': 'New Gas Provider'},
          ],
        },
      );

      final result = await repository.fetchBillersByType(serviceType: 'gas');

      expect(fakeApiClient.getCallCount, 1);
      expect(result.dataOrNull!.first.opcode, 'NEW');
      expect(cacheService.isFresh('services_gas'), isTrue);
    });

    test('Scenario C (API fails): expired cache is returned as fallback', () async {
      await box.put('services_water_bill', {
        'data': [
          {'opcode': 'PHED', 'name': 'PHED Water'},
        ],
        'cachedAt': DateTime.now()
            .toUtc()
            .subtract(const Duration(hours: 48))
            .toIso8601String(),
        'expiresAt': DateTime.now()
            .toUtc()
            .subtract(const Duration(hours: 1))
            .toIso8601String(),
      });

      fakeApiClient.onGet = (_) async => throw const NetworkException();

      final result = await repository.fetchBillersByType(serviceType: 'water');

      expect(fakeApiClient.getCallCount, 1);
      expect(result, isA<Success<List<BillerModel>>>());
      expect(result.dataOrNull!.first.opcode, 'PHED');
      // Expired cache entry must remain preserved for future fallback.
      expect(cacheService.get('services_water_bill'), isNotNull);
    });

    test('API failure without cache propagates Failure', () async {
      fakeApiClient.onGet = (_) async => throw const TimeoutException();

      final result = await repository.fetchBillersByType(
        serviceType: 'broadband',
      );

      expect(result, isA<Error<List<BillerModel>>>());
      expect(result.failureOrNull, isA<TimeoutFailure>());
    });

    test('categories are cached independently without overwriting others', () async {
      fakeApiClient.onGet = (path) async {
        if (path.endsWith('electricity')) {
          return Response(
            requestOptions: RequestOptions(path: path),
            statusCode: 200,
            data: {
              'data': [
                {'opcode': 'ELEC1', 'name': 'Electricity Board'},
              ],
            },
          );
        }
        return Response(
          requestOptions: RequestOptions(path: path),
          statusCode: 200,
          data: {
            'data': [
              {'opcode': 'DTH1', 'name': 'DTH Operator'},
            ],
          },
        );
      };

      await repository.fetchBillersByType(serviceType: 'electricity');
      await repository.fetchBillersByType(serviceType: 'dth');

      expect(cacheService.get('services_electricity'), isNotNull);
      expect(cacheService.get('services_dth'), isNotNull);
      expect(
        (cacheService.get('services_electricity')!['data'] as List).first['opcode'],
        'ELEC1',
      );
      expect(
        (cacheService.get('services_dth')!['data'] as List).first['opcode'],
        'DTH1',
      );
    });

    test('invalid cached JSON falls back to API fetch', () async {
      await box.put('services_fastag', {
        'data': 'corrupted_not_a_list',
        'cachedAt': DateTime.now().toUtc().toIso8601String(),
        'expiresAt': DateTime.now()
            .toUtc()
            .add(const Duration(hours: 24))
            .toIso8601String(),
      });

      fakeApiClient.onGet = (path) async => Response(
        requestOptions: RequestOptions(path: path),
        statusCode: 200,
        data: {
          'data': [
            {'opcode': 'FAST1', 'name': 'NHAI FASTag'},
          ],
        },
      );

      final result = await repository.fetchBillersByType(serviceType: 'fastag');

      expect(fakeApiClient.getCallCount, 1);
      expect(result.dataOrNull!.first.opcode, 'FAST1');
    });

    test('concurrent requests for the same category share a single API call', () async {
      fakeApiClient.onGet = (path) async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        return Response(
          requestOptions: RequestOptions(path: path),
          statusCode: 200,
          data: {
            'data': [
              {'opcode': 'JVVNL', 'name': 'Jaipur Vidyut'},
            ],
          },
        );
      };

      final results = await Future.wait([
        repository.fetchBillersByType(serviceType: 'electricity'),
        repository.fetchBillersByType(serviceType: 'electricity'),
      ]);

      expect(fakeApiClient.getCallCount, 1);
      expect(results[0].dataOrNull!.first.opcode, 'JVVNL');
      expect(results[1].dataOrNull!.first.opcode, 'JVVNL');
    });

    test('cache write failure does not fail an otherwise successful API request', () async {
      final failingCacheRepo = BillPaymentRepositoryImpl(
        apiClient: fakeApiClient,
        cacheService: FailingWriteHiveCacheService(cacheService),
      );
      fakeApiClient.onGet = (path) async => Response(
        requestOptions: RequestOptions(path: path),
        statusCode: 200,
        data: {
          'data': [
            {'opcode': 'LIC1', 'name': 'LIC India'},
          ],
        },
      );

      final result = await failingCacheRepo.fetchBillersByType(
        serviceType: 'lic',
      );

      expect(result, isA<Success<List<BillerModel>>>());
      expect(result.dataOrNull!.first.opcode, 'LIC1');
    });
  });
}
