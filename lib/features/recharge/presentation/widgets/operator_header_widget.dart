import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_endpoints.dart';
import '../../../../core/constants/app_typography.dart';
import '../../data/models/operator_model.dart';

class OperatorHeaderWidget extends StatelessWidget {
  const OperatorHeaderWidget({
    super.key,
    required this.mobileNumber,
    required this.operator,
    this.contactName,
    this.onChangeOperator,
    this.operatorUrl,
  });

  final String mobileNumber;
  final OperatorModel operator;
  final String? contactName;
  final String? operatorUrl;
  final VoidCallback? onChangeOperator;

  String? _resolveUrl(String? raw) {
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

  Widget _buildFallbackIcon() {
    final lowerName = operator.name.toLowerCase();
    final lowerOpcode = operator.opcode.toLowerCase();

    if (lowerName.contains('jio') || lowerOpcode == 'jo' || lowerOpcode == 'jio') {
      return Container(
        color: const Color(0xFF005CB9),
        alignment: Alignment.center,
        child: const Text(
          'Jio',
          style: TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w900,
            fontFamily: AppTypography.outfitBold,
          ),
        ),
      );
    }
    if (lowerName.contains('airtel') || lowerOpcode == 'at' || lowerOpcode == 'airtel') {
      return Container(
        color: const Color(0xFFE50914),
        alignment: Alignment.center,
        child: const Text(
          'airtel',
          style: TextStyle(
            color: Colors.white,
            fontSize: 10,
            fontWeight: FontWeight.w900,
            fontFamily: AppTypography.outfitBold,
          ),
        ),
      );
    }
    if (lowerName.contains('vi') ||
        lowerName.contains('vodafone') ||
        lowerName.contains('idea') ||
        lowerOpcode == 'vi') {
      return Container(
        color: const Color(0xFFE31837),
        alignment: Alignment.center,
        child: const Text(
          'Vi',
          style: TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w900,
            fontFamily: AppTypography.outfitBold,
          ),
        ),
      );
    }
    if (lowerName.contains('bsnl') || lowerOpcode == 'bsnl' || lowerOpcode == 'bs') {
      return Container(
        color: const Color(0xFF0072BC),
        alignment: Alignment.center,
        child: const Text(
          'BSNL',
          style: TextStyle(
            color: Colors.white,
            fontSize: 10,
            fontWeight: FontWeight.w900,
            fontFamily: AppTypography.outfitBold,
          ),
        ),
      );
    }

    return const Icon(
      Icons.signal_cellular_alt,
      color: AppColors.primary,
      size: 24,
    );
  }

  Widget _buildOperatorImage(String? rawUrl) {
    final url = _resolveUrl(rawUrl);

    if (url == null) {
      return _buildFallbackIcon();
    }

    final cleanWithoutQuery = url.toLowerCase().split('?').first;
    final isSvg = cleanWithoutQuery.endsWith('.svg');
    final isAsset = url.startsWith('assets/');

    if (isAsset) {
      if (isSvg) {
        return SvgPicture.asset(
          url,
          fit: BoxFit.cover,
          placeholderBuilder: (_) => _buildFallbackIcon(),
        );
      }
      return Image.asset(
        url,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          debugPrint('OperatorHeaderWidget: Asset failed to load ($url): $error');
          return _buildFallbackIcon();
        },
      );
    }

    if (isSvg) {
      return SvgPicture.network(
        url,
        fit: BoxFit.cover,
        placeholderBuilder: (_) => _buildFallbackIcon(),
      );
    }

    return Image.network(
      url,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) {
        debugPrint('OperatorHeaderWidget: Image failed to load ($url): $error');
        return _buildFallbackIcon();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final effectiveImageUrl =
        (operatorUrl != null && operatorUrl!.trim().isNotEmpty)
        ? operatorUrl!.trim()
        : (operator.imageUrl != null && operator.imageUrl!.trim().isNotEmpty)
        ? operator.imageUrl!.trim()
        : null;

    debugPrint(
      'OperatorHeaderWidget -> operatorUrl: "$operatorUrl", operator.imageUrl: "${operator.imageUrl}", effectiveImageUrl: "$effectiveImageUrl"',
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border(
          bottom: BorderSide(color: Colors.grey.shade200, width: 1),
        ),
      ),
      child: Row(
        children: [
          // Operator Logo or Avatar
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.light,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: ClipOval(
              child: _buildOperatorImage(effectiveImageUrl),
            ),
          ),
          const SizedBox(width: 12),
          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (contactName != null && contactName!.trim().isNotEmpty)
                  Text(
                    contactName!,
                    style: const TextStyle(
                      fontFamily: AppTypography.outfitBold,
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                      color: AppColors.black,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                Text(
                  '+91 $mobileNumber',
                  style: TextStyle(
                    fontFamily: AppTypography.outfitMedium,
                    fontSize: contactName != null ? 13 : 15,
                    color: contactName != null
                        ? AppColors.grey
                        : AppColors.black,
                    fontWeight: contactName != null
                        ? FontWeight.normal
                        : FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${operator.name}${operator.circle != null ? ' • ${operator.circle}' : ''}',
                  style: const TextStyle(
                    fontFamily: AppTypography.outfitRegular,
                    fontSize: 12,
                    color: AppColors.secondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          if (onChangeOperator != null)
            TextButton(
              onPressed: onChangeOperator,
              child: const Text(
                'Change',
                style: TextStyle(
                  color: AppColors.primary,
                  fontFamily: AppTypography.outfitMedium,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
