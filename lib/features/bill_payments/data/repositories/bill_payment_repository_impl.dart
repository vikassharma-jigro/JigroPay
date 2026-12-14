import '../../../../core/cache/hive_cache_service.dart';
import '../../../../core/constants/app_endpoints.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/errors/result.dart';
import '../../../../core/network/api_client.dart';
import '../../../recharge/data/models/order_model.dart';
import '../../domain/repositories/bill_payment_repository.dart';
import '../models/bill_details_model.dart';
import '../models/biller_model.dart';

class BillPaymentRepositoryImpl implements BillPaymentRepository {
  BillPaymentRepositoryImpl({
    ApiClient? apiClient,
    HiveCacheService? cacheService,
    Duration? cacheTtl,
  }) : _apiClient = apiClient ?? ApiClient.instance,
       _cacheService = cacheService ?? HiveCacheService.instance,
       _cacheTtl = cacheTtl ?? HiveCacheService.defaultTtl;

  final ApiClient _apiClient;
  final HiveCacheService _cacheService;
  final Duration _cacheTtl;

  final Map<String, Future<Result<List<BillerModel>>>>
  _inFlightBillersRequests = {};

  /// Generates a consistent, category-specific Hive cache key.
  /// Create an Unique key for each services
  /// Example: "services_electricity"
  ///          "services_water"
  ///          "services_postpaid"
  static String cacheKeyForServiceType(String serviceType) {
    final normalized = _normalizeServiceType(
      serviceType,
    ).replaceAll(RegExp(r'[^a-z0-9]+'), '_').replaceAll(RegExp(r'^_+|_+$'), '');
    return 'services_${normalized.isEmpty ? 'default' : normalized}';
  }

  static String _normalizeServiceType(String serviceType) {
    final cleaned = serviceType.toLowerCase().trim();
    return switch (cleaned) {
      'municipal' => 'municipal_taxes',
      'water' => 'water_bill',
      'loan' => 'loan_repayment',
      _ => cleaned,
    };
  }

  @override
  Future<Result<List<BillerModel>>> fetchBillersByType({
    required String serviceType,
  }) async {
    final normalizedType = _normalizeServiceType(serviceType);
    final cacheKey = cacheKeyForServiceType(normalizedType);

    final inFlight = _inFlightBillersRequests[cacheKey];
    if (inFlight != null) {
      return inFlight;
    }

    final future = _fetchBillersWithCache(
      normalizedType: normalizedType,
      cacheKey: cacheKey,
    );
    _inFlightBillersRequests[cacheKey] = future;

    try {
      return await future;
    } finally {
      _inFlightBillersRequests.remove(cacheKey);
    }
  }

  Future<Result<List<BillerModel>>> _fetchBillersWithCache({
    required String normalizedType,
    required String cacheKey,
  }) async {
    final cachedEntry = _cacheService.get(cacheKey);
    final cachedBillers = _parseCachedBillers(cachedEntry);

    // Scenario A: Fresh cache available — return without making an API call.
    if (cachedBillers != null && _cacheService.isFresh(cacheKey)) {
      return Success(cachedBillers);
    }

    // Scenario B (cache missing/invalid) & Scenario C (cache expired):
    try {
      final response = await _apiClient.get(
        '${AppEndpoints.operatorsByType}$normalizedType',
      );
      _apiClient.throwIfError(response);

      final billers = _parseApiBillers(response.data);

      // Persist only non-empty responses so empty/transient responses do not
      // overwrite valid fallback data or poison the cache.
      if (billers.isNotEmpty) {
        await _cacheService.save(
          key: cacheKey,
          data: billers.map((b) => b.toJson()).toList(),
          ttl: _cacheTtl,
        );
      }

      return Success(billers);
    } on AppException catch (e) {
      if (cachedBillers != null) {
        return Success(cachedBillers);
      }
      return Error(e.toFailure());
    } catch (e) {
      if (cachedBillers != null) {
        return Success(cachedBillers);
      }
      return Error(UnknownFailure(e.toString()));
    }
  }

  List<BillerModel> _parseApiBillers(dynamic data) {
    List rawList = [];
    if (data is Map<String, dynamic>) {
      rawList =
          data['data'] as List? ??
          data['operators'] as List? ??
          data['billers'] as List? ??
          [];
    } else if (data is Map) {
      final map = Map<String, dynamic>.from(data);
      rawList =
          map['data'] as List? ??
          map['operators'] as List? ??
          map['billers'] as List? ??
          [];
    } else if (data is List) {
      rawList = data;
    }

    return rawList
        .whereType<Map>()
        .map((item) => BillerModel.fromJson(Map<String, dynamic>.from(item)))
        .where((b) => b.name.isNotEmpty)
        .toList();
  }

  List<BillerModel>? _parseCachedBillers(Map<String, dynamic>? entry) {
    if (entry == null) return null;
    final rawData = entry['data'];
    if (rawData is! List) return null;

    final billers = <BillerModel>[];
    for (final item in rawData) {
      if (item is Map) {
        try {
          final biller = BillerModel.fromJson(Map<String, dynamic>.from(item));
          if (biller.name.isNotEmpty) {
            billers.add(biller);
          }
        } catch (_) {
          // Skip malformed cached items.
        }
      }
    }
    return billers.isEmpty ? null : billers;
  }

  @override
  Future<Result<BillDetailsModel>> fetchBillDetails({
    required String serviceType,
    required String billerCode,
    required String consumerNumber,
    Map<String, dynamic>? extraFields,
  }) async {
    try {
      String endpoint;
      Map<String, dynamic> body;

      final normType = serviceType.toLowerCase().replaceAll('-', '_');
      if (normType == 'fastag') {
        endpoint = AppEndpoints.fastagBillFetch;
        body = {'consumer_id': consumerNumber, 'opcode': billerCode};
      } else if (normType == 'postpaid') {
        endpoint = AppEndpoints.postpaidBillFetch;
        body = {'consumer_id': consumerNumber, 'opcode': billerCode};
      } else if (normType == 'credit_card') {
        endpoint = AppEndpoints.creditCardBillFetch;
        body = {
          'card': consumerNumber,
          'opcode': billerCode,
          'mobile': extraFields?['mobile']?.toString() ?? '',
        };
      } else {
        endpoint = AppEndpoints.utilityBillFetch;
        body = {'consumer_id': consumerNumber, 'opcode': billerCode};
      }

      if (extraFields != null && extraFields.isNotEmpty) {
        body.addAll(extraFields);
      }

      final response = await _apiClient.post(endpoint, data: body);
      _apiClient.throwIfError(response);

      final data = response.data;
      if (data is Map<String, dynamic>) {
        final bill = BillDetailsModel.fromJson(data);
        return Success(bill);
      }
      return const Error(ServerFailure('Failed to fetch bill details'));
    } on AppException catch (e) {
      return Error(e.toFailure());
    } catch (e) {
      return Error(UnknownFailure(e.toString()));
    }
  }

  @override
  Future<Result<OrderModel>> createBillOrder({
    required String opcode,
    required String consumerNumber,
    required double amount,
    required String fetchId,
    String? serviceType,
  }) async {
    try {
      final body = {
        'opcode': opcode,
        'number': consumerNumber,
        'amount': amount.toString(),
        'fetch_id': fetchId,
        if (serviceType != null && serviceType.isNotEmpty) 'type': serviceType,
      };

      final response = await _apiClient.post(
        AppEndpoints.createOrder,
        data: body,
      );
      _apiClient.throwIfError(response);

      final data = response.data;
      if (data is Map<String, dynamic>) {
        final order = OrderModel.fromJson(data);
        return Success(order);
      }
      return const Error(ServerFailure('Invalid bill order response'));
    } on AppException catch (e) {
      return Error(e.toFailure());
    } catch (e) {
      return Error(UnknownFailure(e.toString()));
    }
  }

  @override
  Future<Result<PaymentVerifyModel>> verifyBillPayment({
    required String paymentId,
    required String orderId,
    required String signature,
    String? serviceType,
  }) async {
    try {
      final body = {
        'razorpay_payment_id': paymentId,
        'razorpay_order_id': orderId,
        'razorpay_signature': signature,
        if (serviceType != null && serviceType.isNotEmpty) 'type': serviceType,
      };

      final response = await _apiClient.post(
        AppEndpoints.verifyPayment,
        data: body,
      );
      _apiClient.throwIfError(response);

      final data = response.data;
      if (data is Map<String, dynamic>) {
        final verifyResult = PaymentVerifyModel.fromJson(data);
        return Success(verifyResult);
      }
      return const Error(ServerFailure('Invalid bill payment verification'));
    } on AppException catch (e) {
      return Error(e.toFailure());
    } catch (e) {
      return Error(UnknownFailure(e.toString()));
    }
  }
}
