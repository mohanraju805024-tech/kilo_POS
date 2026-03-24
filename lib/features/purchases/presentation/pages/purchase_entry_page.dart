import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../product/domain/entities/product.dart';
import '../../../product/presentation/bloc/product_bloc.dart';
import '../../../product/presentation/bloc/product_bloc.dart';
import '../../domain/entities/payment_method.dart';
import '../../domain/entities/purchase_record.dart';
import '../../domain/entities/supplier.dart';
import '../bloc/purchase_entry_cubit.dart';
import '../bloc/purchase_entry_cubit.dart';
import '../bloc/purchase_history_bloc.dart';
import '../bloc/supplier_bloc.dart';

class PurchaseEntryPage extends StatefulWidget {
  final PurchaseRecord? existingPurchase;

  const PurchaseEntryPage({super.key, this.existingPurchase});

  @override
  State<PurchaseEntryPage> createState() => _PurchaseEntryPageState();
}

class _PurchaseEntryPageState extends State<PurchaseEntryPage> {
  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode();
  final _supplierSearchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Initialize purchase entry with error handling
    _initializePurchase();
  }

  Future<void> _initializePurchase() async {
    try {
      // Load suppliers and products
      context.read<SupplierBloc>().add(LoadSuppliers());
      context.read<ProductBloc>().add(LoadProducts());

      // Initialize the cubit with proper error handling
      await context.read<PurchaseEntryCubit>().initializePurchase();

      // If editing existing purchase, load it
      if (widget.existingPurchase != null) {
        final purchase = widget.existingPurchase!;
        // Find the supplier from the list
        final supplierState = context.read<SupplierBloc>().state;
        final supplier = supplierState.suppliers.firstWhere(
          (s) => s.id == purchase.supplierId,
          orElse: () => purchase.supplierId.isNotEmpty
              ? const Supplier(id: '', name: 'Unknown')
              : const Supplier(id: '', name: ''),
        );
        if (supplier.id.isNotEmpty) {
          context.read<PurchaseEntryCubit>().loadPurchaseForEdit(
                supplier,
                purchase.items,
                paymentMethod: purchase.paymentMethod,
              );
        }
      }
    } catch (e, stackTrace) {
      // Set error state if initialization fails
      if (mounted) {
        context.read<PurchaseEntryCubit>().setError(
              'Failed to initialize purchase entry: ${e.toString()}',
            );
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    _supplierSearchController.dispose();
    super.dispose();
  }

  void _scanBarcode() async {
    final result = await context.push<String>('/scanner');
    if (result != null && result.isNotEmpty) {
      setState(() {
        _searchController.text = result;
      });
      // Trigger search with the scanned barcode
      final productBloc = context.read<ProductBloc>();
      final productState = productBloc.state;
      if (productState.status == ProductStatus.loaded) {
        context.read<PurchaseEntryCubit>().searchProducts(
              productState.products,
              result,
            );
      }
    }
  }

  void _handleBackNavigation() {
    final entryState = context.read<PurchaseEntryCubit>().state;
    if (entryState.cartItems.isNotEmpty) {
      // Show confirmation dialog if cart has items
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Cancel Purchase?'),
          content: const Text(
            'Are you sure you want to go back? All added items will be lost.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('No'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                context.read<PurchaseEntryCubit>().clearPurchase();
                context.pop();
              },
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Yes'),
            ),
          ],
        ),
      );
    } else {
      // Allow back navigation if cart is empty
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          _handleBackNavigation();
        }
      },
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        appBar: AppBar(
          title: Text(
            widget.existingPurchase != null ? 'Edit Purchase' : 'New Purchase',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          centerTitle: true,
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.chevron_left,
                size: 28, color: Theme.of(context).primaryColor),
            onPressed: _handleBackNavigation,
          ),
        actions: [
          // Delete button - only show when editing existing purchase
          if (widget.existingPurchase != null)
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: () => _showDeleteConfirmation(context),
              tooltip: 'Delete Purchase',
            ),
          BlocBuilder<PurchaseEntryCubit, PurchaseEntryState>(
            builder: (context, state) {
              if (state.cartItems.isNotEmpty) {
                return IconButton(
                  icon: const Icon(Icons.clear_all),
                  onPressed: () {
                    context.read<PurchaseEntryCubit>().clearPurchase();
                  },
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ],
      ),
      body: BlocBuilder<PurchaseEntryCubit, PurchaseEntryState>(
        builder: (context, entryState) {
          // Handle error state from PurchaseEntryCubit
          if (entryState.status == PurchaseEntryStatus.error) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline, color: Colors.red, size: 64),
                    const SizedBox(height: 16),
                    Text(
                      entryState.errorMessage ?? 'An error occurred',
                      style: const TextStyle(color: Colors.red, fontSize: 16),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => _initializePurchase(),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }

          // Handle loading state
          if (entryState.status == PurchaseEntryStatus.loading) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          return Column(
            children: [
              // Supplier Selection
              _buildSupplierSelector(entryState),

              // Product Search
              _buildProductSearch(entryState),

              // Search Results
              _buildSearchResults(entryState),

              // Cart Items
              Expanded(
                child: entryState.cartItems.isEmpty
                    ? _buildEmptyCart()
                    : _buildCartList(entryState),
              ),

              // Total and Save Button
              _buildBottomBar(entryState),
            ],
          );
        },
      ),
    ),
  );
  }

  Widget _buildSupplierSelector(PurchaseEntryState state) {
    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.white,
      child: BlocBuilder<SupplierBloc, SupplierState>(
        builder: (context, supplierState) {
          // Handle loading state
          if (supplierState.status == SupplierStatus.loading) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          
          // Handle error state
          if (supplierState.status == SupplierStatus.error) {
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Center(
                child: Text(
                  'Error loading suppliers: ${supplierState.message}',
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            );
          }
          
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Search field for supplier
              TextField(
                controller: _supplierSearchController,
                decoration: InputDecoration(
                  labelText: 'Search Supplier',
                  hintText: 'Type to search supplier...',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: Colors.grey[50],
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
                onChanged: (value) {
                  setState(() {}); // Rebuild to filter dropdown
                },
              ),
              const SizedBox(height: 12),
              // Filtered dropdown
              DropdownButtonFormField<String>(
                initialValue: state.selectedSupplier?.id,
                decoration: InputDecoration(
                  labelText: 'Select Supplier',
                  filled: true,
                  fillColor: Colors.grey[50],
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                items: supplierState.suppliers
                    .where((s) => _supplierSearchController.text.isEmpty ||
                        s.name.toLowerCase().contains(_supplierSearchController.text.toLowerCase()))
                    .map((supplier) {
                  return DropdownMenuItem(
                    value: supplier.id,
                    child: Text(supplier.name),
                  );
                }).toList(),
                onChanged: (supplierId) {
                  if (supplierId != null) {
                    final supplier = supplierState.suppliers.firstWhere(
                      (s) => s.id == supplierId,
                    );
                    context.read<PurchaseEntryCubit>().selectSupplier(supplier);
                  }
                },
                hint: const Text('Select a supplier'),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please select a supplier';
                  }
                  return null;
                },
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildProductSearch(PurchaseEntryState state) {
    return BlocBuilder<ProductBloc, ProductState>(
      builder: (context, productState) {
        // Handle loading state
        if (productState.status == ProductStatus.loading) {
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: Colors.white,
            child: const Center(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: CircularProgressIndicator(),
              ),
            ),
          );
        }
        
        // Handle error state
        if (productState.status == ProductStatus.error) {
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: Colors.white,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Error loading products: ${productState.message}',
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            ),
          );
        }
        
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          color: Colors.white,
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  focusNode: _searchFocusNode,
                  decoration: InputDecoration(
                    hintText: 'Search by name or scan barcode',
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: Colors.grey[100],
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                  onChanged: (query) {
                    if (productState.status == ProductStatus.loaded) {
                      context.read<PurchaseEntryCubit>().searchProducts(
                            productState.products,
                            query,
                          );
                    }
                  },
                ),
              ),
              const SizedBox(width: 8),
              Container(
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: IconButton(
                  icon: const Icon(Icons.qr_code_scanner),
                  onPressed: _scanBarcode,
                  color: AppTheme.primaryColor,
                  padding: const EdgeInsets.all(12),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSearchResults(PurchaseEntryState state) {
    if (state.searchResults.isEmpty && state.searchQuery.isNotEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        child: const Text('No products found'),
      );
    }

    if (state.searchResults.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      constraints: const BoxConstraints(maxHeight: 250),
      child: ListView.builder(
        shrinkWrap: true,
        itemCount: state.searchResults.length,
        itemBuilder: (context, index) {
          final product = state.searchResults[index];
          // Dark/contrasting card for product details
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF1E3A5F), // Dark blue for visibility
              borderRadius: BorderRadius.circular(12),
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              title: Text(
                product.name,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  // Show key details in contrasting style
                  Row(
                    children: [
                      _buildDarkInfoChip('Stock', product.stock.toString()),
                      const SizedBox(width: 8),
                      _buildDarkInfoChip('Price', '₹${product.price.toStringAsFixed(2)}'),
                      const SizedBox(width: 8),
                      _buildDarkInfoChip('MRP', '₹${product.mrp.toStringAsFixed(2)}'),
                      const SizedBox(width: 8),
                      _buildDarkInfoChip('Batch', '₹${product.batchNo}'),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Barcode: ${product.barcode}',
                    style: TextStyle(
                      color: Colors.grey[300],
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              trailing: const Icon(Icons.add_circle, color: Colors.green, size: 32),
              onTap: () => _showAddItemDialog(product),
            ),
          );
        },
      ),
    );
  }

  Widget _buildDarkInfoChip(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: Colors.grey[300],
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 12,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyCart() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.shopping_cart_outlined,
              size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'No items added',
            style: TextStyle(fontSize: 16, color: Colors.grey[600]),
          ),
          const SizedBox(height: 8),
          Text(
            'Search and add products',
            style: TextStyle(fontSize: 14, color: Colors.grey[400]),
          ),
        ],
      ),
    );
  }

  Widget _buildCartList(PurchaseEntryState state) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: state.cartItems.length,
      itemBuilder: (context, index) {
        final item = state.cartItems[index];
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey[100]!),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        item.productName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                      onPressed: () {
                        context.read<PurchaseEntryCubit>().removeItem(index);
                      },
                    ),
                  ],
                ),
                Text(
                  'Barcode: ${item.barcode}',
                  style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _buildInfoChip(
                          'Available', item.availableStock.toString()),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildInfoChip(
                          'Stock', item.quantity.toInt().toString()),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Editable WS and MRP rates
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        decoration: InputDecoration(
                          labelText: 'WS',
                          prefixText: '₹',
                          filled: true,
                          fillColor: Colors.grey[50],
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        ),
                        keyboardType: TextInputType.number,
                        controller: TextEditingController(
                          text: item.ws.toStringAsFixed(2),
                        ),
                        onChanged: (value) {
                          final ws = double.tryParse(value);
                          if (ws != null) {
                            context
                                .read<PurchaseEntryCubit>()
                                .updateItemWs(index, ws);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        decoration: InputDecoration(
                          labelText: 'MRP',
                          prefixText: '₹',
                          filled: true,
                          fillColor: Colors.grey[50],
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        ),
                        keyboardType: TextInputType.number,
                        controller: TextEditingController(
                          text: item.mrp.toStringAsFixed(2),
                        ),
                        onChanged: (value) {
                          final mrp = double.tryParse(value);
                          if (mrp != null) {
                            context
                                .read<PurchaseEntryCubit>()
                                .updateItemMrp(index, mrp);
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextField(
                        decoration: InputDecoration(
                          labelText: 'Purchase Price',
                          prefixText: '₹',
                          filled: true,
                          fillColor: Colors.grey[50],
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        keyboardType: TextInputType.number,
                        controller: TextEditingController(
                          text: item.purchasePrice.toStringAsFixed(2),
                        ),
                        onChanged: (value) {
                          final price = double.tryParse(value);
                          if (price != null) {
                            context
                                .read<PurchaseEntryCubit>()
                                .updateItemPrice(index, price);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 1,
                      child: TextField(
                        decoration: InputDecoration(
                          labelText: 'Qty',
                          filled: true,
                          fillColor: Colors.grey[50],
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        keyboardType: TextInputType.number,
                        controller: TextEditingController(
                          text: item.quantity.toInt().toString(),
                        ),
                        onChanged: (value) {
                          final qty = double.tryParse(value);
                          if (qty != null) {
                            context
                                .read<PurchaseEntryCubit>()
                                .updateItemQuantity(index, qty);
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    'Total: ₹${item.total.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Colors.green,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildInfoChip(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 10, color: Colors.grey[600]),
          ),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar(PurchaseEntryState state) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Total Amount',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '₹${state.totalAmount.toStringAsFixed(2)}',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Payment Method Toggle
            _buildPaymentMethodToggle(state),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: PrimaryButton(
                label: widget.existingPurchase != null ? 'Update Purchase' : 'Save Purchase',
                onPressed: state.canSave ? () => _savePurchase(state) : null,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentMethodToggle(PurchaseEntryState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Payment Method',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Colors.grey,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _buildPaymentOption(
                label: 'Cash',
                icon: Icons.money,
                isSelected: state.paymentMethod == PaymentMethod.cash,
                onTap: () => context.read<PurchaseEntryCubit>().setPaymentMethod(PaymentMethod.cash),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildPaymentOption(
                label: 'Credit',
                icon: Icons.account_balance,
                isSelected: state.paymentMethod == PaymentMethod.credit,
                onTap: state.canUseCredit
                    ? () => context.read<PurchaseEntryCubit>().setPaymentMethod(PaymentMethod.credit)
                    : null,
                isDisabled: !state.canUseCredit,
              ),
            ),
          ],
        ),
        if (!state.canUseCredit && state.selectedSupplier == null)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(
              'Select a supplier to use Credit payment',
              style: TextStyle(
                fontSize: 12,
                color: Colors.orange,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildPaymentOption({
    required String label,
    required IconData icon,
    required bool isSelected,
    required VoidCallback? onTap,
    bool isDisabled = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.primaryColor.withValues(alpha: 0.1)
              : Colors.grey[100],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppTheme.primaryColor : Colors.grey[300]!,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: isSelected
                  ? AppTheme.primaryColor
                  : (isDisabled ? Colors.grey[400] : Colors.grey[600]),
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isSelected
                    ? AppTheme.primaryColor
                    : (isDisabled ? Colors.grey[400] : Colors.grey[700]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddItemDialog(Product product) {
    final qtyController = TextEditingController(text: '1');
    final priceController =
        TextEditingController(text: product.price.toStringAsFixed(2));

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom,
          left: 16,
          right: 16,
          top: 16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              product.name,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              'Barcode: ${product.barcode}',
              style: TextStyle(color: Colors.grey[600]),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: qtyController,
                    decoration: const InputDecoration(labelText: 'Quantity'),
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextField(
                    controller: priceController,
                    decoration: const InputDecoration(
                      labelText: 'Purchase Price',
                      prefixText: '₹',
                    ),
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  final qty = double.tryParse(qtyController.text) ?? 1;
                  final price = double.tryParse(priceController.text) ?? 0;
                  context.read<PurchaseEntryCubit>().addItem(
                        product,
                        qty,
                        price,
                      );
                  context.read<PurchaseEntryCubit>().clearSearch();
                  _searchController.clear();
                  // Dismiss keyboard and hide search suggestion overlay
                  FocusScope.of(context).unfocus();
                  Navigator.pop(ctx);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text('Add to Purchase'),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  void _savePurchase(PurchaseEntryState state) {
    final now = DateTime.now();
    final purchase = PurchaseRecord(
      id: widget.existingPurchase?.id ?? const Uuid().v4(),
      supplierId: state.selectedSupplier!.id,
      supplierName: state.selectedSupplier!.name,
      items: state.cartItems,
      totalAmount: state.totalAmount,
      paymentMethod: state.paymentMethod,
      createdAt: widget.existingPurchase?.createdAt ?? now,
      updatedAt: now,
    );

    if (widget.existingPurchase != null) {
      context.read<PurchaseHistoryBloc>().add(UpdatePurchase(purchase));
    } else {
      context.read<PurchaseHistoryBloc>().add(SavePurchase(purchase));
    }

    context.read<PurchaseEntryCubit>().clearPurchase();
    context.pop();
  }

  void _showDeleteConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Purchase?'),
        content: const Text(
          'Are you sure you want to delete this purchase? '
          'This will revert the inventory quantities that were added '
          'when this purchase was originally saved.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _deletePurchase();
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _deletePurchase() {
    if (widget.existingPurchase != null) {
      // Trigger delete in the history bloc
      context.read<PurchaseHistoryBloc>().add(
            DeletePurchase(widget.existingPurchase!.id),
          );
      // Clear the purchase entry cubit
      context.read<PurchaseEntryCubit>().clearPurchase();
      // Navigate back to purchase history
      context.pop();
    }
  }
}
