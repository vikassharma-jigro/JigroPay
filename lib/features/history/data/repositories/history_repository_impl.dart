import 'package:jigrotech/core/cache/hive_cache_service.dart';

import '../../../../core/constants/app_endpoints.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/errors/result.dart';
import '../../../../core/network/api_client.dart';
import '../../data/models/transaction_model.dart';
import '../../domain/repositories/history_repository.dart';

class HistoryRepositoryImpl implements HistoryRepository {
  HistoryRepositoryImpl({
    ApiClient? apiClient,
    HiveCacheService? cacheService,
    Duration? cacheTtl,
  }) : _apiClient = apiClient ?? ApiClient.instance,
       _cacheService = cacheService ?? HiveCacheService.instance,
       _cacheTtl = cacheTtl ?? HiveCacheService.defaultTtl;

  final ApiClient _apiClient;
  final HiveCacheService _cacheService;
  final Duration _cacheTtl;

  // Prevent duplicate API requests for the same filters.
  final Map<String, Future<Result<List<TransactionModel>>>> _inFlightRequests =
      {};

  /// Generates a unique cache key based on all history filters.
  ///
  /// Examples:
  /// transaction_history_all_all_page_1
  /// transaction_history_mobile_success_page_1
  /// transaction_history_mobile_pending_page_2
  static String cacheKeyForServiceType({
    String? type,
    String? status,
    int? page,
  }) {
    final normalizedType = _normalizeFilter(type);
    final normalizedStatus = _normalizeFilter(status);
    final normalizedPage = page ?? 1;

    return 'transaction_history_${normalizedType}_'
        '${normalizedStatus}_page_$normalizedPage';
  }

  static String _normalizeFilter(String? value) {
    if (value == null ||
        value.trim().isEmpty ||
        value.trim().toLowerCase() == 'all') {
      return 'all';
    }

    return value
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
  }

  @override
  Future<Result<List<TransactionModel>>> fetchTransactionHistory({
    String? type,
    String? status,
    int? page,
  }) async {
    final normalizedType = _normalizeFilter(type);
    final normalizedStatus = _normalizeFilter(status);
    final normalizedPage = page != null && page > 0 ? page : 1;

    final cacheKey = cacheKeyForServiceType(
      type: normalizedType,
      status: normalizedStatus,
      page: normalizedPage,
    );

    // Check whether the same request is already running.
    final existingRequest = _inFlightRequests[cacheKey];

    if (existingRequest != null) {
      return existingRequest;
    }

    final future = _fetchTransactionHistoryWithCache(
      cacheKey: cacheKey,
      type: normalizedType,
      status: normalizedStatus,
      page: normalizedPage,
    );

    _inFlightRequests[cacheKey] = future;

    try {
      return await future;
    } finally {
      _inFlightRequests.remove(cacheKey);
    }
  }

  Future<Result<List<TransactionModel>>> _fetchTransactionHistoryWithCache({
    required String cacheKey,
    required String type,
    required String status,
    required int page,
  }) async {
    // Step 1: Read existing cache.
    final cacheEntry = _cacheService.get(cacheKey);

    final cachedTransactions = _parseCachedTransactions(cacheEntry);

    // Step 2: Return immediately if fresh cache exists.
    if (cachedTransactions != null && _cacheService.isFresh(cacheKey)) {
      return Success(cachedTransactions);
    }

    // Step 3: Cache is missing or expired. Fetch fresh API data.
    try {
      final queryParams = <String, dynamic>{};

      if (type != 'all') {
        queryParams['type'] = type;
      }

      if (status != 'all') {
        queryParams['status'] = status;
      }

      if (page > 1) {
        queryParams['page'] = page;
      }

      final response = await _apiClient.get(
        AppEndpoints.transactionHistory,
        queryParameters: queryParams.isNotEmpty ? queryParams : null,
      );

      _apiClient.throwIfError(response);

      final transactions = TransactionModel.listFromApiResponse(response.data);

      // Step 4: Save fresh API response in Hive.
      // Empty lists are valid history responses too.
      await _cacheService.save(
        key: cacheKey,
        data: transactions.map((transaction) => transaction.toJson()).toList(),
        ttl: _cacheTtl,
      );

      return Success(transactions);
    } on AppException catch (e) {
      // Step 5: API failed. Use expired cache if available.
      if (cachedTransactions != null) {
        return Success(cachedTransactions);
      }

      return Error(e.toFailure());
    } catch (e) {
      // Step 6: Handle unexpected errors.
      if (cachedTransactions != null) {
        return Success(cachedTransactions);
      }

      return Error(UnknownFailure(e.toString()));
    }
  }

  /// Converts cached Hive data into TransactionModel objects.
  List<TransactionModel>? _parseCachedTransactions(
    Map<String, dynamic>? entry,
  ) {
    if (entry == null) return null;

    final rawData = entry['data'];

    if (rawData is! List) return null;

    try {
      return TransactionModel.listFromApiResponse(rawData);
    } catch (_) {
      return null;
    }
  }
}
