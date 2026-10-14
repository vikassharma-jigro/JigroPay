import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../features/bill_payments/data/models/bill_details_model.dart';
import '../../features/bill_payments/data/models/biller_model.dart';
import '../../features/help_support/presentation/screens/help_support_screen.dart';
import '../constants/app_colors.dart';
import '../constants/app_typography.dart';
import '../utils/currency_formatter.dart';
import '../utils/date_formatter.dart';
import 'app_button.dart';

/// Key-value summary item for bill metadata (e.g. Bill Period, Due Date).
class BillSummaryItem {
  const BillSummaryItem({
    required this.label,
    required this.value,
    this.labelStyle,
    this.valueStyle,
  });

  final String label;
  final String value;
  final TextStyle? labelStyle;
  final TextStyle? valueStyle;
}

/// Itemized fee/charge row for the bill breakdown.
class BillBreakdownItem {
  const BillBreakdownItem({
    required this.label,
    this.amount,
    this.customAmountText,
    this.isDiscount = false,
    this.labelStyle,
    this.valueStyle,
  });

  final String label;
  final double? amount;
  final String? customAmountText;
  final bool isDiscount;
  final TextStyle? labelStyle;
  final TextStyle? valueStyle;

  String get formattedAmount {
    if (customAmountText != null) return customAmountText!;
    if (amount == null) return '₹0.00';
    if (isDiscount) {
      final absAmount = amount!.abs();
      return '-${CurrencyFormatter.toINRFull(absAmount)}';
    }
    return CurrencyFormatter.toINRFull(amount!);
  }
}

/// Profile information for the biller / operator.
class BillerProfileData {
  const BillerProfileData({
    required this.title,
    this.subtitle,
    this.imageUrl,
    this.fallbackIcon,
    this.iconBgColor,
    this.actionText = 'Change',
    this.onActionTap,
  });

  final String title;
  final String? subtitle;
  final String? imageUrl;
  final IconData? fallbackIcon;
  final Color? iconBgColor;
  final String actionText;
  final VoidCallback? onActionTap;
}

/// Top operator/biller card showing avatar, title, subtitle and "Change" action.
class BillerProfileCard extends StatelessWidget {
  const BillerProfileCard({super.key, required this.data});

  final BillerProfileData data;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _buildBillerAvatar(),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  data.title,
                  style: const TextStyle(
                    fontFamily: AppTypography.outfitBold,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.black,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (data.subtitle != null && data.subtitle!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    data.subtitle!,
                    style: const TextStyle(
                      fontFamily: AppTypography.outfitRegular,
                      fontSize: 13,
                      color: AppColors.grey,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          if (data.onActionTap != null) ...[
            const SizedBox(width: 8),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: data.onActionTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Text(
                  data.actionText,
                  style: const TextStyle(
                    fontFamily: AppTypography.outfitMedium,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBillerAvatar() {
    final lowerTitle = data.title.toLowerCase();

    // If an image URL is supplied, load it with graceful fallback
    if (data.imageUrl != null && data.imageUrl!.trim().isNotEmpty) {
      return Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.grey.shade200),
        ),
        clipBehavior: Clip.antiAlias,
        child: Image.network(
          data.imageUrl!,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _buildBrandedFallback(lowerTitle),
        ),
      );
    }

    return _buildBrandedFallback(lowerTitle);
  }

  Widget _buildBrandedFallback(String lowerTitle) {
    if (lowerTitle.contains('airtel')) {
      return Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: const Color(0xFFE50914),
          borderRadius: BorderRadius.circular(10),
        ),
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

    if (lowerTitle.contains('jio')) {
      return Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: const Color(0xFF005CB9),
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: const Text(
          'Jio',
          style: TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w800,
            fontFamily: AppTypography.outfitBold,
          ),
        ),
      );
    }

    if (lowerTitle.contains('vi') || lowerTitle.contains('vodafone')) {
      return Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: const Color(0xFFE60000),
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: const Text(
          'Vi',
          style: TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w800,
            fontFamily: AppTypography.outfitBold,
          ),
        ),
      );
    }

    if (lowerTitle.contains('tata')) {
      return Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: const Color(0xFF2C2266),
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: const Text(
          'TATA',
          style: TextStyle(
            color: Colors.white,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            fontFamily: AppTypography.outfitBold,
            letterSpacing: 0.5,
          ),
        ),
      );
    }

    // Default icon badge
    final bgColor =
        data.iconBgColor ?? AppColors.primary.withValues(alpha: 0.1);
    final icon = data.fallbackIcon ?? Icons.receipt_long_rounded;

    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
      ),
      alignment: Alignment.center,
      child: Icon(icon, color: AppColors.primary, size: 24),
    );
  }
}

/// Middle card displaying billing cycle summary items and optional PDF action.
class BillSummaryCard extends StatelessWidget {
  const BillSummaryCard({
    super.key,
    this.title = 'Bill Summary',
    required this.items,
    this.onViewPdf,
    this.pdfActionLabel = 'View Bill PDF',
  });

  final String title;
  final List<BillSummaryItem> items;
  final VoidCallback? onViewPdf;
  final String pdfActionLabel;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty && onViewPdf == null) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontFamily: AppTypography.outfitBold,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.black,
                ),
              ),
              if (onViewPdf != null)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onViewPdf,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 2,
                    ),
                    child: Text(
                      pdfActionLabel,
                      style: const TextStyle(
                        fontFamily: AppTypography.outfitMedium,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          ...items.asMap().entries.map((entry) {
            final item = entry.value;
            final isLast = entry.key == items.length - 1;
            return Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    item.label,
                    style:
                        item.labelStyle ??
                        const TextStyle(
                          fontFamily: AppTypography.outfitRegular,
                          fontSize: 14,
                          color: AppColors.grey,
                        ),
                  ),
                  Text(
                    item.value,
                    style:
                        item.valueStyle ??
                        const TextStyle(
                          fontFamily: AppTypography.outfitMedium,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: AppColors.black,
                        ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

/// Itemized charges breakdown card with highlighted Total Amount Due.
class BillBreakdownCard extends StatelessWidget {
  const BillBreakdownCard({
    super.key,
    this.title = 'Bill Breakdown',
    required this.items,
    required this.totalAmount,
    this.totalLabel = 'Total Amount Due',
  });

  final String title;
  final List<BillBreakdownItem> items;
  final double totalAmount;
  final String totalLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontFamily: AppTypography.outfitBold,
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.black,
            ),
          ),
          const SizedBox(height: 16),
          ...items.asMap().entries.map((entry) {
            final item = entry.value;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    item.label,
                    style:
                        item.labelStyle ??
                        const TextStyle(
                          fontFamily: AppTypography.outfitRegular,
                          fontSize: 14,
                          color: AppColors.grey,
                        ),
                  ),
                  Text(
                    item.formattedAmount,
                    style:
                        item.valueStyle ??
                        TextStyle(
                          fontFamily: AppTypography.outfitMedium,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: item.isDiscount
                              ? AppColors.grey
                              : AppColors.black,
                        ),
                  ),
                ],
              ),
            );
          }),
          const Divider(color: Color(0xFFF1F1F5), height: 24, thickness: 1),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                totalLabel,
                style: const TextStyle(
                  fontFamily: AppTypography.outfitBold,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              Text(
                CurrencyFormatter.toINRFull(totalAmount),
                style: const TextStyle(
                  fontFamily: AppTypography.outfitBold,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Trust assurance badge displaying Razorpay security confirmation.
class PaymentSecurityBadge extends StatelessWidget {
  const PaymentSecurityBadge({
    super.key,
    this.title = 'Secure payment via Razorpay',
    this.subtitle = 'Complete your payment securely through Razorpay.',
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const Icon(
          Icons.verified_user_outlined,
          color: Color(0xFF16A34A),
          size: 26,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontFamily: AppTypography.outfitBold,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.black,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontFamily: AppTypography.outfitRegular,
                  fontSize: 12,
                  color: AppColors.grey,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Global, reusable and fully dynamic bill details widget matching Image 1.
///
/// Can be used on bills, mobile recharges, electricity, utilities, loans, etc.
class DynamicBillDetailsWidget extends StatelessWidget {
  const DynamicBillDetailsWidget({
    super.key,
    required this.billerProfile,
    this.summaryTitle = 'Bill Summary',
    this.summaryItems = const [],
    this.onViewPdf,
    this.pdfActionLabel = 'View Bill PDF',
    this.breakdownTitle = 'Bill Breakdown',
    required this.breakdownItems,
    required this.totalAmount,
    this.totalLabel = 'Total Amount Due',
    this.securityTitle = 'Secure payment via Razorpay',
    this.securitySubtitle = 'Complete your payment securely through Razorpay.',
    this.ctaLabel = 'Continue to Payment',
    this.onProceedToPay,
    this.isProcessing = false,
  });

  final BillerProfileData billerProfile;
  final String summaryTitle;
  final List<BillSummaryItem> summaryItems;
  final VoidCallback? onViewPdf;
  final String pdfActionLabel;
  final String breakdownTitle;
  final List<BillBreakdownItem> breakdownItems;
  final double totalAmount;
  final String totalLabel;
  final String securityTitle;
  final String securitySubtitle;
  final String ctaLabel;
  final VoidCallback? onProceedToPay;
  final bool isProcessing;

  /// Utility helper to launch PDF URLs
  static Future<void> launchPdf(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  factory DynamicBillDetailsWidget.fromBillDetails({
    Key? key,
    required BillerModel biller,
    required BillDetailsModel billDetails,
    required String consumerNumber,
    required String serviceType,
    VoidCallback? onChange,
    VoidCallback? onViewPdf,
    VoidCallback? onProceedToPay,
    bool isProcessing = false,
    String ctaLabel = 'Continue to Payment',
  }) {
    // 1. Format consumer details for subtitle: "Consumer Name · Consumer Number"
    final rawName = billDetails.consumerName.trim();
    final rawNumber = (billDetails.consumerNumber ?? consumerNumber).trim();
    final String subtitle;
    if (rawName.isNotEmpty && rawNumber.isNotEmpty && rawName != rawNumber) {
      subtitle = '$rawName · $rawNumber';
    } else if (rawName.isNotEmpty) {
      subtitle = rawName;
    } else {
      subtitle = rawNumber;
    }

    // Determine relevant category icon if no image URL
    final lowerService = serviceType.toLowerCase();
    IconData fallbackIcon = Icons.receipt_long_rounded;
    if (lowerService.contains('postpaid') || lowerService.contains('mobile')) {
      fallbackIcon = Icons.cell_tower_rounded;
    } else if (lowerService.contains('dth')) {
      fallbackIcon = Icons.tv_rounded;
    } else if (lowerService.contains('electricity')) {
      fallbackIcon = Icons.electric_bolt_rounded;
    } else if (lowerService.contains('water')) {
      fallbackIcon = Icons.water_drop_rounded;
    } else if (lowerService.contains('gas')) {
      fallbackIcon = Icons.local_fire_department_rounded;
    } else if (lowerService.contains('broadband')) {
      fallbackIcon = Icons.wifi_rounded;
    } else if (lowerService.contains('loan')) {
      fallbackIcon = Icons.account_balance_rounded;
    }

    final billerProfile = BillerProfileData(
      title: biller.name.isNotEmpty
          ? biller.name
          : (billDetails.billerName ?? 'Operator'),
      subtitle: subtitle,
      imageUrl: biller.imageUrl,
      fallbackIcon: fallbackIcon,
      onActionTap: onChange,
    );

    // 2. Build Summary items (Bill Period, Due Date, etc.)
    final List<BillSummaryItem> summaryItems = [];

    // Extract Bill Period
    final extra = billDetails.extra ?? {};
    String? billPeriod = _extractString(extra, [
      'bill_period',
      'billing_period',
      'period',
      'bill_cycle',
    ]);

    if (billPeriod == null &&
        billDetails.billDate != null &&
        billDetails.dueDate != null) {
      billPeriod =
          '${DateFormatter.toDayMonthYear(billDetails.billDate!)} – ${DateFormatter.toDayMonthYear(billDetails.dueDate!)}';
    } else if (billPeriod == null && billDetails.billDate != null) {
      billPeriod = DateFormatter.toDayMonthYear(billDetails.billDate!);
    } else if (billPeriod == null &&
        (lowerService.contains('postpaid') ||
            lowerService.contains('broadband'))) {
      final now = DateTime.now();
      final start = DateTime(now.year, now.month, 1);
      final end = DateTime(now.year, now.month + 1, 0);
      billPeriod =
          '${DateFormatter.toDayMonthYear(start)} – ${DateFormatter.toDayMonthYear(end)}';
    }

    if (billPeriod != null && billPeriod.isNotEmpty) {
      summaryItems.add(
        BillSummaryItem(label: 'Bill Period:', value: billPeriod),
      );
    }

    // Extract Due Date
    if (billDetails.dueDate != null) {
      summaryItems.add(
        BillSummaryItem(
          label: 'Due Date:',
          value: DateFormatter.toDayMonthYear(billDetails.dueDate!),
        ),
      );
    } else {
      final rawDueDate = _extractString(extra, [
        'due_date',
        'payment_due_date',
        'expiry_date',
      ]);
      if (rawDueDate != null && rawDueDate.isNotEmpty) {
        summaryItems.add(
          BillSummaryItem(label: 'Due Date:', value: rawDueDate),
        );
      }
    }

    // 3. Build itemized charges breakdown
    final List<BillBreakdownItem> breakdownItems = [];
    final amount = billDetails.amount;

    // Check if extra JSON contains explicit breakdown fields
    final double? planCharges = _extractDouble(extra, [
      'monthly_plan_charges',
      'plan_charges',
      'base_amount',
      'net_amount',
    ]);
    final double? usageCharges = _extractDouble(extra, [
      'usage_charges',
      'data_charges',
      'call_charges',
    ]);
    final double? additionalCharges = _extractDouble(extra, [
      'additional_charges',
      'other_charges',
      'surcharge',
      'late_fee',
    ]);
    final double? discounts = _extractDouble(extra, [
      'discounts',
      'discount',
      'rebate',
      'offer_discount',
    ]);
    final double? taxes = _extractDouble(extra, [
      'taxes',
      'tax',
      'gst',
      'cgst_sgst',
      'duty',
    ]);

    if (planCharges != null) {
      breakdownItems.add(
        BillBreakdownItem(label: 'Monthly Plan Charges', amount: planCharges),
      );
      breakdownItems.add(
        BillBreakdownItem(label: 'Usage Charges', amount: usageCharges ?? 0.0),
      );
      breakdownItems.add(
        BillBreakdownItem(
          label: 'Additional Charges',
          amount: additionalCharges ?? 0.0,
        ),
      );
      breakdownItems.add(
        BillBreakdownItem(
          label: 'Discounts',
          amount: discounts ?? 0.0,
          isDiscount: true,
        ),
      );
      breakdownItems.add(
        BillBreakdownItem(label: 'Taxes', amount: taxes ?? 0.0),
      );
    } else if (lowerService.contains('postpaid')) {
      // Dynamic postpaid calculation matching Image 1
      final baseAmount = double.parse((amount / 1.18).toStringAsFixed(2));
      final taxAmount = double.parse((amount - baseAmount).toStringAsFixed(2));
      breakdownItems.addAll([
        BillBreakdownItem(label: 'Monthly Plan Charges', amount: baseAmount),
        const BillBreakdownItem(label: 'Usage Charges', amount: 0.0),
        const BillBreakdownItem(label: 'Additional Charges', amount: 0.0),
        const BillBreakdownItem(
          label: 'Discounts',
          amount: 0.0,
          isDiscount: true,
        ),
        BillBreakdownItem(label: 'Taxes', amount: taxAmount),
      ]);
    } else if (lowerService.contains('loan')) {
      breakdownItems.addAll([
        BillBreakdownItem(label: 'EMI / Principal Due', amount: amount),
        const BillBreakdownItem(label: 'Late Fee / Penalties', amount: 0.0),
        const BillBreakdownItem(label: 'Additional Charges', amount: 0.0),
        const BillBreakdownItem(
          label: 'Discounts',
          amount: 0.0,
          isDiscount: true,
        ),
        const BillBreakdownItem(label: 'Taxes', amount: 0.0),
      ]);
    } else {
      // General bill breakdown (DTH, Electricity, Water, Gas, etc.)
      breakdownItems.addAll([
        BillBreakdownItem(
          label: lowerService.contains('dth')
              ? 'Monthly Plan Charges'
              : 'Bill Amount',
          amount: amount,
        ),
        const BillBreakdownItem(label: 'Usage Charges', amount: 0.0),
        const BillBreakdownItem(label: 'Additional Charges', amount: 0.0),
        const BillBreakdownItem(
          label: 'Discounts',
          amount: 0.0,
          isDiscount: true,
        ),
        const BillBreakdownItem(label: 'Taxes', amount: 0.0),
      ]);
    }

    return DynamicBillDetailsWidget(
      key: key,
      billerProfile: billerProfile,
      summaryItems: summaryItems,
      onViewPdf: onViewPdf,
      breakdownItems: breakdownItems,
      totalAmount: amount,
      onProceedToPay: onProceedToPay,
      isProcessing: isProcessing,
      ctaLabel: ctaLabel,
    );
  }

  /// Factory constructor to automatically parse and configure from a recharge plan
  /// (e.g. mobile recharge, prepaid pack, DTH pack).
  factory DynamicBillDetailsWidget.fromPlan({
    Key? key,
    required String operatorName,
    String? operatorImageUrl,
    required String mobileOrConsumerNumber,
    String? contactName,
    required double amount,
    String? validity,
    String? data,
    String? planDescription,
    VoidCallback? onChange,
    VoidCallback? onProceedToPay,
    bool isProcessing = false,
    String ctaLabel = 'Continue to Payment',
  }) {
    final String subtitle;
    if (contactName != null && contactName.trim().isNotEmpty) {
      subtitle = '$contactName · $mobileOrConsumerNumber';
    } else {
      subtitle = mobileOrConsumerNumber;
    }

    final billerProfile = BillerProfileData(
      title: operatorName,
      subtitle: subtitle,
      imageUrl: operatorImageUrl,
      fallbackIcon: Icons.cell_tower_rounded,
      onActionTap: onChange,
    );

    final List<BillSummaryItem> summaryItems = [];
    if (validity != null && validity.isNotEmpty) {
      summaryItems.add(BillSummaryItem(label: 'Validity:', value: validity));
    }
    if (data != null && data.isNotEmpty) {
      summaryItems.add(BillSummaryItem(label: 'Data Allowance:', value: data));
    }

    final baseAmount = double.parse((amount / 1.18).toStringAsFixed(2));
    final taxAmount = double.parse((amount - baseAmount).toStringAsFixed(2));

    final breakdownItems = [
      BillBreakdownItem(label: 'Recharge Plan Price', amount: baseAmount),
      const BillBreakdownItem(label: 'Usage Charges', amount: 0.0),
      const BillBreakdownItem(label: 'Additional Charges', amount: 0.0),
      const BillBreakdownItem(
        label: 'Discounts',
        amount: 0.0,
        isDiscount: true,
      ),
      BillBreakdownItem(label: 'Taxes (18% GST)', amount: taxAmount),
    ];

    return DynamicBillDetailsWidget(
      key: key,
      billerProfile: billerProfile,
      summaryTitle: 'Plan Summary',
      summaryItems: summaryItems,
      breakdownTitle: 'Bill Breakdown',
      breakdownItems: breakdownItems,
      totalAmount: amount,
      onProceedToPay: onProceedToPay,
      isProcessing: isProcessing,
      ctaLabel: ctaLabel,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF9FAFB),
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Operator / Biller Card
            BillerProfileCard(data: billerProfile),
            const SizedBox(height: 14),

            // 2. Bill Summary Card
            if (summaryItems.isNotEmpty || onViewPdf != null) ...[
              BillSummaryCard(
                title: summaryTitle,
                items: summaryItems,
                onViewPdf: onViewPdf,
                pdfActionLabel: pdfActionLabel,
              ),
              const SizedBox(height: 14),
            ],

            // 3. Bill Breakdown Card
            BillBreakdownCard(
              title: breakdownTitle,
              items: breakdownItems,
              totalAmount: totalAmount,
              totalLabel: totalLabel,
            ),
            const SizedBox(height: 24),

            // 4. Razorpay Security Assurance Badge
            PaymentSecurityBadge(
              title: securityTitle,
              subtitle: securitySubtitle,
            ),
            const SizedBox(height: 16),

            // 5. Main Action Button
            AppButton(
              label: ctaLabel,
              isLoading: isProcessing,
              onPressed: onProceedToPay,
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

/// Full-screen implementation displaying Image 1's top AppBar + Bill Details.
class BillDetailsScreen extends StatelessWidget {
  const BillDetailsScreen({
    super.key,
    required this.billDetailsWidget,
    this.title = 'Bill Details',
    this.onBack,
  });

  final DynamicBillDetailsWidget billDetailsWidget;
  final String title;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.black, size: 24),
          onPressed: onBack ?? () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          title,
          style: const TextStyle(
            color: AppColors.black,
            fontSize: 18,
            fontFamily: AppTypography.outfitBold,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(
              Icons.help_outline,
              color: AppColors.black,
              size: 24,
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const HelpSupportScreen()),
              );
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: billDetailsWidget,
    );
  }
}

String? _extractString(Map<String, dynamic> map, List<String> candidateKeys) {
  for (final key in candidateKeys) {
    final val = map[key];
    if (val != null) {
      final s = val.toString().trim();
      if (s.isNotEmpty && s != 'null') return s;
    }
  }
  return null;
}

double? _extractDouble(Map<String, dynamic> map, List<String> candidateKeys) {
  for (final key in candidateKeys) {
    final val = map[key];
    if (val != null) {
      if (val is num) return val.toDouble();
      final parsed = double.tryParse(val.toString());
      if (parsed != null) return parsed;
    }
  }
  return null;
}
