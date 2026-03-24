import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../product/domain/entities/product.dart';
import '../../domain/entities/payment_method.dart';
import '../../domain/entities/purchase_item.dart';
import '../../domain/entities/supplier.dart';

part 'purchase_entry_state.dart';

class PurchaseEntryCubit extends Cubit<PurchaseEntryState> {
  PurchaseEntryCubit() : super(const PurchaseEntryState());

  /// Initialize the purchase entry with proper error handling
  /// This method wraps the initialization logic in try/catch
  Future<void> initializePurchase() async {
    try {
      emit(state.copyWith(
        status: PurchaseEntryStatus.loading,
        clearError: true,
      ));
      
      // The actual loading happens in SupplierBloc and ProductBloc
      // This cubit just manages the local state
      // Here we just mark as loaded once the other blocs have loaded
      emit(state.copyWith(
        status: PurchaseEntryStatus.loaded,
      ));
    } catch (e, stackTrace) {
      emit(state.copyWith(
        status: PurchaseEntryStatus.error,
        errorMessage: 'Failed to initialize: ${e.toString()}',
      ));
    }
  }

  /// Set error state explicitly
  void setError(String message) {
    emit(state.copyWith(
      status: PurchaseEntryStatus.error,
      errorMessage: message,
    ));
  }

  /// Clear error state
  void clearError() {
    emit(state.copyWith(
      status: PurchaseEntryStatus.loaded,
      clearError: true,
    ));
  }

  void selectSupplier(Supplier? supplier) {
    // When supplier is cleared or changed, reset payment method to cash if credit was selected
    if (supplier == null && state.paymentMethod == PaymentMethod.credit) {
      emit(state.copyWith(selectedSupplier: supplier, paymentMethod: PaymentMethod.cash));
    } else {
      emit(state.copyWith(selectedSupplier: supplier));
    }
  }

  void setPaymentMethod(PaymentMethod method) {
    // Only allow credit if a supplier is selected
    if (method == PaymentMethod.credit && state.selectedSupplier == null) {
      return;
    }
    emit(state.copyWith(paymentMethod: method));
  }

  void searchProducts(List<Product> products, String query) {
    if (query.isEmpty) {
      emit(state.copyWith(searchResults: [], searchQuery: ''));
      return;
    }

    final lowerQuery = query.toLowerCase();
    final results = products.where((product) {
      return product.name.toLowerCase().contains(lowerQuery) ||
          product.barcode.toLowerCase().contains(lowerQuery);
    }).toList();

    emit(state.copyWith(searchResults: results, searchQuery: query));
  }

  void clearSearch() {
    emit(state.copyWith(searchResults: [], searchQuery: ''));
  }

  void addItem(Product product, double quantity, double purchasePrice) {
    final existingIndex = state.cartItems.indexWhere(
      (item) => item.productId == product.id,
    );

    if (existingIndex != -1) {
      // Update existing item quantity
      final updatedItems = List<PurchaseItem>.from(state.cartItems);
      final existingItem = updatedItems[existingIndex];
      updatedItems[existingIndex] = existingItem.copyWith(
        quantity: existingItem.quantity + quantity,
        purchasePrice: purchasePrice,
      );
      emit(state.copyWith(cartItems: updatedItems));
    } else {
      // Add new item
      final newItem = PurchaseItem(
        productId: product.id,
        productName: product.name,
        barcode: product.barcode,
        quantity: quantity,
        purchasePrice: purchasePrice,
        ws: product.ws,
        mrp: product.mrp,
        availableStock: product.stock,
      );
      emit(state.copyWith(
        cartItems: [...state.cartItems, newItem],
      ));
    }
  }

  void updateItemQuantity(int index, double quantity) {
    if (index < 0 || index >= state.cartItems.length) return;

    final updatedItems = List<PurchaseItem>.from(state.cartItems);
    if (quantity <= 0) {
      updatedItems.removeAt(index);
    } else {
      updatedItems[index] = updatedItems[index].copyWith(quantity: quantity);
    }
    emit(state.copyWith(cartItems: updatedItems));
  }

  void updateItemPrice(int index, double purchasePrice) {
    if (index < 0 || index >= state.cartItems.length) return;

    final updatedItems = List<PurchaseItem>.from(state.cartItems);
    updatedItems[index] = updatedItems[index].copyWith(purchasePrice: purchasePrice);
    emit(state.copyWith(cartItems: updatedItems));
  }

  void updateItemWs(int index, double ws) {
    if (index < 0 || index >= state.cartItems.length) return;

    final updatedItems = List<PurchaseItem>.from(state.cartItems);
    updatedItems[index] = updatedItems[index].copyWith(ws: ws);
    emit(state.copyWith(cartItems: updatedItems));
  }

  void updateItemMrp(int index, double mrp) {
    if (index < 0 || index >= state.cartItems.length) return;

    final updatedItems = List<PurchaseItem>.from(state.cartItems);
    updatedItems[index] = updatedItems[index].copyWith(mrp: mrp);
    emit(state.copyWith(cartItems: updatedItems));
  }

  void removeItem(int index) {
    if (index < 0 || index >= state.cartItems.length) return;

    final updatedItems = List<PurchaseItem>.from(state.cartItems);
    updatedItems.removeAt(index);
    emit(state.copyWith(cartItems: updatedItems));
  }

  void clearPurchase() {
    emit(const PurchaseEntryState());
  }

  void loadPurchaseForEdit(
    Supplier supplier,
    List<PurchaseItem> items, {
    PaymentMethod paymentMethod = PaymentMethod.cash,
  }) {
    emit(state.copyWith(
      selectedSupplier: supplier,
      cartItems: items,
      isEditing: true,
      paymentMethod: paymentMethod,
    ));
  }
}
