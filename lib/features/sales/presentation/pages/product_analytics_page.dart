import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/data/hive_database.dart';
import '../../../product/data/models/product_model.dart';
import '../../../product/domain/entities/product.dart';
import '../../data/models/sale_record_model.dart';

class ProductAnalyticsPage extends StatefulWidget {
  const ProductAnalyticsPage({super.key});

  @override
  State<ProductAnalyticsPage> createState() => _ProductAnalyticsPageState();
}

class _ProductAnalyticsPageState extends State<ProductAnalyticsPage> {
  // State Variables
  late DateTime fromDate;
  late DateTime toDate;
  ProductModel? selectedProduct;
  
  double totalQuantitySold = 0.0;
  double totalRevenueAmount = 0.0;

  // Search functionality
  final TextEditingController _searchController = TextEditingController();
  List<ProductModel> _filteredProducts = [];
  bool _isSearchOverlayVisible = false;
  OverlayEntry? _searchOverlayEntry;

  @override
  void initState() {
    super.initState();
    // Set default dates: beginning of current month to today
    final now = DateTime.now();
    fromDate = DateTime(now.year, now.month, 1);
    toDate = DateTime(now.year, now.month, now.day, 23, 59, 59);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _removeSearchOverlay();
    super.dispose();
  }

  void _filterProducts(String query) {
    if (query.isEmpty) {
      setState(() {
        _filteredProducts = [];
      });
      _removeSearchOverlay();
      return;
    }

    final products = HiveDatabase.productBox.values.toList();
    final lowercaseQuery = query.toLowerCase();

    setState(() {
      _filteredProducts = products.where((product) {
        return product.name.toLowerCase().contains(lowercaseQuery) ||
               product.barcode.toLowerCase().contains(lowercaseQuery);
      }).take(10).toList();
    });

    if (_filteredProducts.isNotEmpty) {
      _showSearchOverlay();
    } else {
      _removeSearchOverlay();
    }
  }

  void _showSearchOverlay() {
    _removeSearchOverlay();

    final overlay = Overlay.of(context);

    _searchOverlayEntry = OverlayEntry(
      builder: (context) => Positioned(
        left: 16,
        right: 16,
        top: 280, // Adjust based on your layout
        child: Material(
          elevation: 12,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            constraints: const BoxConstraints(maxHeight: 250),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey[300]!),
            ),
            child: ListView.builder(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              itemCount: _filteredProducts.length,
              itemBuilder: (context, index) {
                final product = _filteredProducts[index];
                return ListTile(
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.inventory_2, color: Colors.grey),
                  ),
                  title: Text(
                    product.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                  subtitle: Text(
                    '₹${product.price.toStringAsFixed(2)}${product.unit != null ? '/${product.unit}' : ''}',
                    style: TextStyle(color: Colors.grey[600], fontSize: 12),
                  ),
                  trailing: Text(
                    'Stock: ${product.stock}',
                    style: TextStyle(
                      color: product.stock > 0 ? Colors.green : Colors.red,
                      fontSize: 12,
                    ),
                  ),
                  onTap: () {
                    _selectProduct(product);
                  },
                );
              },
            ),
          ),
        ),
      ),
    );

    overlay.insert(_searchOverlayEntry!);
    _isSearchOverlayVisible = true;
  }

  void _removeSearchOverlay() {
    _searchOverlayEntry?.remove();
    _searchOverlayEntry = null;
    _isSearchOverlayVisible = false;
  }

  void _selectProduct(ProductModel product) {
    setState(() {
      selectedProduct = product;
      _searchController.text = product.name;
    });
    _removeSearchOverlay();
    _calculateProductSales();
  }

  // The Calculation Logic
  void _calculateProductSales() {
    if (selectedProduct == null) return;

    // Reset totals
    double quantity = 0.0;
    double revenue = 0.0;

    // Fetch all sales from the Hive Sales box
    final salesBox = HiveDatabase.salesBox;
    final allSales = salesBox.values.toList();

    // Filter sales by date range
    final filteredSales = allSales.where((sale) {
      final saleDate = sale.dateTime;
      return saleDate.isAfter(fromDate.subtract(const Duration(seconds: 1))) &&
             saleDate.isBefore(toDate.add(const Duration(seconds: 1)));
    }).toList();

    // Iterate through filtered sales
    for (final sale in filteredSales) {
      // Iterate through sale items
      for (final item in sale.items) {
        // Check if item matches the selected product by name or ID
        if (item.productId == selectedProduct!.id || 
            item.productName.toLowerCase() == selectedProduct!.name.toLowerCase()) {
          // Add quantity to totalQuantitySold
          quantity += item.quantity;
          // Add total price to totalRevenueAmount (item.total already has quantity * price)
          revenue += item.total;
        }
      }
    }

    setState(() {
      totalQuantitySold = quantity;
      totalRevenueAmount = revenue;
    });
  }

  Future<void> _selectDate(BuildContext context, {required bool isFromDate}) async {
    final initialDate = isFromDate ? fromDate : toDate;

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );

    if (picked != null) {
      setState(() {
        if (isFromDate) {
          fromDate = DateTime(picked.year, picked.month, picked.day);
        } else {
          toDate = DateTime(picked.year, picked.month, picked.day, 23, 59, 59);
        }
      });
      
      // Recalculate if a product is selected
      if (selectedProduct != null) {
        _calculateProductSales();
      }
    }
  }

  void _clearProductSelection() {
    setState(() {
      selectedProduct = null;
      _searchController.clear();
      totalQuantitySold = 0.0;
      totalRevenueAmount = 0.0;
    });
    _removeSearchOverlay();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Item-wise Sales Report'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: GestureDetector(
        onTap: () {
          // Remove search overlay when tapping outside
          if (_isSearchOverlayVisible) {
            _removeSearchOverlay();
          }
        },
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Section (Filters)
              Card(
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Select Date Range',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _selectDate(context, isFromDate: true),
                              icon: const Icon(Icons.calendar_today, size: 18),
                              label: Text(
                                DateFormat('dd/MM/yyyy').format(fromDate),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Text('to', style: TextStyle(fontSize: 14)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _selectDate(context, isFromDate: false),
                              icon: const Icon(Icons.calendar_today, size: 18),
                              label: Text(
                                DateFormat('dd/MM/yyyy').format(toDate),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Select Product',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _searchController,
                        decoration: InputDecoration(
                          hintText: 'Search for a product...',
                          prefixIcon: const Icon(Icons.search),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          suffixIcon: _searchController.text.isNotEmpty || selectedProduct != null
                              ? IconButton(
                                  icon: const Icon(Icons.clear),
                                  onPressed: _clearProductSelection,
                                )
                              : null,
                        ),
                        onChanged: (value) {
                          _filterProducts(value);
                        },
                        onTap: () {
                          if (_filteredProducts.isNotEmpty) {
                            _showSearchOverlay();
                          }
                        },
                      ),
                      if (selectedProduct != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.green.shade50,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.green.shade200),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.check_circle, color: Colors.green, size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Selected: ${selectedProduct!.name}',
                                  style: const TextStyle(
                                    color: Colors.green,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              
              const SizedBox(height: 24),
              
              // Middle Section (Results)
              if (selectedProduct == null)
                _buildEmptyState()
              else
                _buildResultsCards(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.search,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'Search for a product to see its performance',
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey[600],
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Select a date range and search for a product above',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildResultsCards() {
    return Column(
      children: [
        // Product Info Card
        Card(
          elevation: 2,
          color: Theme.of(context).colorScheme.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.inventory_2, color: Colors.blue),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        selectedProduct!.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'ID: ${selectedProduct!.id}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        
        const SizedBox(height: 16),
        
        // Results Row
        Row(
          children: [
            // Card 1: Total Quantity Sold
            Expanded(
              child: Card(
                elevation: 4,
                child: Container(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.shopping_cart,
                        size: 40,
                        color: Colors.blue,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Total Quantity Sold',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Colors.grey,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${totalQuantitySold.toStringAsFixed(0)} ${selectedProduct?.unit ?? 'pcs'}',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            
            const SizedBox(width: 16),
            
            // Card 2: Total Revenue
            Expanded(
              child: Card(
                elevation: 4,
                child: Container(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.currency_rupee,
                        size: 40,
                        color: Colors.green,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Total Revenue',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Colors.grey,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '₹ ${totalRevenueAmount.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        
        const SizedBox(height: 24),
        
        // Summary Card
        Card(
          elevation: 2,
          color: Colors.amber.shade50,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Date Range:',
                      style: TextStyle(fontWeight: FontWeight.w500),
                    ),
                    Text(
                      '${DateFormat('dd/MM/yyyy').format(fromDate)} - ${DateFormat('dd/MM/yyyy').format(toDate)}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const Divider(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Average Price per Unit:',
                      style: TextStyle(fontWeight: FontWeight.w500),
                    ),
                    Text(
                      totalQuantitySold > 0 
                          ? '₹ ${(totalRevenueAmount / totalQuantitySold).toStringAsFixed(2)}'
                          : '₹ 0.00',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
