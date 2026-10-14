import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:jigrotech/core/mixins/ui_feedback_mixin.dart';
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../help_support/presentation/screens/help_support_screen.dart';
import '../../../history/presentation/widgets/payment_receipt_widget.dart';

/// Arguments for navigating to [PaymentSuccessScreen].
class PaymentSuccessArgs {
  const PaymentSuccessArgs({
    required this.serviceName,
    required this.providerName,
    required this.consumerNumber,
    required this.amount,
    required this.transactionId,
    this.orderId,
    this.billMonth,
    this.paidVia,
    this.opcode,
    this.status = 'success',
  });

  final String serviceName;
  final String providerName;
  final String consumerNumber;
  final String amount;
  final String transactionId;
  final String? orderId;
  final String? billMonth;
  final String? paidVia;
  final String? opcode;
  final String? status;
}

/// Redesigned Payment Success Screen matching the new receipt UI.
class PaymentSuccessScreen extends StatefulWidget {
  const PaymentSuccessScreen({super.key, required this.args});

  final PaymentSuccessArgs args;

  @override
  State<PaymentSuccessScreen> createState() => _PaymentSuccessScreenState();
}

class _PaymentSuccessScreenState extends State<PaymentSuccessScreen>
    with UiFeedbackMixin {
  bool _isGeneratingPdf = false;
  late ReceiptStatus _status;

  @override
  void initState() {
    super.initState();
    HapticFeedback.heavyImpact();
    _status = ReceiptStatus.fromString(widget.args.status);
  }

  String _formattedDate() {
    return DateFormat('d MMM yyyy').format(DateTime.now());
  }

  String _effectiveTxnId() {
    if (widget.args.transactionId.isNotEmpty) {
      return widget.args.transactionId;
    }
    final rand = Random().nextInt(999999999);
    return 'JGP$rand';
  }

  Future<File> _generatePdfReceipt(
    String txnId,
    String dateTime,
    String paidVia,
  ) async {
    final pdf = pw.Document();
    final String amountStr =
        double.tryParse(widget.args.amount)?.toStringAsFixed(2) ??
        widget.args.amount;

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.symmetric(horizontal: 40, vertical: 30),
        build: (pw.Context context) {
          return pw.Center(
            child: pw.Container(
              width: 440,
              padding: const pw.EdgeInsets.all(24),
              decoration: pw.BoxDecoration(
                color: PdfColor.fromHex('#FFFFFF'),
                borderRadius: pw.BorderRadius.circular(16),
                border: pw.Border.all(
                  color: PdfColor.fromHex('#E2E8F0'),
                  width: 1,
                ),
              ),
              child: pw.Column(
                mainAxisSize: pw.MainAxisSize.min,
                children: [
                  pw.Container(
                    width: 56,
                    height: 56,
                    decoration: pw.BoxDecoration(
                      shape: pw.BoxShape.circle,
                      color: PdfColor.fromHex('#FAF5FF'),
                      border: pw.Border.all(
                        color: PdfColor.fromHex('#8C2AC4'),
                        width: 2.5,
                      ),
                    ),
                    alignment: pw.Alignment.center,
                    child: pw.Text(
                      '✓',
                      style: pw.TextStyle(
                        fontSize: 26,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColor.fromHex('#8C2AC4'),
                      ),
                    ),
                  ),
                  pw.SizedBox(height: 12),
                  pw.Text(
                    'Payment Successful!',
                    style: pw.TextStyle(
                      fontSize: 20,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColor.fromHex('#0F172A'),
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'Your payment has been completed successfully.',
                    style: pw.TextStyle(
                      fontSize: 11,
                      color: PdfColor.fromHex('#64748B'),
                    ),
                    textAlign: pw.TextAlign.center,
                  ),
                  pw.SizedBox(height: 16),
                  pw.Divider(
                    borderStyle: pw.BorderStyle.dashed,
                    color: PdfColor.fromHex('#CBD5E1'),
                    thickness: 1,
                  ),
                  pw.SizedBox(height: 16),
                  _pdfDetailRow('Operator / Biller', widget.args.providerName),
                  _pdfDetailRow(
                    'Consumer / Mobile',
                    widget.args.consumerNumber,
                  ),
                  _pdfDetailRow('Recharge Date', dateTime),
                  _pdfDetailRow('Transaction ID', txnId),
                  _pdfDetailRow('Payment Method', paidVia),
                  _pdfDetailRow('Amount', 'INR $amountStr'),
                  _pdfDetailRow('Payment Status', 'SUCCESS'),
                  pw.SizedBox(height: 16),
                  pw.Container(
                    width: double.infinity,
                    padding: const pw.EdgeInsets.all(10),
                    decoration: pw.BoxDecoration(
                      color: PdfColor.fromHex('#FAF5FF'),
                      borderRadius: pw.BorderRadius.circular(8),
                    ),
                    child: pw.Text(
                      'This is an electronically generated receipt from JigroPay.',
                      style: pw.TextStyle(
                        fontSize: 9,
                        color: PdfColor.fromHex('#6B21A8'),
                      ),
                      textAlign: pw.TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    final outputDir = await getApplicationDocumentsDirectory();
    final file = File('${outputDir.path}/JigroPay_Receipt_$txnId.pdf');
    await file.writeAsBytes(await pdf.save());
    return file;
  }

  pw.Widget _pdfDetailRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 4),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(
              color: PdfColor.fromHex('#64748B'),
              fontSize: 11,
            ),
          ),
          pw.Text(
            value.isNotEmpty ? value : '-',
            style: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              color: PdfColor.fromHex('#0F172A'),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _shareReceipt(
    String txnId,
    String dateTime,
    String paidVia,
  ) async {
    setState(() => _isGeneratingPdf = true);
    try {
      final file = await _generatePdfReceipt(txnId, dateTime, paidVia);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          text:
              'JigroPay Receipt - ${widget.args.serviceName} Payment of INR ${widget.args.amount}',
        ),
      );
    } catch (e) {
      showErrorToast('Error sharing receipt: $e');
    } finally {
      if (mounted) setState(() => _isGeneratingPdf = false);
    }
  }

  Future<void> _downloadReceipt(
    String txnId,
    String dateTime,
    String paidVia,
  ) async {
    setState(() => _isGeneratingPdf = true);
    try {
      final file = await _generatePdfReceipt(txnId, dateTime, paidVia);
      await OpenFile.open(file.path);
      showSuccessToast('Receipt downloaded successfully');
    } catch (e) {
      showErrorToast('Error opening receipt: $e');
    } finally {
      if (mounted) setState(() => _isGeneratingPdf = false);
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
    final String txnId = _effectiveTxnId();
    final String dateTime = _formattedDate();
    final String paidVia = widget.args.paidVia ?? 'UPI';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go('/dashboard');
      },
      child: Scaffold(
        backgroundColor: const Color(0xffF4F5F7),
        appBar: AppBar(
          backgroundColor: const Color(0xffF4F5F7),
          elevation: 0,
          centerTitle: true,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Color(0xFF1E293B), size: 22),
            onPressed: () => context.go('/dashboard'),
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
              icon: _isGeneratingPdf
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
              onPressed: _isGeneratingPdf
                  ? null
                  : () => _shareReceipt(txnId, dateTime, paidVia),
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
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: PaymentReceiptWidget(
                    receiptStatus: _status,
                    status: _status == ReceiptStatus.success
                        ? "Success"
                        : _status == ReceiptStatus.failed
                            ? "Failed"
                            : "Pending",
                    amount: widget.args.amount,
                    toName: widget.args.providerName,
                    toSub: widget.args.consumerNumber,
                    consumerNumber: widget.args.consumerNumber,
                    paymentId: txnId,
                    orderId: widget.args.orderId,
                    date: dateTime,
                    type: widget.args.serviceName,
                    paymentMethod: paidVia,
                    onContactSupport: _openHelpSupport,
                  ),
                ),
              ),

              // Bottom buttons
              Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                decoration: const BoxDecoration(
                  color: Color(0xffF4F5F7),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            backgroundColor: Colors.white,
                            side: const BorderSide(
                              color: Color(0xFFE2E8F0),
                              width: 1.2,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 0,
                          ),
                          onPressed: _isGeneratingPdf
                              ? null
                              : () => _downloadReceipt(txnId, dateTime, paidVia),
                          child: const Text(
                            "Download Receipt",
                            style: TextStyle(
                              color: Color(0xFF334155),
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              fontFamily: AppTypography.outfitBold,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () => context.go('/dashboard'),
                          child: const Text(
                            "Done",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              fontFamily: AppTypography.outfitBold,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
