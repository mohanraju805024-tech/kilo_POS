import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:billing_app/core/data/hive_database.dart';
import 'package:billing_app/features/billing/presentation/bloc/billing_bloc.dart';
import 'package:billing_app/features/sales/domain/entities/sale_record.dart';
import 'package:billing_app/features/sales/data/models/sale_record_model.dart';
import 'package:billing_app/features/product/data/models/product_model.dart';
import 'package:billing_app/features/customers/domain/entities/credit_transaction.dart';
import 'package:billing_app/features/customers/data/models/credit_transaction_model.dart';

class PaymentPage extends StatefulWidget {
  final String? customerName;
  final String? customerPhone;
  final bool isCreditSale;
  final String? customerId;

  const PaymentPage({
    super.key,
    this.customerName,
    this.customerPhone,
    this.isCreditSale = false,
    this.customerId,
  });

  @override
  State<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends State<PaymentPage> {
  String _selectedPaymentMethod = 'Cash';
  final TextEditingController _amountReceivedController = TextEditingController();
  double _changeDue = 0.0;
  bool _isProcessing = false;
  double _previousBalance = 0.0;
  
  // Payment method settings
  bool _enableCash = true;
  bool _enableUPI = true;
  bool _enableCard = true;

  @override
  void initState() {
    super.initState();
    _amountReceivedController.addListener(_updateChangeDue);
    _loadPaymentMethodSettings();
    _loadPreviousBalance();
  }

  void _loadPreviousBalance() {
    if (widget.isCreditSale && widget.customerId != null) {
      final customerBox = HiveDatabase.customerBox;
      final customer = customerBox.get(widget.customerId);
      if (customer != null) {
        setState(() {
          _previousBalance = customer.creditBalance;
        });
      }
    }
  }

  void _loadPaymentMethodSettings() {
    final settingsBox = HiveDatabase.settingsBox;
    
    // Read settings from Hive
    _enableCash = settingsBox.get('enableCash', defaultValue: true) as bool;
    _enableUPI = settingsBox.get('enableUPI', defaultValue: true) as bool;
    _enableCard = settingsBox.get('enableCard', defaultValue: true) as bool;
    
    // Failsafe: If all payment methods are disabled, enable Cash
    if (!_enableCash && !_enableUPI && !_enableCard) {
      _enableCash = true;
      settingsBox.put('enableCash', true);
    }
    
    // Set initial selected payment method to first available method
    if (_enableCash) {
      _selectedPaymentMethod = 'Cash';
    } else if (_enableUPI) {
      _selectedPaymentMethod = 'UPI';
    } else if (_enableCard) {
      _selectedPaymentMethod = 'Card';
    }
  }

  void _updateChangeDue() {
    final billingState = context.read<BillingBloc>().state;
    final grandTotal = billingState.totalAmount;
    
    final receivedText = _amountReceivedController.text.trim();
    if (receivedText.isEmpty) {
      setState(() {
        _changeDue = 0.0;
      });
      return;
    }

    final received = double.tryParse(receivedText) ?? 0.0;
    setState(() {
      _changeDue = received - grandTotal;
    });
  }

  @override
  void dispose() {
    _amountReceivedController.removeListener(_updateChangeDue);
    _amountReceivedController.dispose();
    super.dispose();
  }

  Future<void> _completeSale() async {
    final billingBloc = context.read<BillingBloc>();
    final billingState = billingBloc.state;
    final grandTotal = billingState.totalAmount;

    // Validate cash payment
    if (_selectedPaymentMethod == 'Cash') {
      final receivedText = _amountReceivedController.text.trim();
      if (receivedText.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter amount received'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      final received = double.tryParse(receivedText) ?? 0.0;
      if (received < grandTotal) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Amount received (₹${received.toStringAsFixed(2)}) is less than total (₹${grandTotal.toStringAsFixed(2)})'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
    }

    setState(() {
      _isProcessing = true;
    });

    try {
      // Generate invoice number
      final now = DateTime.now();
      final saleId = now.millisecondsSinceEpoch.toString();
      
      final invoiceCounterBox = HiveDatabase.settingsBox;
      int invoiceCounter = invoiceCounterBox.get('invoice_counter', defaultValue: 0) as int;
      invoiceCounter++;
      final invoiceNumber = 'INV-${invoiceCounter.toString().padLeft(5, '0')}';
      await invoiceCounterBox.put('invoice_counter', invoiceCounter);

      // Convert cart items to sale items
      final saleItems = billingState.cartItems.map((item) {
        return SaleItem(
          productId: item.product.id,
          productName: item.product.name,
          price: item.getUnitPrice(billingState.billingMode),
          quantity: item.quantity.toInt(),
          total: item.getTotal(billingState.billingMode),
          unit: item.product.unit,
        );
      }).toList();

      final subtotal = billingState.cartItems.fold<double>(
        0,
        (sum, item) => sum + item.getTotal(billingState.billingMode),
      );

      // Determine payment method
      String effectivePaymentMethod;
      if (widget.isCreditSale) {
        effectivePaymentMethod = 'Credit';
      } else {
        effectivePaymentMethod = _selectedPaymentMethod;
      }

      final sale = SaleRecord(
        id: saleId,
        dateTime: now,
        invoiceNumber: invoiceNumber,
        items: saleItems,
        subtotal: subtotal,
        total: subtotal,
        customerName: widget.customerName,
        customerPhone: widget.customerPhone,
        customerId: widget.customerId,
        paymentMethod: effectivePaymentMethod,
        notes: null,
      );

      // Decrement stock for each item
      final productBox = HiveDatabase.productBox;
      for (final item in billingState.cartItems) {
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

      // Save sale to Hive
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

      // If this is a credit sale, create a credit transaction record
      if (widget.isCreditSale && widget.customerId != null) {
        final creditTransaction = CreditTransaction(
          transactionId: now.millisecondsSinceEpoch.toString(),
          customerId: widget.customerId!,
          amount: subtotal,
          date: now,
          type: CreditTransactionType.bill,
          description: 'Credit sale - Invoice: $invoiceNumber',
          relatedSaleId: sale.id,
        );
        
        final creditTransactionModel = CreditTransactionModel.fromEntity(creditTransaction);
        await HiveDatabase.creditTransactionBox.put(creditTransaction.transactionId, creditTransactionModel);
      }

      // Clear the cart
      billingBloc.add(ClearCartEvent());

      // Navigate to success page with sale record
      if (mounted) {
        context.go('/success', extra: {
          'saleRecord': sale,
          'previousBalance': widget.isCreditSale ? _previousBalance : null,
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to complete sale: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const borderColor = Color(0xFFE5E5EA);
    final primaryColor = Theme.of(context).primaryColor;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, dynamic result) async {
        if (didPop) return;
        
        final shouldPop = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Cancel Payment?'),
            content: const Text('Do you want to cancel this payment?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('No'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Yes'),
              ),
            ],
          ),
        );
        
        if (shouldPop == true && context.mounted) {
          context.pop();
        }
      },
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        appBar: AppBar(
          title: const Text('Payment',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
          centerTitle: true,
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.chevron_left,
                size: 28, color: Theme.of(context).primaryColor),
            onPressed: () async {
              final shouldPop = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Cancel Payment?'),
                  content: const Text('Do you want to cancel this payment?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: const Text('No'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      child: const Text('Yes'),
                    ),
                  ],
                ),
              );
              
              if (shouldPop == true && context.mounted) {
                context.pop();
              }
            },
          ),
        ),
        body: BlocBuilder<BillingBloc, BillingState>(
          builder: (context, billingState) {
            final grandTotal = billingState.totalAmount;
            final totalItems = billingState.cartItems.fold<int>(
              0,
              (sum, item) => sum + item.quantity.toInt(),
            );

            return Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 16),
                    child: Column(
                      children: [
                        // Top Section - Summary Card
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                primaryColor,
                                primaryColor.withValues(alpha: 0.8),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: primaryColor.withValues(alpha: 0.3),
                                blurRadius: 12,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              const Text(
                                'GRAND TOTAL',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white70,
                                  letterSpacing: 1.5,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '₹${grandTotal.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  fontSize: 36,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                  letterSpacing: -1,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '$totalItems ${totalItems == 1 ? 'Item' : 'Items'}',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Middle Section - Payment Methods
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Select Payment Method',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        
                        // Payment Method Selection
                        _buildDynamicPaymentMethodRow(primaryColor),
                        const SizedBox(height: 24),

                        // Conditional Cash Section
                        if (_selectedPaymentMethod == 'Cash' && !widget.isCreditSale)
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: borderColor),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.05),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Amount Received',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black87,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                TextFormField(
                                  controller: _amountReceivedController,
                                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                  inputFormatters: [
                                    FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                                  ],
                                  style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  decoration: InputDecoration(
                                    prefixText: '₹ ',
                                    prefixStyle: TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                      color: primaryColor,
                                    ),
                                    hintText: '0.00',
                                    filled: true,
                                    fillColor: const Color(0xFFF8FAFC),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide(color: borderColor),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide(color: borderColor),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide(color: primaryColor, width: 2),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                
                                // Change Due Display
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: _changeDue >= 0 
                                        ? const Color(0xFF22C55E).withValues(alpha: 0.1)
                                        : const Color(0xFFEF4444).withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: _changeDue >= 0 
                                          ? const Color(0xFF22C55E)
                                          : const Color(0xFFEF4444),
                                      width: 2,
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      Text(
                                        _changeDue >= 0 ? 'Change Due' : 'Short Amount',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500,
                                          color: _changeDue >= 0 
                                              ? const Color(0xFF22C55E)
                                              : const Color(0xFFEF4444),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '₹${_changeDue.abs().toStringAsFixed(2)}',
                                        style: TextStyle(
                                          fontSize: 28,
                                          fontWeight: FontWeight.bold,
                                          color: _changeDue >= 0 
                                              ? const Color(0xFF22C55E)
                                              : const Color(0xFFEF4444),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        
                        // Credit Sale Info
                        if (widget.isCreditSale)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.orange.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.orange),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.account_balance_wallet, color: Colors.orange),
                                SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'This is a credit sale. Payment will be recorded to customer account.',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.orange,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        
                        const SizedBox(height: 120),
                      ],
                    ),
                  ),
                ),

                // Bottom Section - Complete Sale Button
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.9),
                    borderRadius: const BorderRadius.horizontal(
                        left: Radius.circular(24),
                        right: Radius.circular(24)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 10,
                        offset: const Offset(0, -4),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Payment Summary
                        if (!widget.isCreditSale)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Payment Method',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey[600],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: primaryColor.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    _selectedPaymentMethod,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: primaryColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        
                        // Action Buttons Column
                        // Preview Bill Button
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _isProcessing ? null : () {
                              // Preview bill functionality
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primaryColor,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 0,
                            ),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.receipt_long, size: 20),
                                SizedBox(width: 8),
                                Text(
                                  'Preview Bill',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        
                        // Print Receipt Button
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            onPressed: _isProcessing ? null : () {
                              // Print receipt functionality
                            },
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              side: BorderSide(color: primaryColor),
                            ),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.print, size: 20),
                                SizedBox(width: 8),
                                Text(
                                  'Print Receipt',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        
                        // Save Button
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            onPressed: _isProcessing ? null : () {
                              // Save functionality
                            },
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              side: BorderSide(color: primaryColor),
                            ),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.save, size: 20),
                                SizedBox(width: 8),
                                Text(
                                  'Save',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        
                        // Download & Share Button
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _isProcessing ? null : _completeSale,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF22C55E),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 18),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 0,
                            ),
                            child: _isProcessing
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                    ),
                                  )
                                : const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.check_circle, size: 22),
                                      SizedBox(width: 8),
                                      Text(
                                        'Complete Sale & Print',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildPaymentMethodCard(
    String method,
    IconData icon,
    bool isSelected,
    Color primaryColor,
  ) {
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedPaymentMethod = method;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: isSelected ? primaryColor : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? primaryColor : const Color(0xFFE5E5EA),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: primaryColor.withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 28,
              color: isSelected ? Colors.white : Colors.grey[600],
            ),
            const SizedBox(height: 8),
            Text(
              method,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isSelected ? Colors.white : Colors.grey[700],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDynamicPaymentMethodRow(Color primaryColor) {
    // Build list of enabled payment methods
    final List<Widget> enabledMethods = [];
    
    if (_enableCash) {
      enabledMethods.add(
        Expanded(
          child: _buildPaymentMethodCard(
            'Cash',
            Icons.money,
            _selectedPaymentMethod == 'Cash',
            primaryColor,
          ),
        ),
      );
    }
    
    if (_enableUPI) {
      if (enabledMethods.isNotEmpty) {
        enabledMethods.add(const SizedBox(width: 12));
      }
      enabledMethods.add(
        Expanded(
          child: _buildPaymentMethodCard(
            'UPI',
            Icons.qr_code,
            _selectedPaymentMethod == 'UPI',
            primaryColor,
          ),
        ),
      );
    }
    
    if (_enableCard) {
      if (enabledMethods.isNotEmpty) {
        enabledMethods.add(const SizedBox(width: 12));
      }
      enabledMethods.add(
        Expanded(
          child: _buildPaymentMethodCard(
            'Card',
            Icons.credit_card,
            _selectedPaymentMethod == 'Card',
            primaryColor,
          ),
        ),
      );
    }
    
    // If somehow all methods are hidden (failsafe), show Cash
    if (enabledMethods.isEmpty) {
      return _buildPaymentMethodCard(
        'Cash',
        Icons.money,
        true,
        primaryColor,
      );
    }
    
    return Row(children: enabledMethods);
  }
}
