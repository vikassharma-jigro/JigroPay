import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:jigrotech/core/constants/app_assets.dart';
import 'package:jigrotech/core/constants/app_endpoints.dart';
import 'package:jigrotech/core/mixins/safe_set_state_mixin.dart';
import 'package:jigrotech/core/mixins/ui_feedback_mixin.dart';
import 'package:jigrotech/core/utils/input_validators.dart';
import 'package:jigrotech/features/bill_payments/presentation/widgets/loading_widgets.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/bill_details_widget.dart';
import '../../../../core/widgets/empty_state_widget.dart';
import '../../../../core/widgets/loading_overlay.dart';
import '../../../help_support/presentation/screens/help_support_screen.dart';
import '../../data/models/bill_details_model.dart';
import '../../data/models/biller_model.dart';
import '../../data/repositories/bill_payment_repository_impl.dart';
import '../../domain/usecases/fetch_bill_details_usecase.dart';
import '../../domain/usecases/fetch_billers_usecase.dart';
import '../../domain/usecases/pay_bill_usecase.dart';
import '../../../recharge/presentation/screens/payment_success_screen.dart';
import '../../../recharge/presentation/widgets/plan_card_widget.dart';
import '../../../recharge/presentation/widgets/plan_category_tabs_widget.dart';
import '../../../recharge/presentation/widgets/plan_details_bottom_sheet.dart';
import '../cubit/bill_payment_cubit.dart';
import '../cubit/bill_payment_state.dart';

class GenericBillPaymentScreen extends StatelessWidget {
  const GenericBillPaymentScreen({
    super.key,
    required this.serviceType,
    required this.title,
    this.accountNumberLabel = 'Consumer Number',
    this.accountNumberHint = 'Enter consumer / account number',
  });

  final String serviceType;
  final String title;
  final String accountNumberLabel;
  final String accountNumberHint;

  @override
  Widget build(BuildContext context) {
    final repo = BillPaymentRepositoryImpl();
    return BlocProvider(
      create: (context) => BillPaymentCubit(
        fetchBillersUseCase: FetchBillersUseCase(repo),
        fetchBillDetailsUseCase: FetchBillDetailsUseCase(repo),
        payBillUseCase: PayBillUseCase(repo),
      )..loadBillers(serviceType: serviceType),
      child: _GenericBillPaymentView(
        serviceType: serviceType,
        title: title,
        accountNumberLabel: accountNumberLabel,
        accountNumberHint: accountNumberHint,
      ),
    );
  }
}

class _GenericBillPaymentView extends StatefulWidget {
  const _GenericBillPaymentView({
    required this.serviceType,
    required this.title,
    required this.accountNumberLabel,
    required this.accountNumberHint,
  });

  final String serviceType;
  final String title;
  final String accountNumberLabel;
  final String accountNumberHint;

  @override
  State<_GenericBillPaymentView> createState() =>
      _GenericBillPaymentViewState();
}

class _GenericBillPaymentViewState extends State<_GenericBillPaymentView>
    with UiFeedbackMixin, SafeSetStateMixin {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _consumerNumberController =
      TextEditingController();
  final TextEditingController _mobileController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _dobController = TextEditingController();

  BillerModel? _selectedBiller;

  bool get isPrepaid => widget.serviceType.toLowerCase().contains('prepaid');
  bool get isPostpaid => widget.serviceType.toLowerCase().contains('postpaid');
  bool get isElectricity =>
      widget.serviceType.toLowerCase().contains('electricity');
  bool get isDTH => widget.serviceType.toLowerCase().contains('dth');
  bool get isWater => widget.serviceType.toLowerCase().contains('water');
  bool get isLPG => widget.serviceType.toLowerCase().contains('lpg');
  bool get isGas => widget.serviceType.toLowerCase().contains('gas');
  bool get isBroadband =>
      widget.serviceType.toLowerCase().contains('broadband');
  bool get isFastTag => widget.serviceType.toLowerCase().contains('fastag');
  bool get isLoan => widget.serviceType.toLowerCase().contains('loan');
  bool get isLIC => widget.serviceType.toLowerCase().contains('lic');

  @override
  void dispose() {
    _searchController.dispose();
    _consumerNumberController.dispose();
    _mobileController.dispose();
    _emailController.dispose();
    _dobController.dispose();
    super.dispose();
  }

  /// Select DOB
  Future<void> _selectDateOfBirth(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(now.year - 25, now.month, now.day),
      firstDate: DateTime(1920),
      lastDate: now,
    );

    if (picked != null) {
      // Format as DD-MM-YYYY (or YYYY-MM-DD based on your API requirements)
      final day = picked.day.toString().padLeft(2, '0');
      final month = picked.month.toString().padLeft(2, '0');
      final year = picked.year.toString();

      safeSetState(() {
        _dobController.text = '$day/$month/$year'; // e.g. 15-08-1995
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<BillPaymentCubit, BillPaymentState>(
      listener: (context, state) {
        if (state is BillPaymentSuccess) {
          context.go(
            '/payment-success',
            extra: PaymentSuccessArgs(
              serviceName: widget.title,
              providerName: _selectedBiller?.name ?? widget.title,
              consumerNumber: _consumerNumberController.text.trim(),
              amount: state.amount.toStringAsFixed(2),
              transactionId: state.verifyResult.transactionId ?? '',
              orderId:
                  state.verifyResult.refId ?? state.verifyResult.rechargeId,
              paidVia: 'Razorpay',
            ),
          );
        } else if (state is BillPaymentError) {
          final message = state.message.toLowerCase();
          final isNoBill =
              message.contains('no bill due') ||
              message.contains('already paid') ||
              message.contains('payment received for the billing period');

          if (!isNoBill) {
            final isPostpaid = widget.serviceType.toLowerCase() == 'postpaid';

            if (isPostpaid && message.contains('prepaid')) {
              showInfoToast(
                'Number belongs to prepaid. Redirecting to Mobile Recharge...',
              );
              Future.delayed(const Duration(seconds: 2), () {
                safeSetState(() => context.go('/mobile-recharge'));
              });
            }
            showErrorToast(state.message);
          }
        }
      },
      builder: (context, state) {
        final isProcessing = state is BillPaymentProcessing;
        final canPop =
            state is! BillFetched &&
            state is! DthPlanFetched &&
            _selectedBiller == null;

        return PopScope(
          canPop: canPop,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            _handleBack(state);
          },
          child: LoadingOverlay(
            isLoading: isProcessing,
            message: state is BillPaymentProcessing ? state.message : null,
            child: Scaffold(
              backgroundColor: state is BillFetched
                  ? const Color(0xFFF9FAFB)
                  : AppColors.white,
              appBar: AppBar(
                backgroundColor: state is BillFetched
                    ? const Color(0xFFF9FAFB)
                    : AppColors.white,
                elevation: 0,
                leading: IconButton(
                  icon: Icon(
                    state is BillFetched
                        ? Icons.arrow_back
                        : Icons.arrow_back_ios,
                    color: AppColors.black,
                  ),
                  onPressed: () => _handleBack(state),
                ),
                title: Text(
                  state is BillFetched ? 'Bill Details' : widget.title,
                  style: const TextStyle(
                    color: AppColors.black,
                    fontSize: 18,
                    fontFamily: AppTypography.outfitBold,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                centerTitle: state is BillFetched,
                actions: state is BillFetched
                    ? [
                        IconButton(
                          icon: const Icon(
                            Icons.help_outline,
                            color: AppColors.black,
                            size: 24,
                          ),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const HelpSupportScreen(),
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 4),
                      ]
                    : null,
              ),
              body: _buildBody(context, state),
            ),
          ),
        );
      },
    );
  }

  void _handleBack(BillPaymentState state) {
    final cubit = context.read<BillPaymentCubit>();

    if (state is BillFetched) {
      cubit.backFromBillDetails();
      return;
    }

    if (state is DthPlanFetched) {
      cubit.resetToBillers();
      return;
    }

    if (state is BillPaymentError) {
      final msg = state.message.toLowerCase();
      if (msg.contains('no bill due') ||
          msg.contains('already paid') ||
          msg.contains('payment received for the billing period')) {
        safeSetState(() => _selectedBiller = null);
        cubit.resetToBillers();
        return;
      }
    }

    if (_selectedBiller != null) {
      safeSetState(() => _selectedBiller = null);
      cubit.resetToBillers();
      return;
    }

    context.pop();
  }

  Widget _buildBody(BuildContext context, BillPaymentState state) {
    if (state is BillPaymentLoading) {
      if (state.widget != null) {
        return state.widget!;
      }

      final isFetchingBill =
          _selectedBiller != null ||
          state.message == 'Fetching bill details from operator...';

      if (isFetchingBill) {
        if (isElectricity) {
          return const CommonStatusScreen(
            imagePath: AppAssets.loadingElectricityWidget,
            title: 'Fetching Your Latest\n Electricity Bill',
            description:
                'We\'re connecting to your electricity provider to retrieve your latest bill.',
          );
        } else if (isPostpaid || isPrepaid) {
          return const CommonStatusScreen(
            imagePath: AppAssets.loadingScreenWidget,
            title: 'Almost there!',
            description:
                'We\'re retrieving your latest postpaid bill. This usually takes a few moments.',
          );
        } else if (isFastTag) {
          return const CommonStatusScreen(
            imagePath: AppAssets.fastagLoadingWidget,
            title: 'Fetching FASTag Details',
            description:
                'Connecting to the bank network to fetch your FASTag balance and details.',
          );
        } else if (isBroadband) {
          return const CommonStatusScreen(
            imagePath: AppAssets.broadbandLoadingWidget,
            title: 'Fetching Broadband Bill',
            description:
                'Connecting to your broadband provider to retrieve your latest bill.',
          );
        } else if (isWater) {
          return const CommonStatusScreen(
            imagePath: AppAssets.waterLoadingWidget,
            title: 'Fetching Water Bill',
            description:
                'Connecting to your water authority to retrieve your latest bill.',
          );
        } else if (isLPG) {
          return const CommonStatusScreen(
            imagePath: AppAssets.lpgLoadingWidget,
            title: 'Fetching LPG Details',
            description:
                'Connecting to your LPG distributor to retrieve your booking details.',
          );
        } else if (isGas) {
          return const CommonStatusScreen(
            imagePath: AppAssets.lpgLoadingWidget,
            title: 'Fetching Gas Details',
            description:
                'Connecting to your gas distributor to retrieve your booking details.',
          );
        } else if (isDTH) {
          return const CommonStatusScreen(
            imagePath: AppAssets.dthLoadingWidget,
            title: 'Fetching DTH Plans',
            description:
                'Connecting to your DTH operator to retrieve available plans.',
          );
        } else if (isLoan) {
          return const CommonStatusScreen(
            imagePath: AppAssets.loanLoadingWidget,
            title: 'Fetching Your Loan\n Repayment Details',
            description:
                'We\'re securely connecting to your loan provider to retrieve your latest repayment details.',
          );
        } else if (isLIC) {
          return const CommonStatusScreen(
            imagePath: AppAssets.loanLoadingWidget,
            title: 'Fetching Your insurance\n Details',
            description:
                'We\'re securely connecting to your insurance provider to retrieve your latest details.',
          );
        }
      }

      return ListShimmerLoader(message: state.message ?? 'Loading...');
    }

    if (state is BillFetched) {
      return _buildBillDetailsCard(context, state);
    }

    if (state is DthPlanFetched) {
      return _buildDthPlansView(context, state);
    }

    if (state is BillPaymentError) {
      final msg = state.message.toLowerCase();
      if (msg.contains('no bill due') ||
          msg.contains('already paid') ||
          msg.contains('payment received for the billing period')) {
        final imagePath = isElectricity
            ? AppAssets.successElectricityWidget
            : AppAssets.successScreenWidget;

        final defaultDesc = isElectricity
            ? 'Payment received for the billing period. You have no pending electricity bill.'
            : 'Payment received for the billing period - no bill due.';

        return CommonStatusScreen(
          imagePath: imagePath,
          title: 'No Bill Due',
          description: state.message.isNotEmpty ? state.message : defaultDesc,
          primaryButtonText: 'Go Back',
          onPrimaryPressed: () => _handleBack(state),
          secondaryButtonText: 'Change Details',
          onSecondaryPressed: () {
            context.read<BillPaymentCubit>().resetToBillers();
          },
        );
      }
    }

    if (_selectedBiller != null) {
      return _buildConsumerInputForm(context, _selectedBiller!);
    }

    if (state is BillersLoaded) {
      return _buildBillersList(context, state);
    }

    return const SizedBox.shrink();
  }

  // ── Step 1: Biller list selection ──────────────────────────────────────────

  Widget _buildBillersList(BuildContext context, BillersLoaded state) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: TextField(
            controller: _searchController,
            onChanged: (q) => context.read<BillPaymentCubit>().searchBillers(q),
            decoration: InputDecoration(
              hintText: 'Search ${widget.title} operator...',
              hintStyle: const TextStyle(
                fontFamily: AppTypography.outfitRegular,
                fontSize: 13,
                color: AppColors.grey,
              ),
              prefixIcon: const Icon(Icons.search, color: AppColors.primary),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        context.read<BillPaymentCubit>().searchBillers('');
                      },
                    )
                  : null,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              filled: true,
              fillColor: AppColors.light,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade200),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade200),
              ),
            ),
          ),
        ),
        Expanded(
          child: state.displayedBillers.isEmpty
              ? const EmptyStateWidget(
                  icon: Icons.search_off,
                  title: 'No Operators Found',
                  subtitle: 'Try searching with another operator name.',
                )
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  itemCount: state.displayedBillers.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final biller = state.displayedBillers[index];

                    return GestureDetector(
                      onTap: () {
                        safeSetState(() => _selectedBiller = biller);
                      },
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: AppColors.light,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.grey.shade200),
                              ),
                              child: ClipOval(
                                child:
                                    biller.imageUrl != null &&
                                        biller.imageUrl!.isNotEmpty
                                    ? Image.network(
                                        "${AppEndpoints.getHost()}${biller.imageUrl!.trim()}",
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) {
                                          return Center(
                                            child: Text(
                                              biller.opcode
                                                  .substring(0, 2)
                                                  .toUpperCase(),
                                              style: const TextStyle(
                                                fontFamily:
                                                    AppTypography.outfitBold,
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.black,
                                              ),
                                            ),
                                          );
                                        },
                                      )
                                    : Center(
                                        child: Text(
                                          biller.opcode
                                              .substring(0, 2)
                                              .toUpperCase(),
                                          style: const TextStyle(
                                            fontFamily:
                                                AppTypography.outfitBold,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.black,
                                          ),
                                        ),
                                      ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    biller.name,
                                    style: const TextStyle(
                                      fontFamily: AppTypography.outfitBold,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.black,
                                    ),
                                  ),
                                  if (biller.state != null &&
                                      biller.state!.isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      biller.state!,
                                      style: const TextStyle(
                                        fontFamily: AppTypography.outfitRegular,
                                        fontSize: 12,
                                        color: AppColors.grey,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right,
                              color: AppColors.grey,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  // ── Step 2: Consumer number input ──────────────────────────────────────────

  Widget _buildConsumerInputForm(BuildContext context, BillerModel biller) {
    final isCreditCard = widget.serviceType.toLowerCase() == 'credit_card';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Selected Biller Banner
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Row(
              children: [
                Image.network(
                  biller.imageUrl != null
                      ? "${AppEndpoints.getHost()}${biller.imageUrl!.trim()}"
                      : "",
                  width: 40,
                  height: 40,
                  errorBuilder: (_, __, ___) {
                    return Center(
                      child: Text(
                        biller.opcode.substring(0, 2).toUpperCase(),
                        style: const TextStyle(
                          fontFamily: AppTypography.outfitBold,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.black,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        biller.name,
                        style: const TextStyle(
                          fontFamily: AppTypography.outfitMedium,
                          fontWeight: FontWeight.w500,
                          fontSize: 16,
                          color: AppColors.black,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.serviceType == 'Mobile Postpaid'
                            ? 'Mobile Postpaid'
                            : widget.serviceType == 'DTH'
                            ? 'DTH'
                            : widget.serviceType,
                        style: const TextStyle(
                          fontFamily: AppTypography.outfitRegular,
                          fontSize: 14,
                          color: AppColors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () {
                    safeSetState(() => _selectedBiller = null);
                    context.read<BillPaymentCubit>().resetToBillers();
                  },
                  child: const Text(
                    'Change',
                    style: TextStyle(color: AppColors.primary),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          Text(
            widget.accountNumberLabel,
            style: const TextStyle(
              fontFamily: AppTypography.outfitBold,
              fontWeight: FontWeight.w600,
              fontSize: 14,
              color: AppColors.black,
            ),
          ),
          const SizedBox(height: 8),
          AppTextField(
            controller: _consumerNumberController,
            hint: widget.accountNumberHint,
            keyboardType: (isPostpaid || isPrepaid)
                ? TextInputType.phone
                : isCreditCard
                ? TextInputType.number
                : TextInputType.text,
            inputFormatters: (isPostpaid || isPrepaid)
                ? [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(10),
                  ]
                : [
                    FilteringTextInputFormatter.singleLineFormatter,
                    LengthLimitingTextInputFormatter(20),
                  ],
          ),
          if (isGas || isLPG) ...[
            const SizedBox(height: 16),
            const Text(
              'Mobile Number',
              style: TextStyle(
                fontFamily: AppTypography.outfitBold,
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: AppColors.black,
              ),
            ),
            const SizedBox(height: 8),
            AppTextField(
              controller: _mobileController,
              hint: 'Enter 10-digit mobile number',
              keyboardType: TextInputType.phone,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(10),
              ],
            ),
          ],

          if (isLIC) ...[
            const SizedBox(height: 16),
            const Text(
              'Email Address',
              style: TextStyle(
                fontFamily: AppTypography.outfitBold,
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: AppColors.black,
              ),
            ),
            const SizedBox(height: 8),
            AppTextField(
              controller: _emailController,
              hint: 'Enter registered email address',
              keyboardType: TextInputType.emailAddress,
              prefixIcon: Icons.email_outlined,
            ),
            const SizedBox(height: 16),
            const Text(
              'Date of Birth',
              style: TextStyle(
                fontFamily: AppTypography.outfitBold,
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: AppColors.black,
              ),
            ),
            const SizedBox(height: 8),
            AppTextField(
              controller: _dobController,
              hint: 'Select Date of Birth (DD-MM-YYYY)',
              readOnly: true,
              onTap: () => _selectDateOfBirth(context),
              suffixIcon: Icons.calendar_today_outlined,
            ),
          ],

          if (isCreditCard) ...[
            const SizedBox(height: 16),
            const Text(
              'Registered Mobile Number',
              style: TextStyle(
                fontFamily: AppTypography.outfitBold,
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: AppColors.black,
              ),
            ),
            const SizedBox(height: 8),
            AppTextField(
              controller: _mobileController,
              hint: 'Enter 10-digit registered mobile',
              keyboardType: TextInputType.phone,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(10),
              ],
            ),
          ],

          const SizedBox(height: 32),
          if (widget.serviceType.toLowerCase() == 'dth') ...[
            AppButton(
              label: 'Fetch Plan',
              onPressed: () {
                FocusScope.of(context).unfocus();
                final consumerNo = _consumerNumberController.text.trim();
                if (consumerNo.isEmpty) {
                  showErrorToast('Please enter ${widget.accountNumberLabel}');
                  return;
                }

                context.read<BillPaymentCubit>().fetchPlans(
                  biller: biller,
                  consumerNumber: consumerNo,
                );
              },
            ),
          ] else ...[
            AppButton(
              label: 'Fetch Bill',
              onPressed: () {
                FocusScope.of(context).unfocus();
                final consumerNo = _consumerNumberController.text.trim();
                if (consumerNo.isEmpty) {
                  showErrorToast('Please enter ${widget.accountNumberLabel}');
                  return;
                }

                if (isPostpaid || isPrepaid) {
                  if (!RegExp(r'^[6-9]\d{9}$').hasMatch(consumerNo)) {
                    showErrorToast('Please enter valid mobile number');
                    return;
                  }
                }

                if (isGas || isLPG) {
                  final mobileError = InputValidators.mobile(
                    _mobileController.text,
                  );

                  if (mobileError != null) {
                    showErrorToast(mobileError);
                    return;
                  }
                }

                if (isLIC) {
                  final email = _emailController.text.trim();
                  final dob = _dobController.text.trim();
                  if (email.isEmpty) {
                    showErrorToast('Please enter your email address');
                    return;
                  }
                  final emailError = InputValidators.email(email);
                  if (emailError != null) {
                    showErrorToast(emailError);
                    return;
                  }
                  if (dob.isEmpty) {
                    showErrorToast('Please select your Date of Birth');
                    return;
                  }
                }
                // Prepare extraFields payload
                Map<String, dynamic>? extraFields;
                if (isCreditCard || isGas || isLPG) {
                  extraFields = {'mobile': _mobileController.text.trim()};
                } else if (isLIC) {
                  extraFields = {
                    'email': _emailController.text.trim(),
                    'dob': _dobController.text.trim(),
                    'value1': _emailController.text.trim(),
                    'value2': _dobController.text.trim(),
                  };
                }

                context.read<BillPaymentCubit>().fetchBill(
                  serviceType: widget.serviceType,
                  biller: biller,
                  consumerNumber: consumerNo,
                  extraFields: extraFields,
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  // ── Step 2.5: DTH Plans List & Category Tabs ────────────────────────────────

  Widget _buildDthPlansView(BuildContext context, DthPlanFetched state) {
    return Column(
      children: [
        // Biller banner
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          decoration: BoxDecoration(
            color: AppColors.light,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      state.selectedBiller.name,
                      style: const TextStyle(
                        fontFamily: AppTypography.outfitBold,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.black,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${widget.accountNumberLabel}: ${state.consumerNumber}',
                      style: const TextStyle(
                        fontFamily: AppTypography.outfitRegular,
                        fontSize: 12,
                        color: AppColors.grey,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () {
                  safeSetState(() => _selectedBiller = null);
                  context.read<BillPaymentCubit>().resetToBillers();
                },
                child: const Text(
                  'Change',
                  style: TextStyle(color: AppColors.primary),
                ),
              ),
            ],
          ),
        ),

        // Search Bar
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: TextField(
            onChanged: (q) =>
                context.read<BillPaymentCubit>().searchDthPlans(q),
            decoration: InputDecoration(
              hintText: 'Search plans by amount or description...',
              hintStyle: const TextStyle(
                fontFamily: AppTypography.outfitRegular,
                fontSize: 13,
                color: AppColors.grey,
              ),
              prefixIcon: const Icon(Icons.search, color: AppColors.primary),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              filled: true,
              fillColor: AppColors.light,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),

        const SizedBox(height: 6),

        // Category Tabs
        if (state.plans.categories.length > 1)
          PlanCategoryTabsWidget(
            categories: state.plans.categories,
            selectedCategory: state.selectedCategory,
            onSelectCategory: (cat) {
              context.read<BillPaymentCubit>().selectDthPlanCategory(cat);
            },
          ),

        const SizedBox(height: 6),

        // Plans List
        Expanded(
          child: state.displayedPlans.isEmpty
              ? const Center(
                  child: EmptyStateWidget(
                    icon: Icons.tv_off_outlined,
                    title: 'No Plans Found',
                    subtitle: 'No recharge plans available for this category.',
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: state.displayedPlans.length,
                  itemBuilder: (context, index) {
                    final plan = state.displayedPlans[index];
                    return PlanCardWidget(
                      plan: plan,
                      onTap: () {
                        PlanDetailsBottomSheet.show(
                          context: context,
                          plan: plan,
                          onProceedToPay: () {
                            context.read<BillPaymentCubit>().selectPlan(plan);
                          },
                        );
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }

  // ── Step 3: Dynamic Bill details & Proceed to Pay ────────────────────────────

  Widget _buildBillDetailsCard(BuildContext context, BillFetched state) {
    return DynamicBillDetailsWidget.fromBillDetails(
      biller: state.selectedBiller,
      billDetails: state.billDetails,
      consumerNumber: state.consumerNumber,
      serviceType: widget.serviceType,
      onChange: () => _handleBack(state),
      onViewPdf: () => _handleViewPdf(state.billDetails),
      onProceedToPay: () {
        context.read<BillPaymentCubit>().payBill(
          biller: state.selectedBiller,
          billDetails: state.billDetails,
          consumerNumber: state.consumerNumber,
          serviceType: widget.serviceType,
        );
      },
      isProcessing: state is BillPaymentProcessing,
    );
  }

  void _handleViewPdf(BillDetailsModel bill) {
    final pdfUrl =
        bill.extra?['bill_pdf'] ??
        bill.extra?['pdf_url'] ??
        bill.extra?['invoice_url'] ??
        bill.extra?['receipt_url'];
    if (pdfUrl != null && pdfUrl.toString().trim().isNotEmpty) {
      DynamicBillDetailsWidget.launchPdf(pdfUrl.toString().trim());
    } else {
      showInfoToast('Bill PDF is currently unavailable for this operator');
    }
  }
}
