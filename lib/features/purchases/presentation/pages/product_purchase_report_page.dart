import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';
import '../../../../core/data/hive_database.dart';
import '../../../../features/product/domain/entities/product.dart';
import '../../../../features/product/data/models/product_model.dart';
import '../../data/models/purchase_record_model.dart';
import '../../domain/entities/purchase_record.dart';
import '../../domain/entities/purchase_item.dart';

class ProductPurchaseReportPage extends StatefulWidget {
  const ProductPurchaseReportPage({super.key});

  @override
  State<ProductPurchaseReportPage> createState() =>
      _ProductPurchaseReportPageState();
}

class _ProductPurchaseReportPageState extends State<ProductPurchaseReportPage> {
  // State Variables
  late DateTime fromDate;
  late DateTime toDate;
  Product? selectedProduct;
  double totalQuantityBought = 0.0;
  double totalPurchaseCost = 0.0;
  List<PurchaseRecord> purchaseHistory = [];
  List<Product> _products = [];
  String? errorMessage;

  // For product search
  final TextEditingController _productSearchController =
      TextEditingController();
  List<Product> _filteredProducts = [];
  bool _isSearchingProducts = false;

  @override
  void initState() {
    super.initState();
    // Default: beginning of current month
    final now = DateTime.now();
    fromDate = DateTime(now.year, now.month, 1);
    toDate = DateTime(now.year, now.month, now.day, 23, 59, 59);
    _loadProducts();
  }

  @override
  void dispose() {
    _productSearchController.dispose();
    super.dispose();
  }

  Future<void> _loadProducts() async {
    try {
      if (!Hive.isBoxOpen(HiveDatabase.productBoxName)) {
        await Hive.openBox<ProductModel>(HiveDatabase.productBoxName);
      }
      final box = HiveDatabase.productBox;
      final products = box.values.toList();
      setState(() {
        _products = products;
        _filteredProducts = products;
      });
    } catch (e) {
      debugPrint('Error loading products: $e');
    }
  }

  void _filterProducts(String query) {
    setState(() {
      _isSearchingProducts = true;
      if (query.isEmpty) {
        _filteredProducts = _products;
      } else {
        _filteredProducts = _products
            .where((p) =>
                p.name.toLowerCase().contains(query.toLowerCase()) ||
                p.barcode.toLowerCase().contains(query.toLowerCase()))
            .toList();
      }
    });
  }

  void _selectProduct(Product product) {
    setState(() {
      selectedProduct = product;
      _productSearchController.text = product.name;
      _isSearchingProducts = false;
      _filteredProducts = _products;
    });
    _calculateProductPurchases();
  }

  Future<void> _selectDate(bool isFromDate) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isFromDate ? fromDate : toDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        if (isFromDate) {
          fromDate = DateTime(picked.year, picked.month, picked.day);
        } else {
          toDate = DateTime(
              picked.year, picked.month, picked.day, 23, 59, 59);
        }
      });
      if (selectedProduct != null) {
        _calculateProductPurchases();
      }
    }
  }

  Future<void> _calculateProductPurchases() async {
    if (selectedProduct == null) return;

    setState(() {
      errorMessage = null;
    });

    try {
      // Fix date boundaries: ensure fromDate is start of day, toDate is end of day
      final start = DateTime(fromDate.year, fromDate.month, fromDate.day);
      final end = DateTime(toDate.year, toDate.month, toDate.day, 23, 59, 59);

      double totalQty = 0.0;
      double totalCost = 0.0;
      List<PurchaseRecord> history = [];

      // Safe Box Access: Ensure Hive box is open
      if (!Hive.isBoxOpen(HiveDatabase.purchaseBoxName)) {
        await Hive.openBox<PurchaseRecordModel>(HiveDatabase.purchaseBoxName);
      }
      final purchaseBox = HiveDatabase.purchaseBox;
      final allPurchases = purchaseBox.values.toList();

      for (final purchase in allPurchases) {
        final createdAt = purchase.createdAt;

        // Filter by date range using fixed boundaries
        if (createdAt.isAfter(start.subtract(const Duration(seconds: 1))) &&
            createdAt.isBefore(end.add(const Duration(seconds: 1)))) {
          // Iterate through items
          for (final item in purchase.items) {
            if (item.productName.toLowerCase() ==
                selectedProduct!.name.toLowerCase()) {
              totalQty += item.quantity;
              totalCost += item.quantity * item.purchasePrice;
              if (!history.any((p) => p.id == purchase.id)) {
                history.add(purchase.toEntity());
              }
            }
          }
        }
      }

      setState(() {
        totalQuantityBought = totalQty;
        totalPurchaseCost = totalCost;
        // Sort by date descending
        history.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        purchaseHistory = history;
      });
    } catch (e) {
      setState(() {
        errorMessage = e.toString();
      });
      debugPrint('Error calculating purchases: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Item-wise Purchase Analytics',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.chevron_left,
              size: 28, color: Theme.of(context).primaryColor),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Column(
        children: [
          // Top Section - Filters
          _buildFiltersSection(),

          // Error Display
          if (errorMessage != null)
            Container(
              padding: const EdgeInsets.all(16),
              color: Colors.red.shade100,
              child: Text('Error: $errorMessage',
                  style: const TextStyle(color: Colors.red)),
            ),

          // Middle Section - Summary Cards
          _buildSummaryCards(),

          // Bottom Section - Detailed Ledger
          Expanded(
            child: _buildDetailedLedger(),
          ),
        ],
      ),
    );
  }

  Widget _buildFiltersSection() {
    final dateFormat = DateFormat('dd MMM yyyy');
    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Date Range Row
          Row(
            children: [
              Expanded(
                child: _buildDatePicker(
                  label: 'From',
                  date: fromDate,
                  dateFormat: dateFormat,
                  onTap: () => _selectDate(true),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildDatePicker(
                  label: 'To',
                  date: toDate,
                  dateFormat: dateFormat,
                  onTap: () => _selectDate(false),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Product Search/Autocomplete
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Select Product',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 4),
              TextField(
                controller: _productSearchController,
                onChanged: _filterProducts,
                decoration: InputDecoration(
                  hintText: 'Search product by name or barcode',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _productSearchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _productSearchController.clear();
                            setState(() {
                              selectedProduct = null;
                              _isSearchingProducts = false;
                              _filteredProducts = _products;
                              totalQuantityBought = 0.0;
                              totalPurchaseCost = 0.0;
                              purchaseHistory = [];
                            });
                          },
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: Colors.grey),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                ),
              ),
              // Search Results Dropdown
              if (_isSearchingProducts && _filteredProducts.isNotEmpty)
                Container(
                  constraints: const BoxConstraints(maxHeight: 200),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: _filteredProducts.length,
                    itemBuilder: (context, index) {
                      final product = _filteredProducts[index];
                      return ListTile(
                        dense: true,
                        title: Text(product.name),
                        subtitle: Text(
                            'Barcode: ${product.barcode} | Stock: ${product.stock}'),
                        onTap: () => _selectProduct(product),
                      );
                    },
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDatePicker({
    required String label,
    required DateTime date,
    required DateFormat dateFormat,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 8,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              dateFormat.format(date),
              style: const TextStyle(fontSize: 14),
            ),
            const Icon(Icons.calendar_today, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCards() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          // Card 1: Total Quantity Purchased
          Expanded(
            child: Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.inventory_2,
                            size: 20, color: Theme.of(context).primaryColor),
                        const SizedBox(width: 8),
                        const Text(
                          'Total Qty Purchased',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      selectedProduct != null
                          ? totalQuantityBought.toStringAsFixed(
                              totalQuantityBought ==
                                      totalQuantityBought.roundToDouble()
                                  ? 0
                                  : 2)
                          : '-',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          // Card 2: Total Spent
          Expanded(
            child: Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.currency_rupee,
                            size: 20, color: Theme.of(context).primaryColor),
                        const SizedBox(width: 8),
                        const Text(
                          'Total Spent',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      selectedProduct != null
                          ? '₹${totalPurchaseCost.toStringAsFixed(2)}'
                          : '-',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailedLedger() {
    if (selectedProduct == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'Select a product to view purchase analytics',
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }

    if (purchaseHistory.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.receipt_long_outlined, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'No purchases found for "${selectedProduct!.name}"\nin this period',
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: purchaseHistory.length,
      itemBuilder: (context, index) {
        final purchase = purchaseHistory[index];
        // Find the specific quantity for this product
        double itemQty = 0.0;
        double itemCost = 0.0;
        for (final item in purchase.items) {
          if (item.productName.toLowerCase() ==
              selectedProduct!.name.toLowerCase()) {
            itemQty += item.quantity;
            itemCost += item.quantity * item.purchasePrice;
          }
        }

        final dateFormat = DateFormat('dd MMM yyyy, hh:mm a');
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            contentPadding: const EdgeInsets.all(12),
            title: Text(
              purchase.supplierName,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Text(
                  dateFormat.format(purchase.createdAt),
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Bill ID: ${purchase.id}',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey[500],
                  ),
                ),
              ],
            ),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  'Qty: ${itemQty.toStringAsFixed(itemQty == itemQty.roundToDouble() ? 0 : 2)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '₹${itemCost.toStringAsFixed(2)}',
                  style: TextStyle(
                    color: Theme.of(context).primaryColor,
                    fontWeight: FontWeight.w500,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}