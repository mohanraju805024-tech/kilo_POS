part of 'billing_bloc.dart';

abstract class BillingEvent extends Equatable {
  const BillingEvent();
  @override
  List<Object> get props => [];
}

class ScanBarcodeEvent extends BillingEvent {
  final String barcode;
  const ScanBarcodeEvent(this.barcode);
  @override
  List<Object> get props => [barcode];
}

class AddProductToCartEvent extends BillingEvent {
  final Product product;
  const AddProductToCartEvent(this.product);
  @override
  List<Object> get props => [product];
}

class RemoveProductFromCartEvent extends BillingEvent {
  final String productId;
  const RemoveProductFromCartEvent(this.productId);
  @override
  List<Object> get props => [productId];
}

class UpdateQuantityEvent extends BillingEvent {
  final String productId;
  final double quantity;
  const UpdateQuantityEvent(this.productId, this.quantity);
  @override
  List<Object> get props => [productId, quantity];
}

/// Event to temporarily override the price of a cart item for this bill only
class UpdateCartItemPriceEvent extends BillingEvent {
  final String productId;
  final double? newPrice; // null to clear the override
  const UpdateCartItemPriceEvent(this.productId, this.newPrice);
  @override
  List<Object> get props => [productId, newPrice ?? ''];
}

class ClearCartEvent extends BillingEvent {}

/// Event to toggle between Wholesale and Retail mode
/// This triggers a recalculation of all cart items
class ToggleBillingModeEvent extends BillingEvent {}

/// Event to explicitly set the billing mode
class SetBillingModeEvent extends BillingEvent {
  final BillingMode mode;
  const SetBillingModeEvent(this.mode);
  @override
  List<Object> get props => [mode];
}

class PrintReceiptEvent extends BillingEvent {
  final String shopName;
  final String address1;
  final String address2;
  final String phone;
  final String footer;
  final String? customerName;
  final String? customerPhone;
  final String? paymentMethod;
  final String? customerId;

  const PrintReceiptEvent({
    required this.shopName,
    required this.address1,
    required this.address2,
    required this.phone,
    required this.footer,
    this.customerName,
    this.customerPhone,
    this.paymentMethod,
    this.customerId,
  });
}

/// Event to load an existing sale for editing
class LoadSaleForEditEvent extends BillingEvent {
  final String saleId;
  final String? customerName;
  final String? customerPhone;
  final bool isCreditSale;
  final String? customerId;
  final BillingMode billingMode;

  const LoadSaleForEditEvent({
    required this.saleId,
    this.customerName,
    this.customerPhone,
    this.isCreditSale = false,
    this.customerId,
    required this.billingMode,
  });

  @override
  List<Object> get props => [saleId, customerName ?? '', customerPhone ?? '', isCreditSale, customerId ?? '', billingMode];
}

/// Event to clear edit mode after saving
class ClearEditModeEvent extends BillingEvent {}
