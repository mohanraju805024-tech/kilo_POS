import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../domain/entities/product.dart';

class StockAdjustmentDialog extends StatefulWidget {
  final Product product;
  final Function(int quantity, bool isAddition) onConfirm;

  const StockAdjustmentDialog({
    super.key,
    required this.product,
    required this.onConfirm,
  });

  @override
  State<StockAdjustmentDialog> createState() => _StockAdjustmentDialogState();
}

class _StockAdjustmentDialogState extends State<StockAdjustmentDialog> {
  final _formKey = GlobalKey<FormState>();
  final _quantityController = TextEditingController();
  bool _isAddition = true; // true = add (+), false = subtract (-)
  int _previewNewStock = 0;

  @override
  void initState() {
    super.initState();
    _previewNewStock = widget.product.stock;
  }

  @override
  void dispose() {
    _quantityController.dispose();
    super.dispose();
  }

  void _updatePreview() {
    final quantity = int.tryParse(_quantityController.text) ?? 0;
    setState(() {
      if (_isAddition) {
        _previewNewStock = widget.product.stock + quantity;
      } else {
        _previewNewStock = (widget.product.stock - quantity).clamp(0, double.maxFinite.toInt());
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: [
          Icon(
            Icons.balance,
            color: Theme.of(context).primaryColor,
          ),
          const SizedBox(width: 8),
          const Text('Adjust Stock'),
        ],
      ),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Product Info
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.product.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Barcode: ${widget.product.barcode}',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Text(
                          'Current Stock: ',
                          style: TextStyle(fontSize: 14),
                        ),
                        Text(
                          '${widget.product.stock}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: Theme.of(context).primaryColor,
                          ),
                        ),
                        if (widget.product.unit != null) ...[
                          const SizedBox(width: 4),
                          Text(
                            widget.product.unit!,
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Adjustment Type Selection
              const Text(
                'Adjustment Type:',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _buildTypeButton(
                      label: 'Add (+)',
                      icon: Icons.add_circle_outline,
                      isSelected: _isAddition,
                      color: Colors.green,
                      onTap: () {
                        setState(() {
                          _isAddition = true;
                        });
                        _updatePreview();
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildTypeButton(
                      label: 'Subtract (-)',
                      icon: Icons.remove_circle_outline,
                      isSelected: !_isAddition,
                      color: Colors.red,
                      onTap: () {
                        setState(() {
                          _isAddition = false;
                        });
                        _updatePreview();
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Quantity Input
              TextFormField(
                controller: _quantityController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  labelText: 'Quantity',
                  hintText: 'Enter quantity to ${_isAddition ? "add" : "subtract"}',
                  prefixIcon: Icon(
                    _isAddition ? Icons.add : Icons.remove,
                    color: _isAddition ? Colors.green : Colors.red,
                  ),
                  border: const OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter a quantity';
                  }
                  final quantity = int.tryParse(value);
                  if (quantity == null || quantity <= 0) {
                    return 'Please enter a valid quantity';
                  }
                  if (!_isAddition && quantity > widget.product.stock) {
                    return 'Cannot subtract more than current stock';
                  }
                  return null;
                },
                onChanged: (_) => _updatePreview(),
              ),
              const SizedBox(height: 16),

              // Preview of new stock
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'New Stock: ',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      '$_previewNewStock',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).primaryColor,
                      ),
                    ),
                    if (widget.product.unit != null) ...[
                      const SizedBox(width: 4),
                      Text(
                        widget.product.unit!,
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              final quantity = int.parse(_quantityController.text);
              widget.onConfirm(quantity, _isAddition);
              Navigator.of(context).pop();
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Theme.of(context).primaryColor,
            foregroundColor: Colors.white,
          ),
          child: const Text('Confirm Adjustment'),
        ),
      ],
    );
  }

  Widget _buildTypeButton({
    required String label,
    required IconData icon,
    required bool isSelected,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.15) : Colors.transparent,
          border: Border.all(
            color: isSelected ? color : Colors.grey[300]!,
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: isSelected ? color : Colors.grey[400],
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? color : Colors.grey[600],
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Show the stock adjustment dialog
Future<void> showStockAdjustmentDialog({
  required BuildContext context,
  required Product product,
  required Function(int quantity, bool isAddition) onConfirm,
}) {
  return showDialog(
    context: context,
    builder: (context) => StockAdjustmentDialog(
      product: product,
      onConfirm: onConfirm,
    ),
  );
}
