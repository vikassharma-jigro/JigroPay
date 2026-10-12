import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/errors/result.dart';
import '../../data/models/transaction_model.dart';
import '../../domain/usecases/get_transaction_history_usecase.dart';
import 'history_state.dart';

class HistoryCubit extends Cubit<HistoryState> {
  HistoryCubit({
    required GetTransactionHistoryUseCase getTransactionHistoryUseCase,
  }) : _getTransactionHistoryUseCase = getTransactionHistoryUseCase,
       super(const HistoryInitial());

  final GetTransactionHistoryUseCase _getTransactionHistoryUseCase;

  /// Loads transaction history on screen open.
  Future<void> loadHistory({String? type, String? status}) async {
    emit(const HistoryLoading());

    final result = await _getTransactionHistoryUseCase(
      type: type,
      status: status,
      page: 1,
    );

    switch (result) {
      case Success(:final data):
        emit(
          HistoryLoaded(
            allTransactions: data,
            displayedTransactions: data,
            currentPage: 1,
            hasMore: data.isNotEmpty,
            isLoadingMore: false,
          ),
        );
      case Error(:final failure):
        emit(HistoryError(failure.message));
    }
  }

  /// Loads the next page of transactions when user scrolls near the bottom.
  Future<void> loadMore() async {
    if (state is! HistoryLoaded) return;
    final current = state as HistoryLoaded;

    if (current.isLoadingMore || !current.hasMore) return;

    // Do not load more while filtering via search text
    if (current.searchQuery.trim().isNotEmpty) return;

    emit(current.copyWith(isLoadingMore: true));

    final nextPage = current.currentPage + 1;
    final result = await _getTransactionHistoryUseCase(page: nextPage);

    switch (result) {
      case Success(:final data):
        if (data.isEmpty) {
          emit(current.copyWith(isLoadingMore: false, hasMore: false));
        } else {
          final existingIds = current.allTransactions.map((t) => t.id).toSet();
          final uniqueNew = data
              .where((t) => !existingIds.contains(t.id))
              .toList();

          if (uniqueNew.isEmpty) {
            emit(current.copyWith(isLoadingMore: false, hasMore: false));
          } else {
            final updatedAll = [...current.allTransactions, ...uniqueNew];
            final updatedDisplayed = _applyFilters(
              updatedAll,
              current.selectedFilter,
              current.searchQuery,
            );
            emit(
              current.copyWith(
                allTransactions: updatedAll,
                displayedTransactions: updatedDisplayed,
                currentPage: nextPage,
                hasMore: data.length >= 10,
                isLoadingMore: false,
              ),
            );
          }
        }
      case Error():
        emit(current.copyWith(isLoadingMore: false));
    }
  }

  /// Filters transactions by category/status tab ('All', 'Success', 'Pending', 'Failed').
  void filterByCategory(String filter) {
    if (state is! HistoryLoaded) return;
    final current = state as HistoryLoaded;

    final filtered = _applyFilters(
      current.allTransactions,
      filter,
      current.searchQuery,
    );

    emit(
      current.copyWith(selectedFilter: filter, displayedTransactions: filtered),
    );
  }

  /// Filters transactions by query (amount, operator, number, orderId).
  void search(String query) {
    if (state is! HistoryLoaded) return;
    final current = state as HistoryLoaded;

    final filtered = _applyFilters(
      current.allTransactions,
      current.selectedFilter,
      query,
    );

    emit(current.copyWith(searchQuery: query, displayedTransactions: filtered));
  }

  List<TransactionModel> _applyFilters(
    List<TransactionModel> list,
    String filter,
    String query,
  ) {
    var result = list;

    // 1. Category Filter
    switch (filter) {
      case 'Recharges':
        result = result.where((t) => t.isRecharge).toList();
        break;
      case 'Utility Bills':
        result = result.where((t) => t.isUtilityBill).toList();
        break;
      case 'Financial Services':
        result = result.where((t) => t.isFinancialService).toList();
        break;
      case 'Others':
        result = result
            .where(
              (t) => !t.isRecharge && !t.isUtilityBill && !t.isFinancialService,
            )
            .toList();
        break;
      case 'All':
      default:
        // No filter applied for 'All'
        break;
    }

    // 2. Search Query Filter
    if (query.trim().isNotEmpty) {
      final q = query.trim().toLowerCase();
      result = result.where((t) {
        final numMatch = (t.number ?? '').toLowerCase().contains(q);
        final opMatch = (t.operator ?? '').toLowerCase().contains(q);
        final ordMatch = (t.orderId ?? '').toLowerCase().contains(q);
        final refMatch = (t.refId ?? '').toLowerCase().contains(q);
        final amtMatch = t.amount.toString().contains(q);
        return numMatch || opMatch || ordMatch || refMatch || amtMatch;
      }).toList();
    }

    return result;
  }
}
