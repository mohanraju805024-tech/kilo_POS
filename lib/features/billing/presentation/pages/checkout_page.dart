import 'package:billing_app/core/widgets/primary_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../customers/domain/entities/customer.dart';
import '../../../../core/data/hive_database.dart';
import '../../../shop/presentation/bloc/shop_bloc.dart';
import '../bloc/billing_bloc.dart';

class CheckoutPage extends StatefulWidget {
  final String? customerName;
  final String? customerPhone;
  final bool isCreditSale;
  final String? customerId;

  const CheckoutPage({
    super.key,
    this.customerName,
    this.customerPhone,
    this.isCreditSale = false,
    this.customerId,
  });

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  final TextEditingController _customerNameController = TextEditingController();
  final TextEditingController _customerPhoneController = TextEditingController();
  List<Customer> _customers = [];
  bool _isCreditSale = false;

  // Format phone number for WhatsApp (strips + and returns country code)
  String _formatPhoneForWhatsApp(String phone) {
    final digitsOnly = phone.replaceAll(RegExp(r'\D'), '');
    if (digitsOnly.length == 10) {
      return '91$digitsOnly';
    }
    if (digitsOnly.length == 12 && digitsOnly.startsWith('91')) {
      return digitsOnly;
    }
    if (digitsOnly.length == 11 && digitsOnly.startsWith('1')) {
      return digitsOnly.substring(1);
    }
    return '';
  }

  // Phone number validation - returns error message or null if valid
  String? _validatePhoneNumber(String phone) {
    if (phone.isEmpty) return null; // Optional field
    final digitsOnly = phone.replaceAll(RegExp(r'\D'), '');
    
    if (digitsOnly.length < 10) {
      return 'Phone number must be 10 digits';
    }
    if (digitsOnly.length > 10) {
      return 'Phone number must be exactly 10 digits';
    }
    return null;
  }

  // Check if current customer is a registered (saved) customer
  bool get _isRegisteredCustomer {
    final enteredName = _customerNameController.text.trim().toLowerCase();
    final enteredPhone = _customerPhoneController.text.trim();
    
    return _customers.any((c) => 
      c.name.toLowerCase() == enteredName || 
      c.phone == enteredPhone ||
      _formatPhoneForWhatsApp(c.phone) == _formatPhoneForWhatsApp(enteredPhone));
  }

  // Get the registered customer based on current input
  Customer? get _registeredCustomer {
    final enteredName = _customerNameController.text.trim().toLowerCase();
    final enteredPhone = _customerPhoneController.text.trim();
    
    try {
      return _customers.firstWhere((c) => 
        c.name.toLowerCase() == enteredName || 
        c.phone == enteredPhone ||
        _formatPhoneForWhatsApp(c.phone) == _formatPhoneForWhatsApp(enteredPhone));
    } catch (_) {
      return null;
    }
  }

  // Updated getter: can only process credit sale if credit is OFF OR customer is registered
  bool get _canProcessCreditSale {
    if (!_isCreditSale) return true;
    return _isRegisteredCustomer;
  }

  @override
  void initState() {
    super.initState();
    if (widget.customerName != null) {
      _customerNameController.text = widget.customerName!;
    }
    if (widget.customerPhone != null) {
      _customerPhoneController.text = widget.customerPhone!;
    }
    _isCreditSale = widget.isCreditSale;
    _loadCustomers();
  }

  Future<void> _loadCustomers() async {
    try {
      final box = HiveDatabase.customerBox;
      setState(() {
        _customers = box.values.map((e) => e.toEntity()).toList();
      });
    } catch (e) {
      // Ignore errors - customer list will be empty
    }
  }

  List<Customer> _searchCustomers(String query) {
    if (query.isEmpty) return [];
    final lowerQuery = query.toLowerCase();
    return _customers
        .where((c) =>
            c.name.toLowerCase().contains(lowerQuery) ||
            c.phone.contains(query))
        .toList();
  }

  void _onCustomerSelected(Customer? customer) {
    if (customer != null) {
      _customerNameController.text = customer.name;
      _customerPhoneController.text = customer.phone;
      setState(() {});
    }
  }

  @override
  void dispose() {
    _customerNameController.dispose();
    _customerPhoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const borderColor = Color(0xFFE5E5EA);

    return PopScope(
        canPop: false,
        onPopInvokedWithResult: (bool didPop, dynamic result) async {
          if (didPop) return;
          
          final shouldPop = await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Cancel Bill?'),
              content: const Text('Do you want to cancel the bill?'),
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
            context.read<BillingBloc>().add(ClearCartEvent());
            context.go('/');
          }
        },
        child: Scaffold(
          resizeToAvoidBottomInset: true,
          appBar: AppBar(
            title: const Text('Checkout',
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
                    title: const Text('Cancel Bill?'),
                    content: const Text('Do you want to cancel the bill?'),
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
                  context.read<BillingBloc>().add(ClearCartEvent());
                  context.go('/');
                }
              },
            ),
          ),
          body: BlocBuilder<BillingBloc, BillingState>(
            builder: (context, billingState) {
              return BlocBuilder<ShopBloc, ShopState>(
                builder: (context, shopState) {
                  return Column(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 16),
                          child: Column(
                            children: [
                              // Customer Section
                              Container(
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: borderColor),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.05),
                                      blurRadius: 12,
                                      offset: const Offset(0, 4),
                                    )
                                  ],
                                ),
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Customer Details',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black87,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Autocomplete<Customer>(
                                      optionsBuilder:
                                          (TextEditingValue textValue) {
                                        if (textValue.text.isEmpty) {
                                          return const Iterable<Customer>.empty();
                                        }
                                        return _searchCustomers(textValue.text);
                                      },
                                      displayStringForOption: (Customer customer) {
                                        return customer.name;
                                      },
                                      fieldViewBuilder: (BuildContext context,
                                          TextEditingController
                                              controller,
                                          FocusNode focusNode,
                                          VoidCallback onFieldSubmitted) {
                                        if (controller.text.isEmpty && _customerNameController.text.isNotEmpty) {
                                          controller.text = _customerNameController.text;
                                        }
                                        return TextField(
                                          controller: controller,
                                          focusNode: focusNode,
                                          decoration: const InputDecoration(
                                            labelText: 'Cash/Credit(Permant)',
                                            hintText: 'Type to search...',
                                            prefixIcon: Icon(Icons.person),
                                            border: OutlineInputBorder(),
                                          ),
                                          textCapitalization:
                                              TextCapitalization.words,
                                          onSubmitted: (_) => onFieldSubmitted(),
                                        );
                                      },
                                      optionsViewBuilder: (BuildContext context,
                                          AutocompleteOnSelected<Customer>
                                              onSelected,
                                          Iterable<Customer> options) {
                                        return Align(
                                          alignment: Alignment.topLeft,
                                          child: Material(
                                            elevation: 4.0,
                                            child: SizedBox(
                                              width: MediaQuery.of(context)
                                                      .size
                                                      .width -
                                                  64,
                                              child: ListView.builder(
                                                padding: EdgeInsets.zero,
                                                shrinkWrap: true,
                                                itemCount: options.length,
                                                itemBuilder: (BuildContext context,
                                                    int index) {
                                                  final Customer customer =
                                                      options.elementAt(index);
                                                  return ListTile(
                                                    leading: CircleAvatar(
                                                      backgroundColor: Theme.of(
                                                              context)
                                                          .colorScheme
                                                          .primaryContainer,
                                                      child: Text(
                                                        customer.name.isNotEmpty
                                                            ? customer
                                                                .name[0]
                                                                .toUpperCase()
                                                            : '?',
                                                      ),
                                                    ),
                                                    title:
                                                        Text(customer.name),
                                                    subtitle: Text(customer.phone),
                                                    onTap: () {
                                                      onSelected(customer);
                                                      _onCustomerSelected(
                                                          customer);
                                                    },
                                                  );
                                                },
                                              ),
                                            ),
                                          ),
                                        );
                                      },
                                      onSelected: _onCustomerSelected,
                                    ),
                                    const SizedBox(height: 12),
                                    TextField(
                                      controller: _customerPhoneController,
                                      decoration: InputDecoration(
                                        labelText: 'Cash(temporary)',
                                        hintText: 'Enter phone (10 digits)',
                                        prefixIcon: const Icon(Icons.phone),
                                        border: const OutlineInputBorder(),
                                        helperText: 'Optional - for WhatsApp sharing',
                                        errorText: _validatePhoneNumber(_customerPhoneController.text),
                                      ),
                                      keyboardType: TextInputType.phone,
                                      onChanged: (value) {
                                        setState(() {});
                                      },
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Table
                              Container(
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: borderColor),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.05),
                                      blurRadius: 12,
                                      offset: const Offset(0, 4),
                                    )
                                  ],
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Table(
                                    border: const TableBorder(
                                      horizontalInside:
                                          BorderSide(color: borderColor),
                                      bottom: BorderSide(color: borderColor),
                                    ),
                                    children: [
                                      TableRow(
                                        decoration: const BoxDecoration(
                                          color: Color(0xFFF8FAFC),
                                          border: Border(
                                              bottom:
                                                  BorderSide(color: borderColor)),
                                        ),
                                        children: [
                                          _buildHeaderCell(
                                              'Product Name', TextAlign.left),
                                          _buildHeaderCell(
                                              'Price', TextAlign.right),
                                          _buildHeaderCell(
                                              'Total', TextAlign.right),
                                        ],
                                      ),
                                      ...billingState.cartItems.map((item) {
                                        return TableRow(
                                          children: [
                                            _buildDataCell(
                                              '${item.quantity.toInt()} x ${item.product.name}',
                                              TextAlign.left,
                                            ),
                                            _buildDataCell(
                                                '₹${item.product.price.toStringAsFixed(2)}',
                                                TextAlign.right,
                                                isSubtitle: true),
                                            _buildDataCell(
                                                '₹${item.total.toStringAsFixed(2)}',
                                                TextAlign.right,
                                                isBold: true),
                                          ],
                                        );
                                      }),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 24),
                              const SizedBox(height: 120),
                            ],
                          ),
                        ),
                      ),

                      // Bottom Bar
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
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                              ),
                              child: Column(
                                children: [
                                  const SizedBox(height: 8),
                                  
                                  // Credit Sale Toggle
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: _isCreditSale 
                                          ? Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.3)
                                          : (_isRegisteredCustomer ? Colors.grey[100] : Colors.grey[50]),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: _isCreditSale 
                                            ? Theme.of(context).colorScheme.primary
                                            : (_isRegisteredCustomer ? Colors.grey[300]! : Colors.grey[200]!),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Icon(
                                                    Icons.account_balance_wallet,
                                                    size: 20,
                                                    color: _isCreditSale
                                                        ? Theme.of(context).colorScheme.primary
                                                        : (_isRegisteredCustomer ? Colors.grey[600] : Colors.grey[400]),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  Text(
                                                    'Credit Sale',
                                                    style: TextStyle(
                                                      fontWeight: FontWeight.w600,
                                                      fontSize: 14,
                                                      color: _isRegisteredCustomer ? Colors.black87 : Colors.grey[500],
                                                    ),
                                                  ),
                                                  if (!_isRegisteredCustomer) ...[
                                                    const SizedBox(width: 4),
                                                    Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                      decoration: BoxDecoration(
                                                        color: Colors.orange[100],
                                                        borderRadius: BorderRadius.circular(4),
                                                      ),
                                                      child: Text(
                                                        'Registered only',
                                                        style: TextStyle(
                                                          fontSize: 10,
                                                          color: Colors.orange[800],
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ],
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                _isCreditSale 
                                                    ? 'Add to customer\'s credit balance'
                                                    : (_isRegisteredCustomer 
                                                        ? 'Payment will be recorded immediately'
                                                        : 'Select a saved customer to enable credit'),
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: _isRegisteredCustomer ? Colors.grey[600] : Colors.grey[500],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Switch(
                                          value: _isCreditSale,
                                          onChanged: _isRegisteredCustomer ? (value) {
                                            setState(() {
                                              _isCreditSale = value;
                                            });
                                            if (value && !_canProcessCreditSale) {
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                const SnackBar(
                                                  content: Text('Please select a saved customer for credit sale'),
                                                  backgroundColor: Colors.orange,
                                                ),
                                              );
                                            }
                                          } : null,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 15),
                                  
                                  // Grand Total
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'GRAND TOTAL',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.grey[400],
                                          letterSpacing: 1.2,
                                        ),
                                      ),
                                      Text(
                                        '₹${billingState.totalAmount.toStringAsFixed(2)}',
                                        style: const TextStyle(
                                          fontSize: 24,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: -0.5,
                                          color: Color(0xFF0F172A),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  
                                  // Continue to Payment Button
                                  SizedBox(
                                    width: double.infinity,
                                    child: PrimaryButton(
                                      onPressed: () {
                                        final registeredCustomer = _registeredCustomer;
                                        context.push('/payment', extra: {
                                          'customerName': _customerNameController.text.isNotEmpty
                                              ? _customerNameController.text
                                              : null,
                                          'customerPhone': _customerPhoneController.text.isNotEmpty
                                              ? _customerPhoneController.text
                                              : null,
                                          'isCreditSale': _isCreditSale,
                                          'customerId': registeredCustomer?.id,
                                        });
                                      },
                                      label: 'Continue to Payment',
                                      icon: Icons.arrow_forward,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ),
      );
  }

  Widget _buildHeaderCell(String text, TextAlign align) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Text(
        text.toUpperCase(),
        textAlign: align,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          letterSpacing: 1,
          color: Colors.grey,
        ),
      ),
    );
  }

  Widget _buildDataCell(String text, TextAlign align,
      {bool isBold = false, bool isSubtitle = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      child: Text(
        text,
        textAlign: align,
        style: TextStyle(
          fontSize: isSubtitle ? 12 : 14,
          fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
          color: isSubtitle ? Colors.grey[500] : Colors.black87,
        ),
      ),
    );
  }
}
