import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../core/mixins/safe_set_state_mixin.dart';
import '../../../../core/mixins/ui_feedback_mixin.dart';
import '../../../help_support/presentation/screens/help_support_screen.dart';
import '../../data/models/transaction_model.dart';
import '../widgets/payment_receipt_widget.dart';

class PaymentDetailsScreen extends StatefulWidget {
  final Map<String, dynamic>? transactionData;
  final ReceiptStatus? initialStatus;

  const PaymentDetailsScreen({
    super.key,
    this.transactionData,
    this.initialStatus,
  });

  @override
  State<PaymentDetailsScreen> createState() => _PaymentDetailsScreenState();
}

class _PaymentDetailsScreenState extends State<PaymentDetailsScreen>
    with SafeSetStateMixin, UiFeedbackMixin {
  final GlobalKey _receiptKey = GlobalKey();
  bool _isSharing = false;
  late ReceiptStatus _activeStatus;

  @override
  void initState() {
    super.initState();
    if (widget.initialStatus != null) {
      _activeStatus = widget.initialStatus!;
    } else {
      final tx = TransactionModel.fromJson(widget.transactionData ?? {});
      if (tx.isFailed) {
        _activeStatus = ReceiptStatus.failed;
      } else if (tx.isPending) {
        _activeStatus = ReceiptStatus.pending;
      } else {
        _activeStatus = ReceiptStatus.success;
      }
    }
  }

  void _copyToClipboard(String value, String label) {
    if (value.trim().isEmpty) return;
    Clipboard.setData(ClipboardData(text: value));
    showSuccessToast("$label copied to clipboard");
  }

  String _formatAmount(double amount) {
    if (amount <= 0) return "₹349.00";
    return "₹${amount.toStringAsFixed(2)}";
  }

  String _formatDate(dynamic rawDate) {
    if (rawDate == null || rawDate.toString().isEmpty) {
      return DateFormat('d MMM yyyy').format(DateTime.now());
    }
    try {
      DateTime? parsed = DateTime.tryParse(rawDate.toString().trim());
      if (parsed != null) {
        return DateFormat('d MMM yyyy').format(parsed.toLocal());
      }
    } catch (_) {}
    return DateFormat('d MMM yyyy').format(DateTime.now());
  }

  Future<void> _shareReceiptImage(String toName) async {
    if (_isSharing) return;
    safeSetState(() => _isSharing = true);

    try {
      await Future.delayed(const Duration(milliseconds: 100));
      final boundary =
          _receiptKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;

      if (boundary == null) {
        showErrorToast("Failed to render receipt image");
        return;
      }

      ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      ByteData? byteData = await image.toByteData(
        format: ui.ImageByteFormat.png,
      );

      if (byteData == null) {
        showErrorToast("Failed to process receipt image");
        return;
      }

      final Uint8List pngBytes = byteData.buffer.asUint8List();
      final tempDir = await getTemporaryDirectory();
      final String fileName =
          "jigropay_receipt_${DateTime.now().millisecondsSinceEpoch}.png";
      final File imgFile = File('${tempDir.path}/$fileName');
      await imgFile.writeAsBytes(pngBytes);

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(imgFile.path)],
          text: "JigroPay Payment Receipt - $toName",
          subject: "JigroPay Payment Receipt - $toName",
        ),
      );
    } catch (e) {
      showErrorToast("Error sharing receipt: $e");
    } finally {
      safeSetState(() => _isSharing = false);
    }
  }

  void _openHelpSupport() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const HelpSupportScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.transactionData ?? {};
    final tx = TransactionModel.fromJson(item);

    double numericAmount = tx.amount;
    String formattedAmountStr = _formatAmount(numericAmount);

    String consumerNo = tx.number ?? "";
    String categoryName = tx.categoryName ?? tx.operator ?? "";
    String toName = categoryName.isNotEmpty ? categoryName : "Airtel Prepaid";
    String formattedDate = _formatDate(tx.createdAt);
    String type = tx.displayType.isNotEmpty ? tx.displayType : "Recharge";

    String paymentId = tx.displayPaymentId.isNotEmpty
        ? tx.displayPaymentId
        : tx.txnId ?? "JGPXXXXXXXX";
    String orderId = tx.displayOrderId;
    String method = tx.razorpayResponse?.method ?? "UPI";

    return Scaffold(
      backgroundColor: const Color(0xffF4F5F7),
      appBar: AppBar(
        backgroundColor: const Color(0xffF4F5F7),
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back,
            color: Color(0xFF1E293B),
            size: 22,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "Payment Details",
          style: TextStyle(
            color: Color(0xFF1E293B),
            fontSize: 18,
            fontWeight: FontWeight.w700,
            fontFamily: AppTypography.outfitBold,
          ),
        ),
        actions: [
          IconButton(
            icon: _isSharing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator.adaptive(strokeWidth: 2),
                  )
                : const Icon(
                    Icons.share_outlined,
                    color: Color(0xFF1E293B),
                    size: 22,
                  ),
            onPressed: _isSharing ? null : () => _shareReceiptImage(toName),
          ),
          IconButton(
            icon: const Icon(
              Icons.help_outline_rounded,
              color: Color(0xFF1E293B),
              size: 22,
            ),
            onPressed: _openHelpSupport,
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // ── Interactive State Switcher for Reviewing all 3 Designs ────────
            // _buildStatePreviewSelector(),

            // ── Scrollable Receipt Content ───────────────────────────────────
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: RepaintBoundary(
                  key: _receiptKey,
                  child: PaymentReceiptWidget(
                    receiptStatus: _activeStatus,
                    status: _activeStatus == ReceiptStatus.success
                        ? "Success"
                        : _activeStatus == ReceiptStatus.failed
                        ? "Failed"
                        : "Pending",
                    amount: formattedAmountStr,
                    toName: toName,
                    toSub: consumerNo.isNotEmpty
                        ? consumerNo
                        : "+91 98XXXXXX42",
                    consumerNumber: consumerNo,
                    paymentId: paymentId,
                    orderId: orderId,
                    date: formattedDate,
                    type: type,
                    paymentMethod: method,
                    onContactSupport: _openHelpSupport,
                    onCopyPaymentId: () =>
                        _copyToClipboard(paymentId, "Transaction ID"),
                    onCopyOrderId: orderId.isNotEmpty
                        ? () => _copyToClipboard(orderId, "Order ID")
                        : null,
                  ),
                ),
              ),
            ),

            // ── Bottom Action Buttons ─────────────────────────────────────────
            _buildBottomActionButtons(),
          ],
        ),
      ),
    );
  }

  /// Segmented control at the top to easily preview the 3 design variations.
  // Widget _buildStatePreviewSelector() {
  //   return Container(
  //     margin: const EdgeInsets.fromLTRB(16, 4, 16, 10),
  //     padding: const EdgeInsets.all(4),
  //     decoration: BoxDecoration(
  //       color: Colors.white,
  //       borderRadius: BorderRadius.circular(12),
  //       border: Border.all(color: const Color(0xFFE2E8F0)),
  //     ),
  //     child: Row(
  //       children: [
  //         _buildPreviewTab(
  //           label: "Successful",
  //           status: ReceiptStatus.success,
  //           activeColor: const Color(0xFF16A34A),
  //           activeBg: const Color(0xFFDCFCE7),
  //         ),
  //         _buildPreviewTab(
  //           label: "Failed",
  //           status: ReceiptStatus.failed,
  //           activeColor: const Color(0xFFDC2626),
  //           activeBg: const Color(0xFFFEE2E2),
  //         ),
  //         _buildPreviewTab(
  //           label: "Pending",
  //           status: ReceiptStatus.pending,
  //           activeColor: const Color(0xFFD97706),
  //           activeBg: const Color(0xFFFEF3C7),
  //         ),
  //       ],
  //     ),
  //   );
  // }

  // Widget _buildPreviewTab({
  //   required String label,
  //   required ReceiptStatus status,
  //   required Color activeColor,
  //   required Color activeBg,
  // }) {
  //   final isSelected = _activeStatus == status;
  //   return Expanded(
  //     child: GestureDetector(
  //       behavior: HitTestBehavior.opaque,
  //       onTap: () => safeSetState(() => _activeStatus = status),
  //       child: AnimatedContainer(
  //         duration: const Duration(milliseconds: 200),
  //         padding: const EdgeInsets.symmetric(vertical: 7),
  //         decoration: BoxDecoration(
  //           color: isSelected ? activeBg : Colors.transparent,
  //           borderRadius: BorderRadius.circular(8),
  //         ),
  //         alignment: Alignment.center,
  //         child: Text(
  //           label,
  //           style: TextStyle(
  //             fontSize: 12.5,
  //             fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
  //             color: isSelected ? activeColor : const Color(0xFF64748B),
  //             fontFamily: isSelected
  //                 ? AppTypography.outfitBold
  //                 : AppTypography.outfitMedium,
  //           ),
  //         ),
  //       ),
  //     ),
  //   );
  // }

  /// Fixed bottom action buttons tailored for each status state.
  Widget _buildBottomActionButtons() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: const BoxDecoration(color: Color(0xffF4F5F7)),
      child: switch (_activeStatus) {
        ReceiptStatus.success => Row(
          children: [
            Expanded(
              child: _buildSecondaryButton(
                label: "Download Receipt",
                onPressed: () => _shareReceiptImage("Airtel Prepaid"),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildPrimaryButton(
                label: "Done",
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ],
        ),
        ReceiptStatus.failed => Row(
          children: [
            Expanded(
              child: _buildSecondaryButton(
                label: "Back to Bills",
                onPressed: () => Navigator.pop(context),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildPrimaryButton(
                label: "Check Status",
                onPressed: () {
                  showLoadingToast("Checking latest status...");
                },
              ),
            ),
          ],
        ),
        ReceiptStatus.pending => Row(
          children: [
            Expanded(
              child: _buildSecondaryButton(
                label: "Back to Home",
                onPressed: () => Navigator.pop(context),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildPrimaryButton(
                label: "Check Status",
                onPressed: () {
                  showLoadingToast("Refreshing payment status...");
                },
              ),
            ),
          ],
        ),
      },
    );
  }

  Widget _buildSecondaryButton({
    required String label,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      height: 48,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          side: const BorderSide(color: Color(0xFFE2E8F0), width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 0,
        ),
        onPressed: onPressed,
        child: Text(
          label,
          style: const TextStyle(
            color: Color(0xFF334155),
            fontSize: 14,
            fontWeight: FontWeight.w600,
            fontFamily: AppTypography.outfitBold,
          ),
        ),
      ),
    );
  }

  Widget _buildPrimaryButton({
    required String label,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      height: 48,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        onPressed: onPressed,
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w600,
            fontFamily: AppTypography.outfitBold,
          ),
        ),
      ),
    );
  }
}
