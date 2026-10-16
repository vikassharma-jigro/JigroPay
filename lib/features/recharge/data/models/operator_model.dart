import '../../../../core/constants/app_endpoints.dart';

/// Typed operator model for mobile recharge.
///
/// Keys extracted from [RechargeController.fetchOperatorAndPlans].
class OperatorModel {
  const OperatorModel({
    required this.opcode,
    required this.name,
    this.circle,
    this.circleCode,
    this.imageUrl,
    this.isActive,
  });

  final String opcode;
  final String name;
  final String? circle;
  final String? circleCode;
  final String? imageUrl;
  final bool? isActive;

  factory OperatorModel.fromJson(Map<String, dynamic> json) {
    // Check nested operator, category, or details maps if present
    final nestedMap = (json['operator'] is Map)
        ? Map<String, dynamic>.from(json['operator'] as Map)
        : (json['category'] is Map)
            ? Map<String, dynamic>.from(json['category'] as Map)
            : (json['details'] is Map)
                ? Map<String, dynamic>.from(json['details'] as Map)
                : null;

    return OperatorModel(
      opcode: (json['mapped_opcode'] ??
              json['company_code'] ??
              json['opcode'] ??
              json['operator_code'] ??
              nestedMap?['mapped_opcode'] ??
              nestedMap?['company_code'] ??
              nestedMap?['opcode'] ??
              nestedMap?['operator_code'] ??
              'A')
          .toString(),
      name: (json['name'] ??
              json['operator_name'] ??
              json['company'] ??
              json['company_name'] ??
              (json['operator'] is String ? json['operator'] : null) ??
              nestedMap?['name'] ??
              nestedMap?['operator_name'] ??
              nestedMap?['company'] ??
              nestedMap?['company_name'] ??
              '')
          .toString(),
      circle: _str(
        json['circle'] ??
            json['circle_name'] ??
            nestedMap?['circle'] ??
            nestedMap?['circle_name'],
      ),
      circleCode: _str(
        json['circle_code'] ??
            json['circleCode'] ??
            nestedMap?['circle_code'] ??
            nestedMap?['circleCode'],
      ),
      imageUrl: _normalizeUrl(
        _firstNonEmpty([
          json['icon_url'],
          json['iconUrl'],
          json['icon'],
          json['image_url'],
          json['imageUrl'],
          json['image'],
          json['logo_url'],
          json['logoUrl'],
          json['logo'],
          json['operator_image'],
          json['operator_icon'],
          json['operator_logo'],
          nestedMap?['icon_url'],
          nestedMap?['iconUrl'],
          nestedMap?['icon'],
          nestedMap?['image_url'],
          nestedMap?['imageUrl'],
          nestedMap?['image'],
          nestedMap?['logo_url'],
          nestedMap?['logoUrl'],
          nestedMap?['logo'],
          nestedMap?['operator_image'],
          nestedMap?['operator_icon'],
          nestedMap?['operator_logo'],
        ]),
      ),
      isActive: _bool(
        json['is_active'] ??
            json['status'] ??
            nestedMap?['is_active'] ??
            nestedMap?['status'],
      ),
    );
  }

  /// Handles `response['data']` (Map or List) and bare-map nesting by merging
  /// all possible levels so that root, data, operator, or category keys are never dropped.
  factory OperatorModel.fromApiResponse(Map<String, dynamic> response) {
    final Map<String, dynamic> merged = Map<String, dynamic>.from(response);

    final rawData = response['data'];
    if (rawData is Map) {
      merged.addAll(Map<String, dynamic>.from(rawData));
      if (rawData['operator'] is Map) {
        merged.addAll(Map<String, dynamic>.from(rawData['operator']));
      }
      if (rawData['category'] is Map) {
        merged.addAll(Map<String, dynamic>.from(rawData['category']));
      }
    } else if (rawData is List && rawData.isNotEmpty && rawData.first is Map) {
      merged.addAll(Map<String, dynamic>.from(rawData.first));
    }

    if (response['operator'] is Map) {
      merged.addAll(Map<String, dynamic>.from(response['operator']));
    }
    if (response['category'] is Map) {
      merged.addAll(Map<String, dynamic>.from(response['category']));
    }

    return OperatorModel.fromJson(merged);
  }

  Map<String, dynamic> toJson() => {
    'opcode': opcode,
    'name': name,
    if (circle != null) 'circle': circle,
    if (circleCode != null) 'circle_code': circleCode,
    if (imageUrl != null) 'image': imageUrl,
    if (isActive != null) 'is_active': isActive,
  };

  @override
  bool operator ==(Object other) =>
      other is OperatorModel && opcode == other.opcode;

  @override
  int get hashCode => opcode.hashCode;
}

String? _str(dynamic v) {
  if (v == null) return null;
  final s = v.toString().trim();
  return (s.isEmpty || s == 'null') ? null : s;
}

String? _normalizeUrl(String? raw) {
  if (raw == null) return null;
  final clean = raw.trim();
  if (clean.isEmpty || clean == 'null') return null;
  if (clean.startsWith('http://') || clean.startsWith('https://') || clean.startsWith('assets/')) {
    return clean;
  }
  final host = AppEndpoints.getHost();
  if (clean.startsWith('/')) {
    return '$host${clean.substring(1)}';
  }
  return '$host$clean';
}

String? _firstNonEmpty(List<dynamic> candidates) {
  for (final c in candidates) {
    final s = _str(c);
    if (s != null && s.isNotEmpty) return s;
  }
  return null;
}

bool? _bool(dynamic v) {
  if (v == null) return null;
  if (v is bool) return v;
  if (v == 1 || v == '1' || v == 'true') return true;
  if (v == 0 || v == '0' || v == 'false') return false;
  return null;
}
