import 'package:flutter/material.dart';
import '../../../../core/constants/app_typography.dart';

/// Status of the payment receipt.
enum ReceiptStatus {
  success,
  failed,
  pending;

  static ReceiptStatus fromString(String? raw) {
    if (raw == null) return ReceiptStatus.success;
    final s = raw.toLowerCase().trim();
    if (s.contains('fail') ||
        s == '0' ||
        s.contains('cancel') ||
        s.contains('reject')) {
      return ReceiptStatus.failed;
    }
    if (s.contains('pend') ||
        s.contains('process') ||
        s.contains('wait') ||
        s.contains('in_progress')) {
      return ReceiptStatus.pending;
    }
    return ReceiptStatus.success;
  }
}

/// Redesigned Payment Receipt Card Widget with serrated bottom edge and status badge.
class PaymentReceiptWidget extends StatelessWidget {
  final ReceiptStatus receiptStatus;
  final String status;
  final String amount;
  final String toName;
  final String toSub;
  final String? refId;
  final String? orderId;
  final String? paymentId;
  final String date;
  final String? note;
  final String? type;
  final String? amountInWords;
  final String? iconUrl;
  final String? operatorCode;
  final String? paymentMethod;
  final String? consumerNumber;
  final VoidCallback? onCopyRefId;
  final VoidCallback? onCopyOrderId;
  final VoidCallback? onCopyPaymentId;
  final VoidCallback? onContactSupport;

  const PaymentReceiptWidget({
    super.key,
    this.receiptStatus = ReceiptStatus.success,
    required this.status,
    required this.amount,
    required this.toName,
    required this.toSub,
    this.refId,
    this.orderId,
    this.paymentId,
    required this.date,
    this.note,
    this.type,
    this.amountInWords,
    this.iconUrl,
    this.operatorCode,
    this.paymentMethod,
    this.consumerNumber,
    this.onCopyRefId,
    this.onCopyOrderId,
    this.onCopyPaymentId,
    this.onContactSupport,
  });

  ReceiptStatus get _effectiveStatus {
    if (receiptStatus != ReceiptStatus.success) return receiptStatus;
    return ReceiptStatus.fromString(status);
  }

  String _formatAmount(String raw) {
    String clean = raw.replaceAll('₹', '').replaceAll(',', '').trim();
    double? parsed = double.tryParse(clean);
    if (parsed != null) {
      return "₹${parsed.toStringAsFixed(2)}";
    }
    return raw.startsWith('₹') ? raw : "₹$raw";
  }

  String _formatMaskedMobile(String raw) {
    String digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.length >= 10) {
      String last10 = digits.substring(digits.length - 10);
      return "+91 ${last10.substring(0, 2)}XXXXXX${last10.substring(8)}";
    }
    if (raw.trim().isNotEmpty) return raw;
    return "+91 98XXXXXX42";
  }

  String _getServiceTitle(ReceiptStatus currentStatus) {
    String service = "Recharge";
    if (type != null && type!.isNotEmpty) {
      String t = type!.toLowerCase();
      if (t.contains("elect")) {
        service = "Electricity";
      } else if (t.contains("dth")) {
        service = "DTH";
      } else if (t.contains("postpaid")) {
        service = "Postpaid";
      } else if (t.contains("bill") ||
          t.contains("water") ||
          t.contains("gas")) {
        service = "Bill Payment";
      }
    }

    switch (currentStatus) {
      case ReceiptStatus.success:
        return "$service Successful!";
      case ReceiptStatus.failed:
        return "$service Failed";
      case ReceiptStatus.pending:
        return "$service Pending";
    }
  }

  String _getSubtitle(ReceiptStatus currentStatus) {
    switch (currentStatus) {
      case ReceiptStatus.success:
        return "Your mobile recharge has been completed successfully.";
      case ReceiptStatus.failed:
        return "Your recharge couldn't be completed. Check your payment status before trying again.";
      case ReceiptStatus.pending:
        return "Your recharge is being processed. We'll update you once the payment status is confirmed.";
    }
  }

  @override
  Widget build(BuildContext context) {
    final effectiveStatus = _effectiveStatus;
    final formattedAmount = _formatAmount(amount);

    String displayOperator = toName.isNotEmpty ? toName : "Airtel Prepaid";
    String displayMobile =
        consumerNumber ?? toSub.replaceAll(RegExp(r'[^0-9+]'), '');
    displayMobile = _formatMaskedMobile(displayMobile);

    String effectiveTxnId = (paymentId != null && paymentId!.trim().isNotEmpty)
        ? paymentId!
        : (orderId != null && orderId!.trim().isNotEmpty)
        ? orderId!
        : "JGPXXXXXXXX";

    String effectiveMethod =
        (paymentMethod != null && paymentMethod!.trim().isNotEmpty)
        ? paymentMethod!.toUpperCase()
        : "UPI";

    return Container(
      width: double.infinity,
      color: const Color(0xffF4F5F7),
      padding: const EdgeInsets.only(top: 8.0, bottom: 20.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── 1. Status Icon Header ──────────────────────────────────────────
          _buildStatusIcon(effectiveStatus),
          const SizedBox(height: 16),

          // ── 2. Title & Subtitle ───────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Column(
              children: [
                Text(
                  _getServiceTitle(effectiveStatus),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
                    fontFamily: AppTypography.outfitBold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  _getSubtitle(effectiveStatus),
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF64748B),
                    fontFamily: AppTypography.outfitRegular,
                    height: 1.35,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // ── 3. Transaction Details Card with Serrated Bottom ───────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Stack(
              children: [
                // Soft shadow matching card path
                Positioned.fill(
                  child: CustomPaint(
                    painter: SerratedTicketShadowPainter(
                      clipper: SerratedTicketClipper(
                        triangleWidth: 12.0,
                        triangleHeight: 7.0,
                        borderRadius: 16.0,
                      ),
                      shadowColor: Colors.black.withValues(alpha: 0.05),
                      elevation: 8.0,
                    ),
                  ),
                ),
                ClipPath(
                  clipper: SerratedTicketClipper(
                    triangleWidth: 12.0,
                    triangleHeight: 7.0,
                    borderRadius: 16.0,
                  ),
                  child: Container(
                    width: double.infinity,
                    color: Colors.white,
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Transaction Details",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F172A),
                            fontFamily: AppTypography.outfitBold,
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Operator row
                        _buildDetailRow(
                          label: "Operator:",
                          value: displayOperator,
                        ),

                        // Mobile Number row
                        _buildDetailRow(label: "Number:", value: displayMobile),

                        // Recharge Date row
                        _buildDetailRow(
                          label: "Recharge Date:",
                          value: date.isNotEmpty ? date : "12 Oct 2026",
                        ),

                        // Transaction ID row
                        _buildDetailRow(
                          label: "Transaction ID:",
                          value: effectiveTxnId,
                          onCopy: onCopyPaymentId ?? onCopyOrderId,
                        ),

                        // Payment Method row
                        _buildDetailRow(
                          label: "Payment Method:",
                          value: effectiveMethod,
                        ),

                        // Payment Status row with Pill Badge
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6.0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                "Payment Status",
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF64748B),
                                  fontFamily: AppTypography.outfitRegular,
                                ),
                              ),
                              _buildStatusPill(effectiveStatus),
                            ],
                          ),
                        ),

                        const SizedBox(height: 12),

                        // Amount row
                        Padding(
                          padding: const EdgeInsets.only(top: 8.0, bottom: 4.0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                "Amount:",
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF0F172A),
                                  fontFamily: AppTypography.outfitBold,
                                ),
                              ),
                              Text(
                                formattedAmount,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0F172A),
                                  fontFamily: AppTypography.outfitBold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ── 4. Need Help? Banner ──────────────────────────────────────────
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16.0),
            padding: const EdgeInsets.symmetric(
              horizontal: 14.0,
              vertical: 12.0,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFDBEAFE), width: 1),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 1.0),
                  child: Icon(
                    Icons.info_rounded,
                    color: Color(0xFF2563EB),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Need Help?",
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1E293B),
                          fontFamily: AppTypography.outfitBold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      RichText(
                        text: TextSpan(
                          text: "Bill not updated yet? ",
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF64748B),
                            fontFamily: AppTypography.outfitRegular,
                          ),
                          children: [
                            WidgetSpan(
                              alignment: PlaceholderAlignment.baseline,
                              baseline: TextBaseline.alphabetic,
                              child: GestureDetector(
                                onTap: onContactSupport,
                                child: const Text(
                                  "Contact support",
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF475569),
                                    decoration: TextDecoration.underline,
                                    fontWeight: FontWeight.w500,
                                    fontFamily: AppTypography.outfitMedium,
                                  ),
                                ),
                              ),
                            ),
                            const TextSpan(text: " for assistance."),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Helper Widgets ────────────────────────────────────────────────────────

  Widget _buildStatusIcon(ReceiptStatus status) {
    switch (status) {
      case ReceiptStatus.success:
        return Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: const Color(0xFFE8FAF5),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFF99E6D8), width: 1.2),
          ),
          padding: const EdgeInsets.all(5),
          child: CustomPaint(
            painter: DashedRectPainter(
              color: const Color(0xFF10B981),
              strokeWidth: 1.2,
              gap: 3.0,
              dashWidth: 4.0,
              radius: 8.0,
            ),
            child: Center(
              child: Container(
                width: 34,
                height: 34,
                decoration: const BoxDecoration(
                  color: Color(0xFF22C55E),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
            ),
          ),
        );

      case ReceiptStatus.failed:
        return Container(
          width: 64,
          height: 64,
          decoration: const BoxDecoration(
            color: Color(0xFFFDE8E8),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                color: Color(0xFFEF4444),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.close_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
          ),
        );

      case ReceiptStatus.pending:
        return Container(
          width: 64,
          height: 64,
          decoration: const BoxDecoration(
            color: Color(0xFFFEF3C7),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                color: Color(0xFFF59E0B),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.access_time_filled_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
        );
    }
  }

  Widget _buildStatusPill(ReceiptStatus status) {
    switch (status) {
      case ReceiptStatus.success:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFFDCFCE7),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.check_circle_rounded,
                color: Color(0xFF16A34A),
                size: 14,
              ),
              SizedBox(width: 4),
              Text(
                "Successful",
                style: TextStyle(
                  color: Color(0xFF16A34A),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  fontFamily: AppTypography.outfitMedium,
                ),
              ),
            ],
          ),
        );

      case ReceiptStatus.failed:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFFFEE2E2),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cancel_rounded, color: Color(0xFFDC2626), size: 14),
              SizedBox(width: 4),
              Text(
                "Failed",
                style: TextStyle(
                  color: Color(0xFFDC2626),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  fontFamily: AppTypography.outfitMedium,
                ),
              ),
            ],
          ),
        );

      case ReceiptStatus.pending:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFFFEF3C7),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.access_time_filled_rounded,
                color: Color(0xFFD97706),
                size: 14,
              ),
              SizedBox(width: 4),
              Text(
                "Pending",
                style: TextStyle(
                  color: Color(0xFFD97706),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  fontFamily: AppTypography.outfitMedium,
                ),
              ),
            ],
          ),
        );
    }
  }

  Widget _buildDetailRow({
    required String label,
    required String value,
    VoidCallback? onCopy,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF64748B),
              fontFamily: AppTypography.outfitRegular,
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: GestureDetector(
              onTap: onCopy,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      value,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF0F172A),
                        fontFamily: AppTypography.outfitMedium,
                      ),
                      textAlign: TextAlign.end,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (onCopy != null) ...[
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.copy_rounded,
                      size: 13,
                      color: Color(0xFF94A3B8),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Custom Clipper creating a smooth top rounded card with symmetrical jagged / sawtooth teeth at the bottom.
class SerratedTicketClipper extends CustomClipper<Path> {
  final double triangleWidth;
  final double triangleHeight;
  final double borderRadius;

  SerratedTicketClipper({
    this.triangleWidth = 12.0,
    this.triangleHeight = 7.0,
    this.borderRadius = 16.0,
  });

  @override
  Path getClip(Size size) {
    final path = Path();
    // Top-left rounded corner
    path.moveTo(0, borderRadius);
    path.quadraticBezierTo(0, 0, borderRadius, 0);
    // Top horizontal edge
    path.lineTo(size.width - borderRadius, 0);
    // Top-right rounded corner
    path.quadraticBezierTo(size.width, 0, size.width, borderRadius);
    // Right vertical edge down to base of teeth
    path.lineTo(size.width, size.height - triangleHeight);

    // Compute symmetrical teeth across width
    final double availableWidth = size.width;
    final int count = (availableWidth / triangleWidth).round().clamp(1, 100);
    final double step = availableWidth / count;

    for (int i = 0; i < count; i++) {
      final double rightX = size.width - (i * step);
      final double leftX = size.width - ((i + 1) * step);
      final double midX = (rightX + leftX) / 2;
      path.lineTo(midX, size.height);
      path.lineTo(leftX, size.height - triangleHeight);
    }

    // Left vertical edge back up to top-left corner
    path.lineTo(0, borderRadius);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

/// Shadow painter that projects shadow through the exact clipper shape.
class SerratedTicketShadowPainter extends CustomPainter {
  final CustomClipper<Path> clipper;
  final Color shadowColor;
  final double elevation;

  SerratedTicketShadowPainter({
    required this.clipper,
    required this.shadowColor,
    required this.elevation,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final path = clipper.getClip(size);
    canvas.drawShadow(path, shadowColor, elevation, true);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Custom Painter for dashed rounded rectangle border.
class DashedRectPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double gap;
  final double dashWidth;
  final double radius;

  DashedRectPainter({
    this.color = const Color(0xFF10B981),
    this.strokeWidth = 1.2,
    this.gap = 3.0,
    this.dashWidth = 4.0,
    this.radius = 8.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);

    final pathMetrics = path.computeMetrics();
    for (final metric in pathMetrics) {
      double distance = 0.0;
      while (distance < metric.length) {
        final len = (distance + dashWidth < metric.length)
            ? dashWidth
            : metric.length - distance;
        final extractPath = metric.extractPath(distance, distance + len);
        canvas.drawPath(extractPath, paint);
        distance += dashWidth + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Custom painter for horizontal dashed divider line.
class DashedLinePainter extends CustomPainter {
  final Color color;
  final double dashWidth;
  final double dashSpace;

  DashedLinePainter({
    this.color = const Color(0xFFCBD5E1),
    this.dashWidth = 5.0,
    this.dashSpace = 3.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    double startX = 0;
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    while (startX < size.width) {
      canvas.drawLine(Offset(startX, 0), Offset(startX + dashWidth, 0), paint);
      startX += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
