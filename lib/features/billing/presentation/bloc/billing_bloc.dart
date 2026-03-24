import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import '../../domain/entities/cart_item.dart';
import 'package:billing_app/features/product/domain/entities/product.dart';
import 'package:billing_app/features/product/domain/usecases/product_usecases.dart';
import 'package:billing_app/features/product/data/models/product_model.dart';
import '../../../../core/utils/printer_helper.dart';
import '../../../../core/data/hive_database.dart';
import 'billing_mode_cubit.dart';
import '../../../sales/domain/entities/sale_record.dart';
import '../../../sales/data/models/sale_record_model.dart';

part 'billing_event.dart';
part 'billing_state.dart';

class BillingBloc extends Bloc<BillingEvent, BillingState> {
  final GetProductByBarcodeUseCase getProductByBarcodeUseCase;
  final ScanModeCubit scanModeCubit;

  BillingBloc({
    required this.getProductByBarcodeUseCase,
    required this.scanModeCubit,
  }) : super(const BillingState()) {
    on<ScanBarcodeEvent>(_onScanBarcode);
    on<AddProductToCartEvent>(_onAddProductToCart);
    on<RemoveProductFromCartEvent>(_onRemoveProductFromCart);
    on<UpdateQuantityEvent>(_onUpdateQuantity);
    on<UpdateCartItemPriceEvent>(_onUpdateCartItemPrice);
    on<ClearCartEvent>(_onClearCart);
    on<ToggleBillingModeEvent>(_onToggleBillingMode);
    on<SetBillingModeEvent>(_onSetBillingMode);
    on<PrintReceiptEvent>(_onPrintReceipt);
    on<LoadSaleForEditEvent>(_onLoadSaleForEdit);
    on<ClearEditModeEvent>(_onClearEditMode);
  }

  Future<void> _onScanBarcode(
      ScanBarcodeEvent event, Emitter<BillingState> emit) async {
    final result = await getProductByBarcodeUseCase(event.barcode);
    result.fold(
      (failure) =>
          emit(state.copyWith(error: 'Product not found: ${event.barcode}')),
      (product) {
        // Get the current scan mode (Add or Remove)
        final isRemoveMode = scanModeCubit.isRemoveMode;
        // Get the batch number from product (default 1)
        final batchNo = product.batchNo > 0 ? product.batchNo : 1;
        
        if (isRemoveMode) {
          // In remove mode, we need to find the existing item and reduce its quantity
          final existingIndex = state.cartItems
              .indexWhere((item) => item.product.id == product.id);
          
          if (existingIndex >= 0) {
            // Item exists in cart - reduce quantity by batchNo
            final existingItem = state.cartItems[existingIndex];
            final newQuantity = existingItem.quantity - batchNo;
            
            if (newQuantity <= 0) {
              // Remove item entirely if quantity hits zero or below
              add(RemoveProductFromCartEvent(product.id));
            } else {
              // Update with reduced quantity
              add(UpdateQuantityEvent(product.id, newQuantity));
            }
          }
          // If item doesn't exist in cart in remove mode, do nothing
        } else {
          // In add mode, add product to cart
          add(AddProductToCartEvent(product));
        }
      },
    );
  }

  void _onAddProductToCart(
      AddProductToCartEvent event, Emitter<BillingState> emit) {
    // Clear error when adding
    final cleanState = state.copyWith(error: null);

    // Get the batch number from product (default 1)
    final batchNo = event.product.batchNo > 0 ? event.product.batchNo : 1;

    final existingIndex = cleanState.cartItems
        .indexWhere((item) => item.product.id == event.product.id);
    if (existingIndex >= 0) {
      final existingItem = cleanState.cartItems[existingIndex];
      final backendItems = List<CartItem>.from(cleanState.cartItems);
      backendItems[existingIndex] =
          existingItem.copyWith(quantity: existingItem.quantity + batchNo);
      emit(cleanState.copyWith(cartItems: backendItems, error: null));
    } else {
      final newItem = CartItem(product: event.product, quantity: batchNo.toDouble());
      emit(cleanState.copyWith(
          cartItems: [...cleanState.cartItems, newItem], error: null));
    }
  }

  void _onRemoveProductFromCart(
      RemoveProductFromCartEvent event, Emitter<BillingState> emit) {
    final updatedList = state.cartItems
        .where((item) => item.product.id != event.productId)
        .toList();
    emit(state.copyWith(cartItems: updatedList));
  }

  void _onUpdateQuantity(
      UpdateQuantityEvent event, Emitter<BillingState> emit) {
    if (event.quantity <= 0) {
      add(RemoveProductFromCartEvent(event.productId));
      return;
    }

    final index = state.cartItems
        .indexWhere((item) => item.product.id == event.productId);
    if (index >= 0) {
      final items = List<CartItem>.from(state.cartItems);
      items[index] = items[index].copyWith(quantity: event.quantity);
      emit(state.copyWith(cartItems: items));
    }
  }

  void _onUpdateCartItemPrice(
      UpdateCartItemPriceEvent event, Emitter<BillingState> emit) {
    final index = state.cartItems
        .indexWhere((item) => item.product.id == event.productId);
    if (index >= 0) {
      final items = List<CartItem>.from(state.cartItems);
      if (event.newPrice == null) {
        // Clear the override
        items[index] = items[index].copyWith(clearTempPriceOverride: true);
      } else {
        items[index] = items[index].copyWith(tempPriceOverride: event.newPrice);
      }
      emit(state.copyWith(cartItems: items));
    }
  }

  void _onClearCart(ClearCartEvent event, Emitter<BillingState> emit) {
    emit(BillingState(billingMode: state.billingMode));
  }

  /// Toggle between Wholesale and Retail mode
  /// This triggers recalculation of all cart items (Recalculate Behavior)
  void _onToggleBillingMode(
      ToggleBillingModeEvent event, Emitter<BillingState> emit) {
    final newMode = state.billingMode == BillingMode.wholesale
        ? BillingMode.retail
        : BillingMode.wholesale;
    emit(state.copyWith(billingMode: newMode));
  }

  /// Explicitly set the billing mode
  /// This triggers recalculation of all cart items (Recalculate Behavior)
  void _onSetBillingMode(
      SetBillingModeEvent event, Emitter<BillingState> emit) {
    emit(state.copyWith(billingMode: event.mode));
  }

  Future<void> _onPrintReceipt(
      PrintReceiptEvent event, Emitter<BillingState> emit) async {
    final printerHelper = PrinterHelper();

    if (!printerHelper.isConnected) {
      final savedMac = HiveDatabase.settingsBox.get('printer_mac');
      if (savedMac != null) {
        final connected = await printerHelper.connect(savedMac);
        if (!connected) {
          emit(state.copyWith(
              error: 'Failed to auto-connect to printer!', clearError: false));
          emit(state.copyWith(clearError: true));
          return;
        }
      } else {
        emit(state.copyWith(
            error: 'Printer not connected & no saved printer found!',
            clearError: false));
        emit(state.copyWith(clearError: true));
        return;
      }
    }

    emit(state.copyWith(
        isPrinting: true, printSuccess: false, clearError: true));

    try {
      final items = state.cartItems
          .map((item) => {
                'name': item.product.name,
                'qty': item.quantity,
                'unit': item.product.unit,
                'price': item.getUnitPrice(state.billingMode),
                'total': item.getTotal(state.billingMode),
              })
          .toList();

      await printerHelper.printReceipt(
          shopName: event.shopName,
          address1: event.address1,
          address2: event.address2,
          phone: event.phone,
          items: items,
          total: state.totalAmount,
          footer: event.footer);

      // Save sale to database
      await _saveSale(
        cartItems: state.cartItems,
        billingMode: state.billingMode,
        customerName: event.customerName,
        customerPhone: event.customerPhone,
        paymentMethod: event.paymentMethod,
        customerId: event.customerId,
        isEditMode: state.isEditMode,
        originalSaleId: state.originalSaleId,
      );

      emit(state.copyWith(isPrinting: false, printSuccess: true));
    } catch (e) {
      emit(state.copyWith(
          isPrinting: false, error: 'Print failed: $e', clearError: false));
      // Reset error instantly avoids sticky error
      emit(state.copyWith(clearError: true));
    }
  }

  Future<void> _onLoadSaleForEdit(
      LoadSaleForEditEvent event, Emitter<BillingState> emit) async {
    // Load the existing sale from Hive
    try {
      final saleBox = HiveDatabase.salesBox;
      final saleModel = saleBox.get(event.saleId);
      
      if (saleModel == null) {
        emit(state.copyWith(error: 'Sale not found'));
        return;
      }
      
      final sale = saleModel.toEntity();
      
      // Convert sale items to cart items
      final cartItems = <CartItem>[];
      
      for (final saleItem in sale.items) {
        // Find the product from product box
        final productBox = HiveDatabase.productBox;
        Product? product;
        
        for (final key in productBox.keys) {
          final p = productBox.get(key);
          if (p != null && p.id == saleItem.productId) {
            product = p.toEntity();
            break;
          }
        }
        
        if (product != null) {
          cartItems.add(CartItem(
            product: product,
            quantity: saleItem.quantity.toDouble(),
          ));
        }
      }
      
      // Set edit mode state with all necessary data
      // CRITICAL: Also store original date for preservation
      emit(state.copyWith(
        cartItems: cartItems,
        isEditMode: true,
        originalSaleId: event.saleId,
        editCustomerName: event.customerName,
        editCustomerPhone: event.customerPhone,
        editIsCreditSale: event.isCreditSale,
        editCustomerId: event.customerId,
        editBillingMode: event.billingMode,
        billingMode: event.billingMode,
        // Store original date for preservation
        // The date is available in sale.dateTime
      ));
    } catch (e) {
      emit(state.copyWith(error: 'Failed to load sale: $e'));
    }
  }

  void _onClearEditMode(
      ClearEditModeEvent event, Emitter<BillingState> emit) {
    emit(state.copyWith(clearEditMode: true));
  }

  Future<void> _saveSale({
    required List<CartItem> cartItems,
    required BillingMode billingMode,
    String? customerName,
    String? customerPhone,
    String? paymentMethod,
    String? customerId,
    bool isEditMode = false,
    String? originalSaleId,
  }) async {
    try {
      // Determine the date - preserve original in edit mode, use current for new sales
      DateTime saleDateTime;
      
      if (isEditMode && originalSaleId != null) {
        // EDIT MODE: Preserve the original date
        final existingSale = HiveDatabase.salesBox.get(originalSaleId);
        saleDateTime = existingSale?.dateTime ?? DateTime.now();
      } else {
        // NEW MODE: Use current date/time
        saleDateTime = DateTime.now();
      }
      
      String saleId;
      String? invoiceNumber;
      
      if (isEditMode && originalSaleId != null) {
        // In edit mode - use original sale ID and invoice number
        saleId = originalSaleId;
        
        // Get existing invoice number from the original sale
        final existingSale = HiveDatabase.salesBox.get(originalSaleId);
        invoiceNumber = existingSale?.invoiceNumber;
      } else {
        // New sale - generate new ID and invoice number
        saleId = saleDateTime.millisecondsSinceEpoch.toString();
        
        // Generate sequential invoice number
        final invoiceCounterBox = HiveDatabase.settingsBox;
        int invoiceCounter = invoiceCounterBox.get('invoice_counter', defaultValue: 0) as int;
        invoiceCounter++;
        invoiceNumber = 'INV-${invoiceCounter.toString().padLeft(5, '0')}';
        await invoiceCounterBox.put('invoice_counter', invoiceCounter);
      }
      
      final saleItems = cartItems.map((item) {
        return SaleItem(
          productId: item.product.id,
          productName: item.product.name,
          price: item.getUnitPrice(billingMode),
          quantity: item.quantity.toInt(),
          total: item.getTotal(billingMode),
          unit: item.product.unit,
        );
      }).toList();

      final subtotal = cartItems.fold<double>(
        0,
        (sum, item) => sum + item.getTotal(billingMode),
      );

      // Determine payment method - default to Cash if not specified
      final effectivePaymentMethod = paymentMethod ?? 'Cash';

      final sale = SaleRecord(
        id: saleId,
        dateTime: saleDateTime,
        invoiceNumber: invoiceNumber,
        items: saleItems,
        subtotal: subtotal,
        total: subtotal, // Can add tax calculation here if needed
        customerName: customerName,
        customerPhone: customerPhone,
        customerId: customerId, // Store customer ID for credit sales
        paymentMethod: effectivePaymentMethod,
        notes: null,
      );

      // Decrement stock for each item (allowing negative stock)
      final productBox = HiveDatabase.productBox;
      for (final item in cartItems) {
        final productKey = productBox.keys.firstWhere(
          (key) => productBox.get(key)?.id == item.product.id,
          orElse: () => null,
        );
        if (productKey != null) {
          final product = productBox.get(productKey);
          if (product != null) {
            final newStock = product.stock - item.quantity.toInt();
            final updatedProduct = ProductModel(
              id: product.id,
              name: product.name,
              barcode: product.barcode,
              price: product.price,
              stock: newStock,
              ws: product.ws,
              mrp: product.mrp,
              batchNo: product.batchNo,
              unit: product.unit,
            );
            await productBox.put(productKey, updatedProduct);
          }
        }
      }

      final saleModel = SaleRecordModel(
        id: sale.id,
        dateTime: sale.dateTime,
        invoiceNumber: sale.invoiceNumber,
        items: sale.items.map((item) => SaleItemModel(
          productId: item.productId,
          productName: item.productName,
          price: item.price,
          quantity: item.quantity,
          total: item.total,
        )).toList(),
        subtotal: sale.subtotal,
        total: sale.total,
        customerName: sale.customerName,
        customerPhone: sale.customerPhone,
        customerId: sale.customerId,
        paymentMethod: sale.paymentMethod,
        notes: sale.notes,
      );

      await HiveDatabase.salesBox.put(sale.id, saleModel);
    } catch (e) {
      // Log error but don't fail the checkout
      debugPrint('Failed to save sale: $e');
    }
  }
}
