part of 'detailed_purchase_history_bloc.dart';

enum DetailedPurchaseHistoryStatus {
  initial,
  loading,
  loaded,
  invoiceFound,
  productFound,
  notFound,
  error
}

class DetailedPurchaseHistoryState extends Equatable {
  final DetailedPurchaseHistoryStatus status;
  final String searchQuery;
  final PurchaseRecord? invoiceRecord;
  final List<ProductHistoryItem> productHistory;
  final String? errorMessage;

  const DetailedPurchaseHistoryState({
    this.status = DetailedPurchaseHistoryStatus.initial,
    this.searchQuery = '',
    this.invoiceRecord,
    this.productHistory = const [],
    this.errorMessage,
  });

  bool get isInvoiceSearch => invoiceRecord != null;
  bool get hasResults =>
      status == DetailedPurchaseHistoryStatus.invoiceFound ||
      status == DetailedPurchaseHistoryStatus.productFound;

  DetailedPurchaseHistoryState copyWith({
    DetailedPurchaseHistoryStatus? status,
    String? searchQuery,
    PurchaseRecord? invoiceRecord,
    bool clearInvoiceRecord = false,
    List<ProductHistoryItem>? productHistory,
    String? errorMessage,
  }) {
    return DetailedPurchaseHistoryState(
      status: status ?? this.status,
      searchQuery: searchQuery ?? this.searchQuery,
      invoiceRecord: clearInvoiceRecord
          ? null
          : (invoiceRecord ?? this.invoiceRecord),
      productHistory: productHistory ?? this.productHistory,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        status,
        searchQuery,
        invoiceRecord,
        productHistory,
        errorMessage,
      ];
}
