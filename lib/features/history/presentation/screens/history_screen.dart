import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jigrotech/core/mixins/debounce_mixin.dart';
import 'package:jigrotech/core/mixins/scroll_pagination_mixin.dart';
import 'package:jigrotech/core/mixins/ui_feedback_mixin.dart';
import 'package:jigrotech/core/utils/date_formatter.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../core/widgets/empty_state_widget.dart';
import '../../data/repositories/history_repository_impl.dart';
import '../../domain/usecases/get_transaction_history_usecase.dart';
import '../cubit/history_cubit.dart';
import '../cubit/history_state.dart';
import '../widgets/transaction_card_widget.dart';

import 'payment_details_screen.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = HistoryRepositoryImpl();
    return BlocProvider(
      create: (context) => HistoryCubit(
        getTransactionHistoryUseCase: GetTransactionHistoryUseCase(repo),
      )..loadHistory(),
      child: const _HistoryView(),
    );
  }
}

class _HistoryView extends StatefulWidget {
  const _HistoryView();

  @override
  State<_HistoryView> createState() => _HistoryViewState();
}

class _HistoryViewState extends State<_HistoryView>
    with ScrollPaginationMixin<_HistoryView>, DebounceMixin, UiFeedbackMixin {
  final TextEditingController _searchController = TextEditingController();
  final List<String> _filters = [
    'All',
    'Recharges',
    'Utility Bills',
    'Financial Services',
    'Others',
  ];

  //. On Search Changed
  void _onSearchChanged(String query) {
    debounce(() {
      context.read<HistoryCubit>().search(query);
    });
  }

  @override
  void onScrollNearBottom() {
    final state = context.read<HistoryCubit>().state;
    if (state is HistoryLoaded && !state.isLoadingMore && state.hasMore) {
      context.read<HistoryCubit>().loadMore();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _getDateHeader(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final txDate = DateTime(date.year, date.month, date.day);

    if (txDate == today) {
      return 'Today';
    } else if (txDate == yesterday) {
      return 'Yesterday';
    } else {
      // Shows formatted date like "12 Oct 2026" for older dates
      return DateFormatter.toDisplayDate(date);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.light,
      appBar: AppBar(
        backgroundColor: AppColors.light,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: const Text(
          'Transaction History',
          style: TextStyle(
            color: AppColors.black,
            fontSize: 18,
            fontFamily: AppTypography.outfitBold,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          // 1. Search Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: TextField(
                controller: _searchController,
                onChanged: _onSearchChanged,
                onSubmitted: (_) => hideKeyboard(),
                decoration: InputDecoration(
                  hintText: 'Search by operator, number, amount...',
                  hintStyle: const TextStyle(
                    fontFamily: AppTypography.outfitRegular,
                    fontSize: 13,
                    color: AppColors.grey,
                  ),
                  prefixIcon: const Icon(Icons.search, color: AppColors.grey),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            context.read<HistoryCubit>().search('');
                          },
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
              ),
            ),
          ),

          // 2. Filter Tabs
          BlocBuilder<HistoryCubit, HistoryState>(
            builder: (context, state) {
              final selectedFilter = state is HistoryLoaded
                  ? state.selectedFilter
                  : 'All';

              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Row(
                  children: _filters.map((filter) {
                    final isSelected = selectedFilter == filter;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8.0),
                      child: ChoiceChip(
                        label: Text(
                          filter,
                          style: TextStyle(
                            fontSize: 13,
                            fontFamily: isSelected
                                ? AppTypography.outfitBold
                                : AppTypography.outfitRegular,
                            color: isSelected
                                ? AppColors.white
                                : AppColors.black,
                          ),
                        ),
                        selected: isSelected,
                        selectedColor: AppColors.primary,
                        backgroundColor: AppColors.white,
                        showCheckmark: false,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                          side: BorderSide(
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.border,
                          ),
                        ),
                        onSelected: (_) {
                          hideKeyboard();
                          context.read<HistoryCubit>().filterByCategory(filter);
                        },
                      ),
                    );
                  }).toList(),
                ),
              );
            },
          ),

          // 3. Transactions List
          Expanded(
            child: BlocBuilder<HistoryCubit, HistoryState>(
              builder: (context, state) {
                if (state is HistoryLoading) {
                  return const Center(
                    child: CircularProgressIndicator.adaptive(),
                  );
                }

                if (state is HistoryError) {
                  return Center(
                    child: EmptyStateWidget(
                      icon: Icons.error_outline,
                      title: 'Failed to Load History',
                      subtitle: state.message,
                      actionLabel: 'Retry',
                      onAction: () =>
                          context.read<HistoryCubit>().loadHistory(),
                    ),
                  );
                }

                if (state is HistoryLoaded) {
                  final list = state.displayedTransactions;
                  if (list.isEmpty) {
                    return const EmptyStateWidget(
                      icon: Icons.receipt_long_outlined,
                      title: 'No Transactions Found',
                      subtitle:
                          'Your transaction records will appear here once you make payments.',
                    );
                  }

                  return RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: () => context.read<HistoryCubit>().loadHistory(),
                    child: ListView.separated(
                      controller: scrollController,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      itemCount: list.length + (state.isLoadingMore ? 1 : 0),
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        if (index == list.length) {
                          return const Padding(
                            padding: EdgeInsets.symmetric(vertical: 16),
                            child: Center(
                              child: CircularProgressIndicator.adaptive(),
                            ),
                          );
                        }

                        final tx = list[index];
                        final isFirstItem = index == 0;
                        final currentHeader = _getDateHeader(tx.createdAt);
                        final prevHeader = isFirstItem
                            ? null
                            : _getDateHeader(list[index - 1].createdAt);

                        // Show header if it's the first item or the date header changed
                        final showHeader =
                            isFirstItem || currentHeader != prevHeader;

                        final card = TransactionCardWidget(
                          transaction: tx,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => PaymentDetailsScreen(
                                  transactionData: tx.toJson(),
                                ),
                              ),
                            );
                          },
                        );

                        if (showHeader) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: EdgeInsets.only(
                                  top: isFirstItem ? 8 : 16,
                                  bottom: 12,
                                ),
                                child: Text(
                                  currentHeader,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontFamily: AppTypography.outfitBold,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.black,
                                  ),
                                ),
                              ),
                              card,
                            ],
                          );
                        }

                        return card;
                      },
                    ),
                  );
                }

                return const SizedBox.shrink();
              },
            ),
          ),
        ],
      ),
    );
  }
}
