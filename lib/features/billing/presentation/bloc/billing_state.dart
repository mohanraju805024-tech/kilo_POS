part of 'billing_bloc.dart';

class BillingState extends Equatable {
  final List<CartItem> cartItems;
  final String? error;
  final bool isPrinting;
  final bool printSuccess;
  final BillingMode billingMode;
  final bool isEditMode;
  final String? originalSaleId;
  final String? editCustomerName;
  final String? editCustomerPhone;
  final bool? editIsCreditSale;
  final String? editCustomerId;
  final BillingMode? editBillingMode;

  const BillingState({
    this.cartItems = const [],
    this.error,
    this.isPrinting = false,
    this.printSuccess = false,
    this.billingMode = BillingMode.wholesale,
    this.isEditMode = false,
    this.originalSaleId,
    this.editCustomerName,
    this.editCustomerPhone,
    this.editIsCreditSale,
    this.editCustomerId,
    this.editBillingMode,
  });

  /// Calculate total amount based on current billing mode
  /// This enables the recalculate behavior when mode changes
  double get totalAmount => cartItems.fold(
      0, (sum, item) => sum + item.getTotal(billingMode));

  /// Get total item count (rounded)
  int get totalItems => cartItems.fold(0, (sum, item) => sum + item.quantity.round());

  BillingState copyWith({
    List<CartItem>? cartItems,
    String? error,
    bool clearError = false,
    bool? isPrinting,
    bool? printSuccess,
    BillingMode? billingMode,
    bool? isEditMode,
    String? originalSaleId,
    bool clearEditMode = false,
    String? editCustomerName,
    String? editCustomerPhone,
    bool? editIsCreditSale,
    String? editCustomerId,
    BillingMode? editBillingMode,
  }) {
    return BillingState(
      cartItems: cartItems ?? this.cartItems,
      error: clearError ? null : (error ?? this.error),
      isPrinting: isPrinting ?? this.isPrinting,
      printSuccess: printSuccess ?? this.printSuccess,
      billingMode: billingMode ?? this.billingMode,
      isEditMode: clearEditMode ? false : (isEditMode ?? this.isEditMode),
      originalSaleId: clearEditMode ? null : (originalSaleId ?? this.originalSaleId),
      editCustomerName: clearEditMode ? null : (editCustomerName ?? this.editCustomerName),
      editCustomerPhone: clearEditMode ? null : (editCustomerPhone ?? this.editCustomerPhone),
      editIsCreditSale: clearEditMode ? null : (editIsCreditSale ?? this.editIsCreditSale),
      editCustomerId: clearEditMode ? null : (editCustomerId ?? this.editCustomerId),
      editBillingMode: clearEditMode ? null : (editBillingMode ?? this.editBillingMode),
    );
  }

  @override
  List<Object?> get props => [cartItems, error, isPrinting, printSuccess, billingMode, isEditMode, originalSaleId, editCustomerName, editCustomerPhone, editIsCreditSale, editCustomerId, editBillingMode];
}
