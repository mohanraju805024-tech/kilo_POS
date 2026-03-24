import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:printing/printing.dart';
import '../bloc/product_bloc.dart';
import '../../domain/entities/product.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/app_validators.dart';
import '../../../../core/data/pdf_service.dart';
import '../../../../core/data/hive_database.dart';
import '../../../../core/service_locator.dart';
import '../../../settings/domain/repositories/app_config_repository.dart';
import '../widgets/stock_adjustment_dialog.dart';

class ProductListPage extends StatefulWidget {
  const ProductListPage({super.key});

  @override
  State<ProductListPage> createState() => _ProductListPageState();
}

class _ProductListPageState extends State<ProductListPage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _scanQR(List<Product> products) async {
    final barcode = await context.push<String>('/scanner');
    if (barcode != null && barcode.isNotEmpty) {
      final matchedProduct =
          products.where((p) => p.barcode == barcode).firstOrNull;
      if (matchedProduct != null) {
        _searchController.text = matchedProduct.name;
      } else {
        _searchController.text =
            barcode; // If not found, just put barcode in search
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final borderColor = Colors.grey[100]!;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.chevron_left,
              size: 28, color: Theme.of(context).primaryColor),
          onPressed: () => context.pop(),
        ),
        title: const Text('Product Management',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        centerTitle: true,
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: BlocBuilder<ProductBloc, ProductState>(
                builder: (context, state) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _searchController,
                          textCapitalization: TextCapitalization.words,
                          decoration: InputDecoration(
                            hintText: 'Scan or enter barcode',
                            prefixIcon: Icon(
                              Icons.search,
                              color: Colors.grey[400],
                            ),
                          ),
                          validator:
                              AppValidators.required('Please enter a barcode'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: IconButton(
                          icon: const Icon(Icons.qr_code_scanner,
                              color: AppTheme.primaryColor),
                          onPressed: () => _scanQR(state.products),
                          padding: const EdgeInsets.all(15),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.orange.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: PopupMenuButton<SortOption>(
                          icon: const Icon(Icons.sort, color: Colors.orange),
                          tooltip: 'Sort products',
                          onSelected: (sortOption) {
                            context.read<ProductBloc>().add(SortProducts(sortOption));
                          },
                          itemBuilder: (context) => [
                            const PopupMenuItem(
                              value: SortOption.nameAsc,
                              child: Text('Name (A-Z)'),
                            ),
                            const PopupMenuItem(
                              value: SortOption.nameDesc,
                              child: Text('Name (Z-A)'),
                            ),
                            const PopupMenuItem(
                              value: SortOption.barcodeAsc,
                              child: Text('Barcode (Asc)'),
                            ),
                            const PopupMenuItem(
                              value: SortOption.barcodeDesc,
                              child: Text('Barcode (Desc)'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text('Tap the icon to open camera scanner',
                      style: TextStyle(fontSize: 12, color: Color(0xFF4C669A))),
                ],
              );
            }),
          ),

          Expanded(
            child: BlocConsumer<ProductBloc, ProductState>(
              listener: (context, state) {
                if (state.status == ProductStatus.success &&
                    state.message != null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                        content: Text(state.message!),
                        backgroundColor: Colors.green),
                  );
                } else if (state.status == ProductStatus.error &&
                    state.message != null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                        content: Text(state.message!),
                        backgroundColor: Colors.red),
                  );
                }
              },
              builder: (context, state) {
                if (state.status == ProductStatus.loading &&
                    state.products.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (state.products.isEmpty) {
                  if (state.status == ProductStatus.error) {
                    return Center(child: Text('Error: ${state.message}'));
                  }
                  return const Center(
                      child: Text('No products found. Add some!'));
                }

                final filteredProducts = state.products
                    .where((product) =>
                        product.name.toLowerCase().contains(_searchQuery) ||
                        product.barcode.toLowerCase().contains(_searchQuery))
                    .toList();

                if (filteredProducts.isEmpty) {
                  return const Center(
                      child: Text('No products match your search.'));
                }

                return ListView.separated(
                  padding: const EdgeInsets.only(
                      left: 16, right: 16, top: 8, bottom: 100),
                  itemCount: filteredProducts.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final product = filteredProducts[index];
                    return Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: borderColor),
                        boxShadow: const [
                          BoxShadow(
                              color: Colors.black12,
                              blurRadius: 4,
                              offset: Offset(0, 2))
                        ],
                      ),
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  product.name,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 15),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  children: [
                                    _buildInfoChip(
                                        'Barcode', product.barcode),
                                    _buildInfoChip(
                                        'MRP', '₹${product.mrp.toStringAsFixed(2)}'),
                                    _buildInfoChip('Purchase',
                                        '₹${product.price.toStringAsFixed(2)}'),
                                    _buildInfoChip(
                                        'Qty', '${product.stock}',
                                        isStock: true,
                                        stockValue: product.stock),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                decoration: BoxDecoration(
                                  color: Colors.orange.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: IconButton(
                                  icon: const Icon(Icons.balance_rounded,
                                      color: Colors.orange, size: 20),
                                  constraints: const BoxConstraints(),
                                  padding: const EdgeInsets.all(8),
                                  tooltip: 'Adjust Stock',
                                  onPressed: () =>
                                      _showStockAdjustment(context, product),
                                ),
                              ),
                              const SizedBox(height: 8),
                              if (HiveDatabase.settingsBox.get('showPurchaseInfo', defaultValue: true) as bool)
                              Container(
                                decoration: BoxDecoration(
                                  color: Colors.blue.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: IconButton(
                                  icon: const Icon(Icons.history_rounded,
                                      color: Colors.blue, size: 20),
                                  constraints: const BoxConstraints(),
                                  padding: const EdgeInsets.all(8),
                                  tooltip: 'View Purchase History',
                                  onPressed: () {
                                    // Navigate to detailed purchase history with product name
                                    context.push(
                                      '/settings/purchases/detailed-history',
                                      extra: product.name,
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(height: 8),
                              if (HiveDatabase.settingsBox.get('showPrintLabel', defaultValue: true) as bool)
                              Container(
                                decoration: BoxDecoration(
                                  color: Colors.purple.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: IconButton(
                                  icon: const Icon(Icons.qr_code,
                                      color: Colors.purple, size: 20),
                                  constraints: const BoxConstraints(),
                                  padding: const EdgeInsets.all(8),
                                  tooltip: 'Print Sticker',
                                  onPressed: () => _printSticker(context, product),
                                ),
                              ),
                              const SizedBox(height: 8),
                              if (HiveDatabase.settingsBox.get('showSalesInfo', defaultValue: true) as bool)
                              Container(
                                decoration: BoxDecoration(
                                  color: Colors.teal.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: IconButton(
                                  icon: const Icon(Icons.analytics,
                                      color: Colors.teal, size: 20),
                                  constraints: const BoxConstraints(),
                                  padding: const EdgeInsets.all(8),
                                  tooltip: 'View Sales Info',
                                  onPressed: () {
                                    // Navigate to product analytics filtered by this product
                                    context.push(
                                      '/settings/product-analytics',
                                      extra: product.name,
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryColor
                                      .withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: IconButton(
                                  icon: const Icon(Icons.edit_rounded,
                                      color: AppTheme.primaryColor, size: 20),
                                  constraints: const BoxConstraints(),
                                  padding: const EdgeInsets.all(8),
                                  onPressed: () {
                                    context.push('/products/edit/${product.id}',
                                        extra: product);
                                  },
                                ),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                decoration: BoxDecoration(
                                  color: Colors.red.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: IconButton(
                                  icon: const Icon(Icons.delete_outline_rounded,
                                      color: Colors.red, size: 20),
                                  constraints: const BoxConstraints(),
                                  padding: const EdgeInsets.all(8),
                                  onPressed: () =>
                                      _confirmDelete(context, product),
                                ),
                              ),
                            ],
                          )
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/products/add'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        shape: const CircleBorder(),
        child: const Icon(Icons.add, size: 32),
      ),
    );
  }

  void _confirmDelete(BuildContext context, Product product) {
    showDialog(
      context: context,
      builder: (innerContext) {
        return AlertDialog(
          title: const Text('Delete Product'),
          content: Text('Are you sure you want to delete ${product.name}?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(innerContext),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                context.read<ProductBloc>().add(DeleteProduct(product.id));
                Navigator.pop(innerContext);
              },
              child: const Text('Delete', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }

  void _showStockAdjustment(BuildContext context, Product product) {
    showStockAdjustmentDialog(
      context: context,
      product: product,
      onConfirm: (quantity, isAddition) {
        context.read<ProductBloc>().add(AdjustProductStock(
              productId: product.id,
              adjustmentQuantity: quantity,
              isAddition: isAddition,
            ));
      },
    );
  }

  void _printSticker(BuildContext context, Product product) async {
    // Show loading indicator
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (loadingCtx) => const Center(
        child: CircularProgressIndicator(),
      ),
    );

    // Get default label format from settings box (bypasses dialog)
    final settingsBox = HiveDatabase.settingsBox;
    final String? savedLabelFormat = settingsBox.get('defaultLabelFormat') as String?;
    
    // Get default barcode layout from settings for width/height
    final appConfigRepo = sl<AppConfigRepository>();
    final defaultLayoutResult = await appConfigRepo.getDefaultBarcodeLayout();
    
    int stickerWidth = 50;
    int stickerHeight = 25;
    String stickerLayoutTemplate = 'single';
    
    defaultLayoutResult.fold(
      (failure) {
        // Use defaults if can't get layout
      },
      (layout) {
        if (layout != null) {
          stickerWidth = layout.stickerWidth;
          stickerHeight = layout.stickerHeight;
          // Use saved preference if available, otherwise use layout's template
          stickerLayoutTemplate = savedLabelFormat ?? layout.stickerLayoutTemplate;
        }
      },
    );

    // Generate the product sticker PDF
    final result = await PdfService.generateProductStickerPdf(
      product: product,
      stickerWidth: stickerWidth,
      stickerHeight: stickerHeight,
      stickerLayoutTemplate: stickerLayoutTemplate,
    );

    // Dismiss loading indicator
    Navigator.of(context).pop();

    result.fold(
      (failure) {
        // Show error
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(failure.message),
            backgroundColor: Colors.red,
          ),
        );
      },
      (pdfBytes) {
        // Show PDF preview and print
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (ctx) => Scaffold(
              appBar: AppBar(
                title: Text('Sticker: ${product.name}'),
                backgroundColor: Colors.transparent,
                elevation: 0,
                leading: IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ),
              body: PdfPreview(
                build: (format) async => Uint8List.fromList(pdfBytes),
                canChangePageFormat: false,
                canChangeOrientation: false,
                canDebug: false,
                allowPrinting: true,
                allowSharing: true,
                pdfFileName: 'sticker_${product.barcode}.pdf',
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildInfoChip(String label, String value, {bool isStock = false, int stockValue = 0}) {
    Color bgColor;
    Color textColor;
    
    if (isStock) {
      if (stockValue <= 0) {
        bgColor = Colors.red.withValues(alpha: 0.1);
        textColor = Colors.red;
      } else if (stockValue <= 5) {
        bgColor = Colors.orange.withValues(alpha: 0.1);
        textColor = Colors.orange;
      } else {
        bgColor = Colors.green.withValues(alpha: 0.1);
        textColor = Colors.green;
      }
    } else {
      bgColor = Colors.grey.withValues(alpha: 0.1);
      textColor = Colors.grey[700]!;
    }
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label: ',
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey[600],
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}
