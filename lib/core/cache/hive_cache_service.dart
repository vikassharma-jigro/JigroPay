import 'package:flutter/foundation.dart';
import 'package:hive_ce/hive.dart';

class HiveCacheService {
  HiveCacheService._();

  static final HiveCacheService instance = HiveCacheService._();

  static const String _boxName = 'service_cache';

  /// Default cache time-to-live for service categories.
  static const Duration defaultTtl = Duration(seconds: 6);

  Box? _box;

  bool get isInitialized => _box != null && _box!.isOpen;

  @visibleForTesting
  void setBoxForTesting(Box? box) {
    _box = box;
  }

  //. Initialize the service
  Future<void> initialize() async {
    if (isInitialized) return;
    try {
      _box = await Hive.openBox(_boxName);
    } catch (e) {
      debugPrint('HiveCacheService.initialize failed: $e');
      _box = null;
    }
  }

  //. Save function
  Future<void> save({
    required String key,
    required dynamic data,
    required Duration ttl,
  }) async {
    final box = _box;
    if (box == null || !box.isOpen) return;

    try {
      final now = DateTime.now().toUtc();

      //. Assign the values
      await box.put(key, {
        'data': data,
        'cachedAt': now.toIso8601String(),
        'expiresAt': now.add(ttl).toIso8601String(),
      });
    } catch (e) {
      debugPrint('HiveCacheService.save($key) failed: $e');
    }
  }

  //. Read Data Function
  Map<String, dynamic>? get(String key) {
    final box = _box;
    if (box == null || !box.isOpen) return null;

    try {
      final entry = box.get(key);

      if (entry == null || entry is! Map) {
        return null;
      }

      return Map<String, dynamic>.from(entry);
    } catch (e) {
      debugPrint('HiveCacheService.get($key) failed: $e');
      return null;
    }
  }

  //. Check Data Freshness Function
  bool isFresh(String key) {
    final entry = get(key);

    if (entry == null) return false;

    final expiry = DateTime.tryParse(
      entry['expiresAt']?.toString() ?? '',
    )?.toUtc();

    return expiry != null && DateTime.now().toUtc().isBefore(expiry);
  }

  //. Delete
  Future<void> delete(String key) async {
    final box = _box;
    if (box == null || !box.isOpen) return;

    try {
      await box.delete(key);
    } catch (e) {
      debugPrint('HiveCacheService.delete($key) failed: $e');
    }
  }

  //. Clear
  Future<void> clear() async {
    final box = _box;
    if (box == null || !box.isOpen) return;

    try {
      await box.clear();
    } catch (e) {
      debugPrint('HiveCacheService.clear failed: $e');
    }
  }

  //. Debug Cache Stored in Hive.
  void debugPrintCache(String key) {
    final entry = get(key);

    if (entry == null) {
      debugPrint('No cache found for key: $key');
      return;
    }

    debugPrint('========== HIVE CACHE ==========');
    debugPrint('Key: $key');
    debugPrint('Data: ${entry['data']}');
    debugPrint('Cached At: ${entry['cachedAt']}');
    debugPrint('Expires At: ${entry['expiresAt']}');
    debugPrint('Is Fresh: ${isFresh(key)}');
    debugPrint('================================');
  }
}
