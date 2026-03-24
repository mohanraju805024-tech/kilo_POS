import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';
import 'package:billing_app/core/data/pdf_service.dart';
import 'package:billing_app/core/data/hive_database.dart';
import 'package:billing_app/features/sales/domain/entities/sale_record.dart';
import 'package:billing_app/features/shop/domain/entities/shop.dart';

class CheckoutSuccessPage extends StatefulWidget {
  final SaleRecord? saleRecord;
  final double? previousBalance;

  const CheckoutSuccessPage({
    super.key,
    this.saleRecord,
    this.previousBalance,
  });

  @override
  State<CheckoutSuccessPage> createState() => _CheckoutSuccessPageState();
}

class _CheckoutSuccessPageState extends State<CheckoutSuccessPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;

  // Sale details - use constructor parameters
  SaleRecord? get _saleRecord => widget.saleRecord;
  double? get _previousBalance => widget.previousBalance;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.elasticOut,
      ),
    );

    _opacityAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.5, curve: Curves.easeIn),
      ),
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<Uint8List> _generateThermalReceipt() async {
    if (_saleRecord == null) {
      throw Exception('No sale record available');
    }

    // Get shop details from Hive
    final shopBox = HiveDatabase.shopBox;
    final shop = shopBox.isNotEmpty ? shopBox.values.first as Shop : null;

    if (shop == null) {
      throw Exception('Shop details not found');
    }

    // Generate PDF using PdfService
    final result = await PdfService.generateBillPdf(
      sale: _saleRecord!,
      shop: shop,
      customerOutstandingBalance: _previousBalance,
    );

    return result.fold(
      (failure) => throw Exception(failure.message),
      (bytes) => Uint8List.fromList(bytes),
    );
  }

  Future<void> _printReceipt() async {
    try {
      final pdfBytes = await _generateThermalReceipt();

      // Use Printing package to print the PDF
      await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => pdfBytes,
        name: 'Receipt ${_saleRecord?.invoiceNumber ?? "Unknown"}',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to print: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _shareViaWhatsApp() async {
    try {
      final pdfBytes = await _generateThermalReceipt();

      // Get temporary directory
      final tempDir = await getTemporaryDirectory();

      // Create file name with invoice number
      final fileName = '${_saleRecord?.invoiceNumber ?? "receipt"}.pdf';
      final filePath = '${tempDir.path}/$fileName';

      // Save bytes to file
      final file = File(filePath);
      await file.writeAsBytes(pdfBytes);

      // Share the file
      await Share.shareXFiles(
        [XFile(filePath)],
        text: 'Here is your bill: ${_saleRecord?.invoiceNumber ?? "Unknown"}',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to share: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _startNewSale() {
    // Navigate to home page and clear the navigation stack
    // This prevents the user from pressing back button to return to checkout
    context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(
      symbol: '₹',
      decimalDigits: 2,
    );

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Animated Green Tick Mark
                    AnimatedBuilder(
                      animation: _controller,
                      builder: (context, child) {
                        return Transform.scale(
                          scale: _scaleAnimation.value,
                          child: Opacity(
                            opacity: _opacityAnimation.value,
                            child: Container(
                              width: 120,
                              height: 120,
                              decoration: BoxDecoration(
                                color: const Color(0xFF22C55E),
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF22C55E).withValues(alpha: 0.3),
                                    blurRadius: 30,
                                    spreadRadius: 10,
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.check_circle,
                                color: Colors.white,
                                size: 70,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 32),
                    // Success Text
                    AnimatedBuilder(
                      animation: _controller,
                      builder: (context, child) {
                        return Opacity(
                          opacity: _opacityAnimation.value,
                          child: const Text(
                            'Payment Successful!',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0F172A),
                              letterSpacing: -0.5,
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    // Grand Total Display
                    AnimatedBuilder(
                      animation: _controller,
                      builder: (context, child) {
                        return Opacity(
                          opacity: _opacityAnimation.value,
                          child: Text(
                            currencyFormat.format(_saleRecord?.total ?? 0),
                            style: const TextStyle(
                              fontSize: 36,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF22C55E),
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 8),
                    // Invoice Number
                    AnimatedBuilder(
                      animation: _controller,
                      builder: (context, child) {
                        return Opacity(
                          opacity: _opacityAnimation.value,
                          child: Text(
                            'Invoice: ${_saleRecord?.invoiceNumber ?? "N/A"}',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey[600],
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 4),
                    // Customer Name (if available)
                    if (_saleRecord?.customerName != null)
                      AnimatedBuilder(
                        animation: _controller,
                        builder: (context, child) {
                          return Opacity(
                            opacity: _opacityAnimation.value,
                            child: Text(
                              'Customer: ${_saleRecord!.customerName}',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey[500],
                              ),
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),

            // Bottom Action Buttons
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  // Print Receipt Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _printReceipt,
                      icon: const Icon(Icons.print, color: Colors.white),
                      label: const Text(
                        'Print Receipt',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0F172A),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Share via WhatsApp Button
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _shareViaWhatsApp,
                      icon: const Icon(Icons.share, color: Color(0xFF0F172A)),
                      label: const Text(
                        'Share via WhatsApp',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF0F172A),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        side: const BorderSide(
                          color: Color(0xFF0F172A),
                          width: 2,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // New Sale Button
                  SizedBox(
                    width: double.infinity,
                    child: TextButton.icon(
                      onPressed: _startNewSale,
                      icon: const Icon(
                        Icons.arrow_forward,
                        color: Color(0xFF22C55E),
                      ),
                      label: const Text(
                        'New Sale',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF22C55E),
                        ),
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFF22C55E),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}