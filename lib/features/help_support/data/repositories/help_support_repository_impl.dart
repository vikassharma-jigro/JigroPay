import 'package:jigrotech/core/cache/hive_cache_service.dart';

import '../../../../core/constants/app_endpoints.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/errors/result.dart';
import '../../../../core/network/api_client.dart';
import '../../data/models/faq_model.dart';
import '../../domain/repositories/help_support_repository.dart';

class HelpSupportRepositoryImpl implements HelpSupportRepository {
  HelpSupportRepositoryImpl({
    ApiClient? apiClient,
    HiveCacheService? cacheServices,
    Duration? cacheTtl,
  }) : _apiClient = apiClient ?? ApiClient.instance,
       _cacheServices = cacheServices ?? HiveCacheService.instance,
       _cacheTtl = cacheTtl ?? const Duration(hours: 24);

  final ApiClient _apiClient;
  final HiveCacheService _cacheServices;
  final Duration _cacheTtl;

  // Prevent duplicate API requests for the same filters.
  final Map<String, Future<Result<FaqResponse>>> _faqRequests = {};

  static const String _faqCacheKey = 'help_support_faqs';

  @override
  Future<Result<FaqResponse>> fetchFaqs() async {
    final existingRequest = _faqRequests['faq'];

    if (existingRequest != null) {
      return existingRequest;
    }

    final future = _fetchFaqsWithCache();

    _faqRequests['faq'] = future;

    try {
      return await future;
    } finally {
      _faqRequests.remove('faq');
    }
  }

  Future<Result<FaqResponse>> _fetchFaqsWithCache() async {
    // Step 1: Retrieve cached FAQ data
    final cachedEntry = _cacheServices.get(_faqCacheKey);

    FaqResponse? cachedFaqs;

    // Step 2: Parse cached data
    if (cachedEntry != null) {
      final cachedData = cachedEntry['data'];

      if (cachedData != null) {
        try {
          cachedFaqs = FaqResponse.fromApiResponse(cachedData);
        } catch (_) {
          cachedFaqs = null;
        }
      }
    }

    // Step 3: Return fresh cache if available
    if (cachedFaqs != null && _cacheServices.isFresh(_faqCacheKey)) {
      return Success(cachedFaqs);
    }

    // Step 4: Cache missing or expired, fetch from API
    try {
      final response = await _apiClient.get(AppEndpoints.faqs);
      _apiClient.throwIfError(response);

      final faqResponse = FaqResponse.fromApiResponse(response.data);

      // Step 5: Save fresh API response in Hive
      await _cacheServices.save(
        key: _faqCacheKey,
        data: response.data,
        ttl: _cacheTtl,
      );

      _cacheServices.debugPrintCache('help_support_faqs');

      return Success(faqResponse);
    } on AppException catch (e) {
      // Step 6: Return expired cache if API fails
      if (cachedFaqs != null) {
        return Success(cachedFaqs);
      }

      return Error(ServerFailure(e.message));
    } catch (e) {
      if (cachedFaqs != null) {
        return Success(cachedFaqs);
      }

      return Error(ServerFailure('Failed to load FAQs: $e'));
    }
  }

  @override
  Future<Result<bool>> submitEnquiry({
    required String subject,
    required String message,
    String? category,
  }) async {
    try {
      final response = await _apiClient.post(
        AppEndpoints.helpEnquiries,
        data: {
          'subject': subject,
          'description': message,
          'message': message,
          if (category != null) 'category': category,
        },
      );
      _apiClient.throwIfError(response);
      return const Success(true);
    } on AppException catch (e) {
      return Error(ServerFailure(e.message));
    } catch (e) {
      return Error(ServerFailure('Failed to submit enquiry: $e'));
    }
  }
}
