import 'package:equatable/equatable.dart';
import 'package:billing_app/features/product/domain/entities/product.dart';
import 'package:billing_app/features/billing/presentation/bloc/billing_mode_cubit.dart';

class CartItem extends Equatable {
  final Product product;
  final double quantity;
  final double? tempPriceOverride; // Temporary price override for this bill only

  const CartItem({
    required this.product,
    this.quantity = 1.0,
    this.tempPriceOverride,
  });

  /// Get the unit price based on the billing mode
  /// Uses mrp for retail mode, ws for wholesale mode
  /// Falls back to product.price if ws/mrp is not set
  /// If tempPriceOverride is set, use that instead (for this bill only)
  double getUnitPrice(BillingMode mode) {
    // If there's a temporary price override, use it
    if (tempPriceOverride != null) {
      return tempPriceOverride!;
    }
    
    if (mode == BillingMode.wholesale) {
      // Use wholesale rate if available, otherwise fallback to price
      return product.ws > 0 ? product.ws : product.price;
    } else {
      // Use MRP if available, otherwise fallback to price
      return product.mrp > 0 ? product.mrp : product.price;
    }
  }

  /// Calculate total based on the given billing mode
  /// This enables recalculate behavior when mode changes
  double getTotal(BillingMode mode) => getUnitPrice(mode) * quantity;

  /// Get total using the default product price (backward compatible)
  double get total => product.price * quantity;

  CartItem copyWith({
    Product? product,
    double? quantity,
    double? tempPriceOverride,
    bool clearTempPriceOverride = false,
  }) {
    return CartItem(
      product: product ?? this.product,
      quantity: quantity ?? this.quantity,
      tempPriceOverride: clearTempPriceOverride ? null : (tempPriceOverride ?? this.tempPriceOverride),
    );
  }

  @override
  List<Object?> get props => [product, quantity, tempPriceOverride];
}
