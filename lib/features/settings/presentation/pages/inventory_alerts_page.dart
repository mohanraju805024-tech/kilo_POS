import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../product/domain/entities/product.dart';
import '../../../product/data/models/product_model.dart';
import '../bloc/inventory_alert_cubit.dart';
import '../bloc/inventory_alert_state.dart';
import '../../data/models/supplier_order_item_model.dart';

class InventoryAlertsPage extends StatefulWidget {
  const InventoryAlertsPage({super.key});

  @override
  State<InventoryAlertsPage> createState() => _InventoryAlertsPageState();
}

class _InventoryAlertsPageState extends State<InventoryAlertsPage> {
  final Set<String> _selectedProductIds = {};

  @override
  void initState() {
    super.initState();
    context.read<InventoryAlertCubit>().loadLowStockProducts();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Inventory Alerts',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.chevron_left,
              size: 28, color: Theme.of(context).primaryColor),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.shopping_cart),
            onPressed: () => context.push('/settings/supplier-orders'),
            tooltip: 'View Supplier Orders',
          ),
        ],
      ),
      body: BlocBuilder<InventoryAlertCubit, InventoryAlertState>(
        builder: (context, state) {
          if (state is InventoryAlertLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is InventoryAlertError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 48, color: Colors.red),
                  const SizedBox(height: 16),
                  Text(state.message),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      context.read<InventoryAlertCubit>().loadLowStockProducts();
                    },
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          if (state is InventoryAlertLoaded) {
            if (state.products.isEmpty) {
              return _buildEmptyState();
            }

            return _buildProductList(state.products);
          }

          return const SizedBox.shrink();
        },
      ),
      floatingActionButton: _selectedProductIds.isNotEmpty
          ? FloatingActionButton.extended(
              onPressed: _showTransferConfirmation,
              backgroundColor: Theme.of(context).primaryColor,
              icon: const Icon(Icons.add_shopping_cart, color: Colors.white),
              label: Text(
                'Add to Order (${_selectedProductIds.length})',
                style: const TextStyle(color: Colors.white),
              ),
            )
          : null,
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.check_circle_outline, size: 80, color: Colors.green[300]),
          const SizedBox(height: 24),
          const Text(
            'All Products are Sufficiently Stocked!',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'No products below their alert thresholds.',
            style: TextStyle(color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  Widget _buildProductList(List<Product> products) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          color: Colors.red[50],
          child: Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.red[700]),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '${products.length} product${products.length == 1 ? '' : 's'} out of stock',
                  style: TextStyle(
                    color: Colors.red[700],
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (_selectedProductIds.isNotEmpty)
                TextButton(
                  onPressed: () {
                    setState(() {
                      _selectedProductIds.clear();
                    });
                  },
                  child: const Text('Clear Selection'),
                ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: products.length,
            itemBuilder: (context, index) {
              final product = products[index];
              return _buildProductItem(product);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildProductItem(Product product) {
    final isSelected = _selectedProductIds.contains(product.id);
    
    return InkWell(
      onTap: () {
        setState(() {
          if (isSelected) {
            _selectedProductIds.remove(product.id);
          } else {
            _selectedProductIds.add(product.id);
          }
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: Colors.grey[100]!)),
          color: isSelected ? Colors.blue[50] : null,
        ),
        child: Row(
          children: [
            Checkbox(
              value: isSelected,
              onChanged: (value) {
                setState(() {
                  if (value == true) {
                    _selectedProductIds.add(product.id);
                  } else {
                    _selectedProductIds.remove(product.id);
                  }
                });
              },
            ),
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.red[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.inventory_2, color: Colors.red[700]),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Barcode: ${product.barcode}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Alert Threshold: ${product.alertQuantity.toStringAsFixed(0)}',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.red[400],
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: product.stock == 0 ? Colors.red[100] : Colors.orange[100],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Qty: ${product.stock}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: product.stock == 0 ? Colors.red[700] : Colors.orange[700],
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '₹${product.price.toStringAsFixed(2)}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.notifications_off, color: Colors.grey),
              onPressed: () => _showMuteDialog(product),
              tooltip: 'Mute Alert',
            ),
          ],
        ),
      ),
    );
  }

  void _showMuteDialog(Product product) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Mute Alert for ${product.name}?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: const Text('1 Week'),
                onTap: () => _muteProduct(product, 7),
              ),
              ListTile(
                title: const Text('1 Month'),
                onTap: () => _muteProduct(product, 30),
              ),
              ListTile(
                title: const Text('Forever'),
                onTap: () => _muteProductForever(product),
              ),
              ListTile(
                title: const Text('Cancel'),
                onTap: () => Navigator.pop(context),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _muteProduct(Product product, int days) async {
    try {
      final box = Hive.box<ProductModel>('products');
      final existingProduct = box.get(product.id);
      
      if (existingProduct != null) {
        final updatedProduct = ProductModel(
          id: existingProduct.id,
          name: existingProduct.name,
          barcode: existingProduct.barcode,
          price: existingProduct.price,
          stock: existingProduct.stock,
          ws: existingProduct.ws,
          mrp: existingProduct.mrp,
          batchNo: existingProduct.batchNo,
          unit: existingProduct.unit,
          alertQuantity: existingProduct.alertQuantity,
          isAlertIgnored: false,
          ignoreAlertUntil: DateTime.now().add(Duration(days: days)),
        );
        
        await box.put(product.id, updatedProduct);
      }
      
      if (mounted) {
        Navigator.pop(context);
        context.read<InventoryAlertCubit>().loadLowStockProducts();
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _muteProductForever(Product product) async {
    try {
      final box = Hive.box<ProductModel>('products');
      final existingProduct = box.get(product.id);
      
      if (existingProduct != null) {
        final updatedProduct = ProductModel(
          id: existingProduct.id,
          name: existingProduct.name,
          barcode: existingProduct.barcode,
          price: existingProduct.price,
          stock: existingProduct.stock,
          ws: existingProduct.ws,
          mrp: existingProduct.mrp,
          batchNo: existingProduct.batchNo,
          unit: existingProduct.unit,
          alertQuantity: existingProduct.alertQuantity,
          isAlertIgnored: true,
          ignoreAlertUntil: null,
        );
        
        await box.put(product.id, updatedProduct);
      }
      
      if (mounted) {
        Navigator.pop(context);
        context.read<InventoryAlertCubit>().loadLowStockProducts();
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  void _showTransferConfirmation() {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Transfer to Supplier Orders'),
          content: Text(
            'Transfer ${_selectedProductIds.length} item${_selectedProductIds.length == 1 ? '' : 's'} to Supplier Orders?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                _transferToSupplierOrders();
              },
              child: const Text('Transfer'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _transferToSupplierOrders() async {
    try {
      final productBox = Hive.box<ProductModel>('products');
      final orderBox = Hive.box<SupplierOrderItemModel>('supplier_orders');
      
      for (final productId in _selectedProductIds) {
        final product = productBox.get(productId);
        if (product != null) {
          // Default to alertQuantity or 1, use product's unit
          final orderItem = SupplierOrderItemModel(
            productName: product.name,
            wantedQty: product.alertQuantity > 0 ? product.alertQuantity : 1,
            unit: product.unit ?? 'units',
            productId: product.id,
          );
          
          await orderBox.add(orderItem);
        }
      }
      
      if (mounted) {
        setState(() {
          _selectedProductIds.clear();
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Items added to Supplier Orders'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }
}
