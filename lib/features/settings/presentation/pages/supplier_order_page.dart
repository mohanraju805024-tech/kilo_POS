import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import '../../data/models/supplier_order_item_model.dart';

class SupplierOrderPage extends StatefulWidget {
  const SupplierOrderPage({super.key});

  @override
  State<SupplierOrderPage> createState() => _SupplierOrderPageState();
}

class _SupplierOrderPageState extends State<SupplierOrderPage> {
  late Box<SupplierOrderItemModel> _orderBox;
  List<SupplierOrderItemModel> _orderItems = [];

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    final box = Hive.box<SupplierOrderItemModel>('supplier_orders');
    setState(() {
      _orderBox = box;
      _orderItems = box.values.toList();
    });
  }

  Future<void> _updateQuantity(int index, double newQuantity) async {
    if (newQuantity > 0) {
      final item = _orderItems[index];
      item.wantedQty = newQuantity;
      await item.save();
      await _loadOrders();
    }
  }

  Future<void> _updateUnit(int index, String newUnit) async {
    final item = _orderItems[index];
    item.unit = newUnit;
    await item.save();
    await _loadOrders();
  }

  Future<void> _deleteItem(int index) async {
    final item = _orderItems[index];
    await item.delete();
    await _loadOrders();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Item marked as ordered'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  void _showClearAllConfirmation() {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Clear All Orders'),
          content: const Text(
            'Are you sure you want to clear all supplier orders? This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () async {
                Navigator.pop(dialogContext);
                await _orderBox.clear();
                await _loadOrders();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('All orders cleared'),
                      backgroundColor: Colors.orange,
                    ),
                  );
                }
              },
              child: const Text('Clear All'),
            ),
          ],
        );
      },
    );
  }

  Future<Uint8List> _generatePdf({bool isThermal = false}) async {
    final pdf = pw.Document();

    if (isThermal) {
      // Thermal receipt format (58mm)
      final thermalWidth = PdfPageFormat(58 * PdfPageFormat.mm, double.infinity);

      pdf.addPage(
        pw.MultiPage(
          pageFormat: thermalWidth,
          margin: const pw.EdgeInsets.all(2 * PdfPageFormat.mm),
          build: (context) => [
            pw.Center(
              child: pw.Text(
                'Supplier Order List',
                style: pw.TextStyle(
                  font: pw.Font.helveticaBold(),
                  fontSize: 12,
                ),
              ),
            ),
            pw.SizedBox(height: 5),
            pw.Divider(thickness: 0.5),
            pw.SizedBox(height: 5),
            ..._orderItems.asMap().entries.map((entry) {
              final index = entry.key;
              final item = entry.value;
              return pw.Padding(
                padding: const pw.EdgeInsets.symmetric(vertical: 2),
                child: pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Container(
                      width: 15,
                      height: 15,
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(),
                      ),
                    ),
                    pw.SizedBox(width: 5),
                    pw.Expanded(
                      child: pw.Text(
                        '${index + 1}. ${item.productName}',
                        style: const pw.TextStyle(fontSize: 8),
                      ),
                    ),
                    pw.Text(
                      '${item.wantedQty.toStringAsFixed(0)} ${item.unit}',
                      style: const pw.TextStyle(fontSize: 8),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      );
    } else {
      // A4 format
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          build: (context) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Center(
                child: pw.Text(
                  'Supplier Order List',
                  style: pw.TextStyle(
                    font: pw.Font.helveticaBold(),
                    fontSize: 18,
                  ),
                ),
              ),
              pw.SizedBox(height: 10),
              pw.Divider(thickness: 1),
              pw.SizedBox(height: 10),
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey300),
                columnWidths: {
                  0: const pw.FlexColumnWidth(1),
                  1: const pw.FlexColumnWidth(4),
                  2: const pw.FlexColumnWidth(2),
                },
                children: [
                  // Header row
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                    children: [
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Text(
                          '',
                          style: pw.TextStyle(font: pw.Font.helveticaBold()),
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Text(
                          'Product Name',
                          style: pw.TextStyle(font: pw.Font.helveticaBold()),
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Text(
                          'Order Qty',
                          style: pw.TextStyle(font: pw.Font.helveticaBold()),
                        ),
                      ),
                    ],
                  ),
                  // Data rows
                  ..._orderItems.asMap().entries.map((entry) {
                    final index = entry.key;
                    final item = entry.value;
                    return pw.TableRow(
                      children: [
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(8),
                          child: pw.Center(
                            child: pw.Container(
                              width: 15,
                              height: 15,
                              decoration: pw.BoxDecoration(
                                border: pw.Border.all(),
                              ),
                            ),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(8),
                          child: pw.Text('${index + 1}. ${item.productName}'),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(8),
                          child: pw.Text('${item.wantedQty.toStringAsFixed(0)} ${item.unit}'),
                        ),
                      ],
                    );
                  }),
                ],
              ),
            ],
          ),
        ),
      );
    }

    return pdf.save();
  }

  Future<void> _sharePdf({bool isThermal = false}) async {
    try {
      final pdfBytes = await _generatePdf(isThermal: isThermal);
      
      // Save to temp file
      final tempDir = await getTemporaryDirectory();
      final fileName = 'supplier_order_${DateTime.now().millisecondsSinceEpoch}.pdf';
      final file = File('${tempDir.path}/$fileName');
      await file.writeAsBytes(pdfBytes);

      // Share the file
      await Share.shareXFiles(
        [XFile(file.path)],
        subject: 'Supplier Order List',
        text: 'Please find attached the supplier order list.',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error sharing PDF: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _showPdfSizeDialog() {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Select PDF Format'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: const Text('A4 Size'),
                leading: const Icon(Icons.description),
                onTap: () {
                  Navigator.pop(dialogContext);
                  _sharePdf(isThermal: false);
                },
              ),
              ListTile(
                title: const Text('Thermal Roll (58mm)'),
                leading: const Icon(Icons.receipt_long),
                onTap: () {
                  Navigator.pop(dialogContext);
                  _sharePdf(isThermal: true);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Supplier Orders',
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
            icon: const Icon(Icons.share),
            onPressed: _orderItems.isEmpty ? null : _showPdfSizeDialog,
            tooltip: 'Share as PDF',
          ),
        ],
      ),
      body: _orderItems.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.shopping_cart_outlined,
                      size: 80, color: Colors.grey[300]),
                  const SizedBox(height: 24),
                  const Text(
                    'No Supplier Orders',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Add items from Inventory Alerts',
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  color: Colors.blue[50],
                  child: Row(
                    children: [
                      Icon(Icons.shopping_cart, color: Colors.blue[700]),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          '${_orderItems.length} item${_orderItems.length == 1 ? '' : 's'} in order list',
                          style: TextStyle(
                            color: Colors.blue[700],
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: _orderItems.length,
                    itemBuilder: (context, index) {
                      final item = _orderItems[index];
                      return _buildOrderItem(index, item);
                    },
                  ),
                ),
                if (_orderItems.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _showClearAllConfirmation,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        icon: const Icon(Icons.delete_sweep, color: Colors.white),
                        label: const Text(
                          'Mark All as Ordered',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _buildOrderItem(int index, SupplierOrderItemModel item) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.grey[100]!)),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: Colors.blue[100],
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Text(
                '${index + 1}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.blue[700],
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.productName,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        initialValue: item.wantedQty.toStringAsFixed(0),
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Qty',
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 8,
                          ),
                          border: OutlineInputBorder(),
                        ),
                        onFieldSubmitted: (value) {
                          final qty = double.tryParse(value);
                          if (qty != null && qty > 0) {
                            _updateQuantity(index, qty);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        initialValue: item.unit,
                        decoration: const InputDecoration(
                          labelText: 'Unit',
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 8,
                          ),
                          border: OutlineInputBorder(),
                        ),
                        onFieldSubmitted: (value) {
                          if (value.isNotEmpty) {
                            _updateUnit(index, value);
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.check_circle, color: Colors.green),
            onPressed: () => _deleteItem(index),
            tooltip: 'Mark as Ordered',
          ),
        ],
      ),
    );
  }
}