import 'package:billing_app/core/widgets/input_label.dart';
import 'package:billing_app/core/widgets/primary_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/data/units_service.dart';
import '../../../../core/data/hive_database.dart';

import '../bloc/product_bloc.dart';
import '../../domain/entities/product.dart';
import '../../data/models/product_model.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/app_validators.dart';

class EditProductPage extends StatefulWidget {
  final Product product;
  const EditProductPage({super.key, required this.product});

  @override
  State<EditProductPage> createState() => _EditProductPageState();
}

class _EditProductPageState extends State<EditProductPage> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _barcodeController;
  late String _name;
  late String _barcode;
  late double _price;
  late double _ws;
  late double _mrp;
  late int _batchNo;
  late String? _selectedUnit;
  late double _alertQuantity;
  late List<String> _units;
  
  // Error state for duplicate validation
  String? _barcodeError;

  @override
  void initState() {
    super.initState();
    _barcodeController = TextEditingController(text: widget.product.barcode);
    _name = widget.product.name;
    _barcode = widget.product.barcode;
    _price = widget.product.price;
    _ws = widget.product.ws;
    _mrp = widget.product.mrp;
    _batchNo = widget.product.batchNo;
    _selectedUnit = widget.product.unit;
    _alertQuantity = widget.product.alertQuantity;
    _units = UnitsService.getUnits();
    
    // If product has no unit or unit not in list, select first
    if (_selectedUnit == null || !_units.contains(_selectedUnit)) {
      _selectedUnit = _units.isNotEmpty ? _units.first : null;
    }
  }

  @override
  void dispose() {
    _barcodeController.dispose();
    super.dispose();
  }

  void _scanBarcode() async {
    final result = await context.push<String>('/scanner');
    if (result != null && result.isNotEmpty) {
      setState(() {
        _barcode = result;
      });
    }
  }

  void _generateBarcode() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Generate New Barcode?'),
          content: const Text('This will replace the current barcode. Are you sure?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _performBarcodeGeneration();
              },
              child: const Text('Generate'),
            ),
          ],
        );
      },
    );
  }

  void _performBarcodeGeneration() {
    final productState = context.read<ProductBloc>().state;
    String generatedBarcode;
    
    // Generate unique numeric barcode using timestamp
    // Keep generating until we find one that doesn't exist in database
    // Exclude current product's ID from uniqueness check
    do {
      final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      generatedBarcode = timestamp.substring(timestamp.length - 10);
    } while (productState.products.any((p) => p.barcode == generatedBarcode && p.id != widget.product.id));
    
    setState(() {
      _barcode = generatedBarcode;
    });
    
    // Update the TextField controller to reflect the change immediately
    _barcodeController.text = generatedBarcode;
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Barcode generated successfully!'),
        backgroundColor: Colors.green,
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _submit() {
    // Clear previous errors
    setState(() {
      _barcodeError = null;
    });
    
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();

      final productState = context.read<ProductBloc>().state;
      
      // Check for duplicate barcode (exclude current product)
      final existingBarcode = productState.products
          .where((p) => p.barcode == _barcode && p.id != widget.product.id)
          .firstOrNull;
      
      if (existingBarcode != null) {
        setState(() {
          _barcodeError = 'Product with this barcode already exists!';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Product with barcode "$_barcode" already exists!'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      final updatedProduct = Product(
        id: widget.product.id,
        name: _name,
        barcode: _barcode,
        price: _price,
        ws: _ws,
        mrp: _mrp,
        stock: widget.product.stock,
        batchNo: _batchNo,
        unit: _selectedUnit,
        alertQuantity: _alertQuantity,
      );

      context.read<ProductBloc>().add(UpdateProduct(updatedProduct));
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: AppBar(
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.chevron_left,
                size: 32, color: Theme.of(context).primaryColor),
            onPressed: () => context.pop(),
          ),
          title: const Text('Edit Product',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          centerTitle: true,
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Editable Barcode field
                  const InputLabel(text: 'Barcode'),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _barcodeController,
                          decoration: InputDecoration(
                            hintText: 'Scan or enter barcode',
                            errorText: _barcodeError,
                          ),
                          validator:
                              AppValidators.required('Please enter a barcode'),
                          onSaved: (value) => _barcode = value!,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: IconButton(
                          icon: const Icon(Icons.qr_code_scanner,
                              color: AppTheme.primaryColor),
                          onPressed: _scanBarcode,
                          padding: const EdgeInsets.all(14),
                          tooltip: 'Scan barcode',
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.green.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: IconButton(
                          icon: const Icon(Icons.auto_awesome,
                              color: Colors.green),
                          onPressed: _generateBarcode,
                          padding: const EdgeInsets.all(14),
                          tooltip: 'Generate barcode',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text('Tap the icon to open camera scanner',
                      style: TextStyle(fontSize: 12, color: Color(0xFF4C669A))),
                  const SizedBox(height: 24),

                  const InputLabel(text: 'Product Name'),

                  TextFormField(
                    initialValue: _name,
                    textCapitalization: TextCapitalization.words,
                    validator: AppValidators.required('Please enter a name'),
                    onSaved: (value) => _name = value!,
                  ),
                  const SizedBox(height: 24),

                  const InputLabel(text: 'Price'),

                  TextFormField(
                    initialValue: _price.toStringAsFixed(2),
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      prefixText: '₹ ',
                      prefixStyle: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: Colors.black),
                    ),
                    validator: AppValidators.price,
                    onSaved: (value) => _price = double.parse(value!),
                  ),
                  const SizedBox(height: 24),

                  const InputLabel(text: 'Wholesale Rate (WS)'),

                  TextFormField(
                    initialValue: _ws > 0 ? _ws.toStringAsFixed(2) : '',
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      prefixText: '₹ ',
                      prefixStyle: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: Colors.black),
                    ),
                    validator: AppValidators.price,
                    onSaved: (value) => _ws = value!.isEmpty ? 0.0 : double.parse(value),
                  ),
                  const SizedBox(height: 24),

                  const InputLabel(text: 'MRP (Retail Price)'),

                  TextFormField(
                    initialValue: _mrp > 0 ? _mrp.toStringAsFixed(2) : '',
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      prefixText: '₹ ',
                      prefixStyle: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: Colors.black),
                    ),
                    validator: AppValidators.price,
                    onSaved: (value) => _mrp = value!.isEmpty ? 0.0 : double.parse(value),
                  ),
                  const SizedBox(height: 24),

                  const InputLabel(text: 'Unit *'),
                  DropdownButtonFormField<String>(
                    value: _selectedUnit,
                    decoration: const InputDecoration(
                      hintText: 'Select unit',
                    ),
                    items: _units.map((unit) {
                      return DropdownMenuItem(
                        value: unit,
                        child: Text(unit),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedUnit = value;
                      });
                    },
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please select a unit';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 24),

                  const InputLabel(text: 'Batch Number (Units per Scan)'),

                  TextFormField(
                    initialValue: _batchNo.toString(),
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      helperText: 'Number of units added per scan (default: 1)',
                    ),
                    onSaved: (value) => _batchNo = int.tryParse(value ?? '1') ?? 1,
                  ),
                  const SizedBox(height: 24),
                  const InputLabel(text: 'Low Stock Alert Threshold'),
                  TextFormField(
                    initialValue: _alertQuantity > 0 ? _alertQuantity.toString() : '',
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      hintText: 'Leave empty to use global default',
                      helperText: 'Alert when stock falls to or below this quantity',
                    ),
                    onSaved: (value) {
                      if (value != null && value.isNotEmpty) {
                        _alertQuantity = double.tryParse(value) ?? 
                            (HiveDatabase.settingsBox.get('globalAlertQuantity', defaultValue: 0.0) as double);
                      }
                      // If empty, use global default
                      if (_alertQuantity == 0.0) {
                        _alertQuantity = HiveDatabase.settingsBox.get('globalAlertQuantity', defaultValue: 0.0) as double;
                      }
                    },
                  ),
                  // Unmute option if alerts are currently muted
                  if (widget.product.isAlertIgnored == true || 
                      (widget.product.ignoreAlertUntil != null && 
                       widget.product.ignoreAlertUntil!.isAfter(DateTime.now()))) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.orange[50],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.orange[200]!),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.notifications_off, color: Colors.orange, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Alerts currently muted',
                              style: TextStyle(
                                color: Colors.orange[800],
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () => _unmuteAlerts(),
                            child: const Text('Unmute'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        bottomNavigationBar: PrimaryButton(
          onPressed: _submit,
          icon: Icons.save,
          label: 'Save Changes',
        ));
  }

  Future<void> _unmuteAlerts() async {
    try {
      final box = Hive.box<ProductModel>('products');
      final existingProduct = box.get(widget.product.id);
      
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
          ignoreAlertUntil: null,
        );
        
        await box.put(widget.product.id, updatedProduct);
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Alerts unmuted')),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }
}
