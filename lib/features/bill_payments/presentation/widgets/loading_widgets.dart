import 'package:flutter/material.dart';
import 'package:jigrotech/core/constants/app_colors.dart';
import 'package:jigrotech/core/constants/app_typography.dart';

class CommonStatusScreen extends StatelessWidget {
  final String imagePath;
  final String title;
  final String description;

  // Loading configuration
  final bool isLoading;
  final String? loadingText;

  // Optional buttons
  final String? primaryButtonText;
  final VoidCallback? onPrimaryPressed;

  final String? secondaryButtonText;
  final VoidCallback? onSecondaryPressed;

  final double imageHeight;

  const CommonStatusScreen({
    super.key,
    required this.imagePath,
    required this.title,
    required this.description,
    this.isLoading = false,
    this.loadingText,
    this.primaryButtonText,
    this.onPrimaryPressed,
    this.secondaryButtonText,
    this.onSecondaryPressed,
    this.imageHeight = 220,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Image.asset(imagePath, height: imageHeight, fit: BoxFit.contain),

            const SizedBox(height: 24),

            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: AppTypography.outfitBold,
                fontSize: 22,
                fontWeight: FontWeight.w600,
                color: AppColors.black,
              ),
            ),

            const SizedBox(height: 10),

            Text(
              description,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: AppTypography.outfitRegular,
                fontSize: 14,
                color: AppColors.grey,
                height: 1.4,
              ),
            ),

            const SizedBox(height: 28),

            if (isLoading) _buildLoadingIndicator() else _buildActionButtons(),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingIndicator() {
    return Container(
      width: double.infinity,
      height: 52,
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator.adaptive(
              strokeWidth: 2.5,
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.white),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              loadingText ?? 'Please wait...',
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
                fontFamily: AppTypography.outfitMedium,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    final hasPrimary = primaryButtonText != null;
    final hasSecondary = secondaryButtonText != null;

    if (!hasPrimary && !hasSecondary) {
      return const SizedBox.shrink();
    }

    final buttons = <Widget>[];

    if (hasSecondary) {
      buttons.add(
        Expanded(
          child: SizedBox(
            height: 48,
            child: OutlinedButton(
              onPressed: onSecondaryPressed,
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF334155),
                backgroundColor: Colors.white,
                side: const BorderSide(color: Color(0xFFE2E8F0), width: 1.2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(secondaryButtonText!, textAlign: TextAlign.center),
            ),
          ),
        ),
      );
    }

    if (hasPrimary) {
      buttons.add(
        Expanded(
          child: SizedBox(
            height: 48,
            child: ElevatedButton(
              onPressed: onPrimaryPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(primaryButtonText!, textAlign: TextAlign.center),
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        for (int i = 0; i < buttons.length; i++) ...[
          if (i > 0) const SizedBox(width: 12),
          buttons[i],
        ],
      ],
    );
  }
}
