part of 'purchase_history_bloc.dart';

enum PurchaseHistoryStatus { initial, loading, loaded, error, success }

class PurchaseHistoryState extends Equatable {
  final PurchaseHistoryStatus status;
  final List<PurchaseRecord> purchases;
  final List<PurchaseRecord> filteredPurchases;
  final PurchaseRecord? selectedPurchase;
  final DateTime? fromDate;
  final DateTime? toDate;
  final String? message;

  const PurchaseHistoryState({
    this.status = PurchaseHistoryStatus.initial,
    this.purchases = const [],
    this.filteredPurchases = const [],
    this.selectedPurchase,
    this.fromDate,
    this.toDate,
    this.message,
  });

  PurchaseHistoryState copyWith({
    PurchaseHistoryStatus? status,
    List<PurchaseRecord>? purchases,
    List<PurchaseRecord>? filteredPurchases,
    PurchaseRecord? selectedPurchase,
    bool clearSelectedPurchase = false,
    DateTime? fromDate,
    bool clearFromDate = false,
    DateTime? toDate,
    bool clearToDate = false,
    String? message,
  }) {
    return PurchaseHistoryState(
      status: status ?? this.status,
      purchases: purchases ?? this.purchases,
      filteredPurchases: filteredPurchases ?? this.filteredPurchases,
      selectedPurchase: clearSelectedPurchase
          ? null
          : (selectedPurchase ?? this.selectedPurchase),
      fromDate: clearFromDate ? null : (fromDate ?? this.fromDate),
      toDate: clearToDate ? null : (toDate ?? this.toDate),
      message: message,
    );
  }

  @override
  List<Object?> get props => [
        status,
        purchases,
        filteredPurchases,
        selectedPurchase,
        fromDate,
        toDate,
        message,
      ];
}
