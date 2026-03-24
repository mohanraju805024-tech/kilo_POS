part of 'purchase_entry_cubit.dart';

enum PurchaseEntryStatus { initial, loading, loaded, error }

class PurchaseEntryState extends Equatable {
  final Supplier? selectedSupplier;
  final List<PurchaseItem> cartItems;
  final List<Product> searchResults;
  final String searchQuery;
  final bool isEditing;
  final PaymentMethod paymentMethod;
  final PurchaseEntryStatus status;
  final String? errorMessage;

  const PurchaseEntryState({
    this.selectedSupplier,
    this.cartItems = const [],
    this.searchResults = const [],
    this.searchQuery = '',
    this.isEditing = false,
    this.paymentMethod = PaymentMethod.cash,
    this.status = PurchaseEntryStatus.initial,
    this.errorMessage,
  });

  double get totalAmount =>
      cartItems.fold(0, (sum, item) => sum + item.total);

  bool get canSave =>
      selectedSupplier != null && cartItems.isNotEmpty;

  // Validation: Credit requires a valid supplier
  bool get canUseCredit => selectedSupplier != null;

  PurchaseEntryState copyWith({
    Supplier? selectedSupplier,
    bool clearSupplier = false,
    List<PurchaseItem>? cartItems,
    List<Product>? searchResults,
    String? searchQuery,
    bool? isEditing,
    PaymentMethod? paymentMethod,
    PurchaseEntryStatus? status,
    String? errorMessage,
    bool clearError = false,
  }) {
    return PurchaseEntryState(
      selectedSupplier: clearSupplier ? null : (selectedSupplier ?? this.selectedSupplier),
      cartItems: cartItems ?? this.cartItems,
      searchResults: searchResults ?? this.searchResults,
      searchQuery: searchQuery ?? this.searchQuery,
      isEditing: isEditing ?? this.isEditing,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      status: status ?? this.status,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        selectedSupplier,
        cartItems,
        searchResults,
        searchQuery,
        isEditing,
        paymentMethod,
        status,
        errorMessage,
      ];
}
