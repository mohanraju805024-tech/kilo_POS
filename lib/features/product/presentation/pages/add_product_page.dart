import 'package:billing_app/core/widgets/input_label.dart';
import 'package:billing_app/core/widgets/primary_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/data/units_service.dart';
import '../../../../core/data/hive_database.dart';

import '../bloc/product_bloc.dart';
import '../../domain/entities/product.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/app_validators.dart';

class AddProductPage extends StatefulWidget {
  const AddProductPage({super.key});

  @override
  State<AddProductPage> createState() => _AddProductPageState();
}

class _AddProductPageState extends State<AddProductPage> {
  final _formKey = GlobalKey<FormState>();
  String _name = '';
  String _barcode = '';
  double _price = 0.0;
  double _ws = 0.0;
  double _mrp = 0.0;
  int _stock = 0;
  int _batchNo = 1;
  String? _selectedUnit;
  double _alertQuantity = 0.0;
  late List<String> _units;
  
  // Error state for duplicate validation
  String? _nameError;
  String? _barcodeError;

  @override
  void initState() {
    super.initState();
    _units = UnitsService.getUnits();
    if (_units.isNotEmpty) {
      _selectedUnit = _units.first;
    }
    // Get global alert quantity as default for new products
    _alertQuantity = HiveDatabase.settingsBox.get('globalAlertQuantity', defaultValue: 0.0) as double;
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
    final productState = context.read<ProductBloc>().state;
    String generatedBarcode;
    
    // Generate unique numeric barcode using timestamp
    // Keep generating until we find one that doesn't exist in database
    do {
      // Use last 10 digits of millisecondsSinceEpoch for numeric barcode
      final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      generatedBarcode = timestamp.substring(timestamp.length - 10);
    } while (productState.products.any((p) => p.barcode == generatedBarcode));
    
    setState(() {
      _barcode = generatedBarcode;
    });
    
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
      _nameError = null;
      _barcodeError = null;
    });
    
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();

      final productState = context.read<ProductBloc>().state;
      
      // Check for duplicate barcode
      final existingBarcode =
          productState.products.where((p) => p.barcode == _barcode).firstOrNull;
      
      // Check for duplicate name (case-insensitive)
      final existingName = productState.products
          .where((p) => p.name.toLowerCase() == _name.toLowerCase())
          .firstOrNull;

      if (existingName != null) {
        setState(() {
          _nameError = 'Product with this name already exists!';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Product name already exists! Please use a different name.'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
      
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

      final product = Product(
        id: const Uuid().v4(),
        name: _name,
        barcode: _barcode,
        price: _price,
        ws: _ws,
        mrp: _mrp,
        stock: _stock,
        batchNo: _batchNo,
        unit: _selectedUnit,
        alertQuantity: _alertQuantity,
      );

      context.read<ProductBloc>().add(AddProduct(product));
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.chevron_left,
                size: 28, color: Theme.of(context).primaryColor),
            onPressed: () => context.pop(),
          ),
          title: const Text('Add Product',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          centerTitle: true,
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const InputLabel(text: 'Barcode'),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          key: ValueKey(_barcode),
                          initialValue: _barcode,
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
                    decoration: InputDecoration(
                      hintText: 'e.g. Basmati Rice',
                      errorText: _nameError,
                    ),
                    textCapitalization: TextCapitalization.words,
                    validator: AppValidators.required('Please enter a name'),
                    onSaved: (value) => _name = value!,
                  ),
                  const SizedBox(height: 24),
                  const InputLabel(text: 'Price'),
                  TextFormField(
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      hintText: '0.00',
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
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      hintText: '0.00',
                      prefixText: '₹ ',
                      prefixStyle: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: Colors.black),
                    ),
                    validator: AppValidators.price,
                    onSaved: (value) => _ws = double.parse(value!),
                  ),
                  const SizedBox(height: 24),
                  const InputLabel(text: 'MRP'),
                  TextFormField(
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      hintText: '0.00',
                      prefixText: '₹ ',
                      prefixStyle: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: Colors.black),
                    ),
                    validator: AppValidators.price,
                    onSaved: (value) => _mrp = double.parse(value!),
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
                  const InputLabel(text: 'Available Qty (Initial Stock)'),
                  TextFormField(
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      hintText: '0',
                      helperText: 'Set initial stock quantity for this product',
                    ),
                    onSaved: (value) => _stock = int.tryParse(value ?? '0') ?? 0,
                  ),
                  const SizedBox(height: 24),
                  const InputLabel(text: 'Batch Number (Units per Scan)'),
                  TextFormField(
                    initialValue: _batchNo.toString(),
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      hintText: '1',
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
                ],
              ),
            ),
          ),
        ),
        bottomNavigationBar: PrimaryButton(
          onPressed: _submit,
          icon: Icons.add_circle,
          label: 'Add Product',
        ));
  }
}
