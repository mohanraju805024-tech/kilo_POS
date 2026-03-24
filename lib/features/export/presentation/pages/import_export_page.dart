import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'dart:io';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/service_locator.dart';
import '../../../../core/data/hive_database.dart';
import '../../../product/data/models/product_model.dart';
import '../../../customers/data/models/customer_model.dart';
import '../../../shop/presentation/bloc/shop_bloc.dart';
import '../bloc/export_bloc.dart';
import '../bloc/export_event.dart';
import '../bloc/export_state.dart';

class ImportExportPage extends StatelessWidget {
  const ImportExportPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => sl<ExportBloc>(),
      child: const ImportExportView(),
    );
  }
}

class ImportExportView extends StatefulWidget {
  const ImportExportView({super.key});

  @override
  State<ImportExportView> createState() => _ImportExportViewState();
}

class _ImportExportViewState extends State<ImportExportView> {
  @override
  void initState() {
    super.initState();
    // Set current shop for PDF generation
    final shopState = context.read<ShopBloc>().state;
    if (shopState is ShopLoaded) {
      context.read<ExportBloc>().setCurrentShop(shopState.shop);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Import / Export'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: BlocConsumer<ExportBloc, ExportState>(
        listener: (context, state) {
          if (state is ExportSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Colors.green,
              ),
            );
          } else if (state is ExportError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Colors.red,
              ),
            );
          } else if (state is SampleFormatGenerated) {
            _showSampleFormatDialog(context, state.filePath, state.formatType);
          } else if (state is ImportProductsSuccess) {
            _showImportProductsDialog(context, state.products);
          } else if (state is ImportCustomersSuccess) {
            _showImportCustomersDialog(context, state.customers);
          }
        },
        builder: (context, state) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Products Section
                _buildSectionTitle('Products'),
                const SizedBox(height: 12),
                _buildActionCard(
                  context,
                  title: 'Export Products',
                  subtitle: 'Export all products to Excel file',
                  icon: Icons.upload_file,
                  onTap: state is ExportLoading
                      ? null
                      : () => context.read<ExportBloc>().add(const ExportProductsEvent()),
                  isLoading: state is ExportLoading && state.message.contains('products'),
                ),
                const SizedBox(height: 12),
                _buildActionCard(
                  context,
                  title: 'Import Products',
                  subtitle: 'Import products from Excel file',
                  icon: Icons.download,
                  onTap: state is ExportLoading
                      ? null
                      : () => _pickAndImportFile(context, isProduct: true),
                  isLoading: state is ExportLoading && state.message.contains('products'),
                ),
                const SizedBox(height: 8),
                _buildActionCard(
                  context,
                  title: 'Download Sample Format',
                  subtitle: 'Get sample Excel format for products',
                  icon: Icons.table_chart,
                  onTap: state is ExportLoading
                      ? null
                      : () => context.read<ExportBloc>().add(const GenerateSampleProductFormatEvent()),
                  isLoading: state is ExportLoading && state.message.contains('sample'),
                  isSecondary: true,
                ),
                const SizedBox(height: 24),

                // Customers Section
                _buildSectionTitle('Customers'),
                const SizedBox(height: 12),
                _buildActionCard(
                  context,
                  title: 'Export Customers',
                  subtitle: 'Export all customers to Excel file',
                  icon: Icons.upload_file,
                  onTap: state is ExportLoading
                      ? null
                      : () => context.read<ExportBloc>().add(const ExportCustomersEvent()),
                  isLoading: state is ExportLoading && state.message.contains('customers'),
                ),
                const SizedBox(height: 12),
                _buildActionCard(
                  context,
                  title: 'Import Customers',
                  subtitle: 'Import customers from Excel file',
                  icon: Icons.download,
                  onTap: state is ExportLoading
                      ? null
                      : () => _pickAndImportFile(context, isProduct: false),
                  isLoading: state is ExportLoading && state.message.contains('customers'),
                ),
                const SizedBox(height: 8),
                _buildActionCard(
                  context,
                  title: 'Download Sample Format',
                  subtitle: 'Get sample Excel format for customers',
                  icon: Icons.table_chart,
                  onTap: state is ExportLoading
                      ? null
                      : () => context.read<ExportBloc>().add(const GenerateSampleCustomerFormatEvent()),
                  isLoading: state is ExportLoading && state.message.contains('sample'),
                  isSecondary: true,
                ),
                if (state is ExportLoading) ...[
                  const SizedBox(height: 24),
                  Center(
                    child: Column(
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 12),
                        Text(state.message),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _buildActionCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback? onTap,
    bool isLoading = false,
    bool isSecondary = false,
  }) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: isSecondary
              ? Colors.grey.shade200
              : Theme.of(context).colorScheme.primaryContainer,
          child: Icon(
            icon,
            color: isSecondary ? Colors.grey : Theme.of(context).colorScheme.primary,
          ),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(subtitle),
        trailing: isLoading
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }

  Future<void> _pickAndImportFile(BuildContext context, {required bool isProduct}) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx', 'xls'],
      );

      if (result != null && result.files.single.path != null) {
        if (isProduct) {
          context.read<ExportBloc>().add(
            ImportProductsEvent(filePath: result.files.single.path!),
          );
        } else {
          context.read<ExportBloc>().add(
            ImportCustomersEvent(filePath: result.files.single.path!),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to pick file: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showImportProductsDialog(BuildContext context, List<Map<String, dynamic>> products) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => _ImportProductsPreviewDialog(
        products: products,
        onConfirm: () async {
          Navigator.of(dialogContext).pop();
          await _saveImportedProducts(context, products);
        },
        onCancel: () {
          Navigator.of(dialogContext).pop();
          context.read<ExportBloc>().add(const ResetExportStateEvent());
        },
      ),
    );
  }

  void _showImportCustomersDialog(BuildContext context, List<Map<String, dynamic>> customers) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Import Customers'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Found ${customers.length} customers to import.'),
            const SizedBox(height: 8),
            const Text('Do you want to import them?'),
            const SizedBox(height: 8),
            const Text(
              'Note: Customers with duplicate phone numbers will be skipped.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              context.read<ExportBloc>().add(const ResetExportStateEvent());
            },
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(dialogContext).pop();
              await _saveImportedCustomers(context, customers);
            },
            child: const Text('Import'),
          ),
        ],
      ),
    );
  }

  Future<void> _saveImportedProducts(
    BuildContext context,
    List<Map<String, dynamic>> products,
  ) async {
    try {
      // Show loading indicator
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                ),
                SizedBox(width: 16),
                Text('Importing products...'),
              ],
            ),
            backgroundColor: Colors.blue,
            duration: Duration(seconds: 1),
          ),
        );
      }

      // Get existing products to check for duplicates
      final existingProducts = _getAllProducts();
      final existingBarcodes = existingProducts.map((p) => p.barcode).toSet();

      int imported = 0;
      int skipped = 0;

      for (final productData in products) {
        final barcode = productData['barcode']?.toString() ?? '';
        
        if (barcode.isEmpty || existingBarcodes.contains(barcode)) {
          skipped++;
          continue;
        }

        // Get the new fields (unit and category) with fallbacks
        final unit = productData['unit']?.toString() ?? 'pcs';
        final category = productData['category']?.toString() ?? 'General';
        
        final product = ProductModel(
          id: barcode,
          name: productData['name']?.toString() ?? '',
          barcode: barcode,
          price: (productData['price'] as num?)?.toDouble() ?? 0.0,
          ws: (productData['ws'] as num?)?.toDouble() ?? 0.0,
          mrp: (productData['mrp'] as num?)?.toDouble() ?? 0.0,
          stock: (productData['stock'] as num?)?.toInt() ?? 0,
          batchNo: (productData['batchNo'] as num?)?.toInt() ?? 1,
        );

        await HiveDatabase.productBox.put(barcode, product);
        existingBarcodes.add(barcode);
        imported++;
      }

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Successfully imported $imported products. $skipped skipped (duplicates or empty).'),
            backgroundColor: imported > 0 ? Colors.green : Colors.orange,
          ),
        );
        context.read<ExportBloc>().add(const ResetExportStateEvent());
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save products: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _saveImportedCustomers(
    BuildContext context,
    List<Map<String, dynamic>> customers,
  ) async {
    try {
      // Get existing customers to check for duplicates
      final existingCustomers = _getAllCustomers();
      final existingPhones = existingCustomers.map((c) => c.phone).toSet();

      int imported = 0;
      int skipped = 0;

      for (final customerData in customers) {
        final phone = customerData['phone']?.toString() ?? '';
        
        if (phone.isEmpty || existingPhones.contains(phone)) {
          skipped++;
          continue;
        }

        final customer = CustomerModel(
          id: phone,
          name: customerData['name']?.toString() ?? '',
          phone: phone,
          email: customerData['email']?.toString(),
          address: customerData['address']?.toString(),
          creditBalance: (customerData['creditBalance'] as num?)?.toDouble() ?? 0.0,
        );

        await HiveDatabase.customerBox.put(phone, customer);
        existingPhones.add(phone);
        imported++;
      }

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Imported $imported customers, skipped $skipped'),
            backgroundColor: Colors.green,
          ),
        );
        context.read<ExportBloc>().add(const ResetExportStateEvent());
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save customers: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  List<ProductModel> _getAllProducts() {
    return HiveDatabase.productBox.values.toList();
  }

  List<CustomerModel> _getAllCustomers() {
    return HiveDatabase.customerBox.values.toList();
  }

  void _showSampleFormatDialog(BuildContext context, String filePath, String formatType) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Sample ${formatType == 'products' ? 'Products' : 'Customers'} Format Generated'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('The sample format file has been created successfully.'),
            const SizedBox(height: 8),
            Text(
              filePath,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 16),
            const Text(
              'Note: You can open the file in Excel or any spreadsheet application to view the format.',
              style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
          ElevatedButton.icon(
            onPressed: () async {
              Navigator.of(dialogContext).pop();
              try {
                // Check if file exists
                final file = File(filePath);
                if (await file.exists()) {
                  await Share.shareXFiles(
                    [XFile(filePath)],
                    text: 'Sample ${formatType == 'products' ? 'Products' : 'Customers'} Format',
                  );
                } else {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('File not found'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Failed to share file: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            icon: const Icon(Icons.share, size: 18),
            label: const Text('Share File'),
          ),
        ],
      ),
    );
  }
}

/// Preview dialog widget showing imported products before confirmation
class _ImportProductsPreviewDialog extends StatelessWidget {
  final List<Map<String, dynamic>> products;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  const _ImportProductsPreviewDialog({
    required this.products,
    required this.onConfirm,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: Container(
        width: double.maxFinite,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(12),
                  topRight: Radius.circular(12),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Import Products Preview',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: onCancel,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Found ${products.length} products to import',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Products with duplicate barcodes will be skipped.',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ),
            
            // Column headers
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: Colors.grey.shade100,
              child: const Row(
                children: [
                  Expanded(flex: 3, child: Text('Name', style: TextStyle(fontWeight: FontWeight.bold))),
                  Expanded(flex: 2, child: Text('Barcode', style: TextStyle(fontWeight: FontWeight.bold))),
                  Expanded(flex: 1, child: Text('MRP', style: TextStyle(fontWeight: FontWeight.bold), textAlign: TextAlign.right)),
                  Expanded(flex: 1, child: Text('Qty', style: TextStyle(fontWeight: FontWeight.bold), textAlign: TextAlign.right)),
                ],
              ),
            ),
            
            // Product list
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                itemCount: products.length,
                itemBuilder: (context, index) {
                  final product = products[index];
                  final name = product['name']?.toString() ?? 'N/A';
                  final barcode = product['barcode']?.toString() ?? 'N/A';
                  final mrp = (product['mrp'] as num?)?.toStringAsFixed(2) ?? '0.00';
                  final quantity = (product['stock'] as num?)?.toString() ?? '0';
                  
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: Colors.grey.shade200),
                      ),
                      color: index.isEven ? Colors.white : Colors.grey.shade50,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: Text(
                            name,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            barcode,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                          ),
                        ),
                        Expanded(
                          flex: 1,
                          child: Text(
                            mrp,
                            textAlign: TextAlign.right,
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                        Expanded(
                          flex: 1,
                          child: Text(
                            quantity,
                            textAlign: TextAlign.right,
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            
            // Action buttons
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: Colors.grey.shade300)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: onCancel,
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    onPressed: onConfirm,
                    icon: const Icon(Icons.check, size: 18),
                    label: const Text('Confirm & Save'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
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
