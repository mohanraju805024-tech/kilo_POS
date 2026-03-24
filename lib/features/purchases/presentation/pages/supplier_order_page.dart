import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../core/data/hive_database.dart';
import '../../../../core/data/pdf_service.dart';
import '../../../settings/data/models/supplier_order_item_model.dart';
import '../../domain/entities/supplier_order_item.dart';

class SupplierOrderPage extends StatefulWidget {
  const SupplierOrderPage({super.key});

  @override
  State<SupplierOrderPage> createState() => _SupplierOrderPageState();
}

class _SupplierOrderPageState extends State<SupplierOrderPage> {
  late Box<SupplierOrderItemModel> _supplierOrderBox;
  List<SupplierOrderItemModel> _items = [];

  @override
  void initState() {
    super.initState();
    _supplierOrderBox = HiveDatabase.supplierOrderBox;
    _loadItems();
  }

  void _loadItems() {
    setState(() {
      _items = _supplierOrderBox.values.toList();
    });
  }

  void _updateQuantity(int index, double delta) {
    final item = _items[index];
    final newQty = (item.wantedQty + delta).clamp(0, double.infinity);
    
    if (newQty != item.wantedQty) {
      setState(() {
        item.wantedQty = newQty;
        item.save();
      });
    }
  }

  void _clearList() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear List'),
        content: const Text('Are you sure you want to clear all items from the supplier order list?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              _supplierOrderBox.clear();
              _loadItems();
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Supplier order list cleared')),
              );
            },
            child: const Text('Clear', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Future<void> _generateAndShareOrder() async {
    if (_items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No items in the supplier order list')),
      );
      return;
    }

    try {
      // Show loading indicator
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: CircularProgressIndicator(),
        ),
      );

      // Generate unique order ID
      final orderId = DateTime.now().millisecondsSinceEpoch.toString();
      
      // Convert SupplierOrderItemModel to SupplierOrderItem entity
      final supplierOrderItems = _items.map((model) => SupplierOrderItem(
        productId: model.productId,
        productName: model.productName,
        unit: model.unit,
        currentStock: 0, // Current stock not stored in model, using 0 as placeholder
        requiredQty: model.wantedQty,
      )).toList();

      // Generate PDF
      final pdfBytes = await generateSupplierOrderPdf(
        items: supplierOrderItems,
        orderId: orderId,
      );

      // Get temporary directory
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/PO_$orderId.pdf');
      
      // Save PDF to file
      await file.writeAsBytes(pdfBytes);

      // Hide loading indicator
      if (mounted) Navigator.pop(context);

      // Share PDF via WhatsApp
      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Hello, please find our attached Purchase Order: PO_$orderId',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Purchase Order PO_$orderId generated successfully')),
        );
      }
    } catch (e) {
      // Hide loading indicator if still showing
      if (mounted) Navigator.pop(context);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error generating PDF: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Review Supplier Order'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep),
            onPressed: _items.isEmpty ? null : _clearList,
            tooltip: 'Clear List',
          ),
        ],
      ),
      body: _items.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.inventory_2_outlined,
                    size: 80,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No items in supplier order list',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Add items from inventory alerts',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[500],
                    ),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _items.length,
              itemBuilder: (context, index) {
                final item = _items[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.productName,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Unit: ${item.unit}',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        ),
                        Row(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.remove_circle_outline),
                              onPressed: item.wantedQty > 0
                                  ? () => _updateQuantity(index, -1)
                                  : null,
                              color: Colors.red,
                            ),
                            Container(
                              width: 60,
                              alignment: Alignment.center,
                              child: Text(
                                item.wantedQty.toStringAsFixed(0),
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.add_circle_outline),
                              onPressed: () => _updateQuantity(index, 1),
                              color: Colors.green,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
      bottomNavigationBar: _items.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: ElevatedButton.icon(
                  onPressed: _generateAndShareOrder,
                  icon: const Icon(Icons.picture_as_pdf),
                  label: const Text(
                    'Generate & Share Order',
                    style: TextStyle(fontSize: 16),
                  ),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ),
    );
  }
}
