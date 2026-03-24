import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../../product/domain/entities/product.dart';
import '../../../product/domain/repositories/product_repository.dart';
import 'print_barcode_event.dart';
import 'print_barcode_state.dart';

class PrintBarcodeBloc extends Bloc<PrintBarcodeEvent, PrintBarcodeState> {
  final ProductRepository productRepository;

  PrintBarcodeBloc({required this.productRepository})
      : super(PrintBarcodeInitial()) {
    on<LoadProductsEvent>(_onLoadProducts);
    on<UpdateProductQuantityEvent>(_onUpdateProductQuantity);
    on<GenerateLabelsEvent>(_onGenerateLabels);
    on<ResetSelectionEvent>(_onResetSelection);
    on<SearchProductsEvent>(_onSearchProducts);
  }

  Future<void> _onLoadProducts(
    LoadProductsEvent event,
    Emitter<PrintBarcodeState> emit,
  ) async {
    emit(PrintBarcodeLoading());
    
    final result = await productRepository.getProducts();
    
    result.fold(
      (failure) => emit(PrintBarcodeError(message: failure.message)),
      (products) => emit(PrintBarcodeLoaded(products: products)),
    );
  }

  void _onUpdateProductQuantity(
    UpdateProductQuantityEvent event,
    Emitter<PrintBarcodeState> emit,
  ) {
    final currentState = state;
    if (currentState is PrintBarcodeLoaded) {
      final updatedQuantities = Map<String, int>.from(currentState.selectedQuantities);
      
      if (event.quantity <= 0) {
        updatedQuantities.remove(event.productId);
      } else {
        updatedQuantities[event.productId] = event.quantity;
      }
      
      emit(currentState.copyWith(selectedQuantities: updatedQuantities));
    }
  }

  Future<void> _onGenerateLabels(
    GenerateLabelsEvent event,
    Emitter<PrintBarcodeState> emit,
  ) async {
    final currentState = state;
    if (currentState is! PrintBarcodeLoaded) return;
    
    if (currentState.totalLabels == 0) {
      emit(const PrintBarcodeError(message: 'No labels selected'));
      emit(currentState);
      return;
    }

    emit(PrintBarcodeGenerating());

    try {
      final pdfBytes = await _generateBarcodePdf(
        currentState.products,
        currentState.selectedQuantities,
      );
      emit(PrintBarcodeGenerated(pdfBytes: pdfBytes));
    } catch (e) {
      emit(PrintBarcodeError(message: 'Failed to generate PDF: $e'));
    }
  }

  void _onResetSelection(
    ResetSelectionEvent event,
    Emitter<PrintBarcodeState> emit,
  ) {
    final currentState = state;
    if (currentState is PrintBarcodeLoaded) {
      emit(currentState.copyWith(
        selectedQuantities: {},
        searchQuery: '',
      ));
    }
  }

  void _onSearchProducts(
    SearchProductsEvent event,
    Emitter<PrintBarcodeState> emit,
  ) {
    final currentState = state;
    if (currentState is PrintBarcodeLoaded) {
      emit(currentState.copyWith(searchQuery: event.query));
    }
  }

  Future<Uint8List> _generateBarcodePdf(
    List<Product> products,
    Map<String, int> selectedQuantities,
  ) async {
    final pdf = pw.Document();

    // Generate list of all labels to print
    final List<MapEntry<Product, int>> labelsToPrint = [];

    for (final entry in selectedQuantities.entries) {
      final product = products.firstWhere(
        (p) => p.id == entry.key,
        orElse: () => throw Exception('Product not found'),
      );
      for (int i = 0; i < entry.value; i++) {
        labelsToPrint.add(MapEntry(product, i));
      }
    }

    // Thermal label dimensions: 50mm x 25mm
    // Using PdfPageFormat with millimeter units
    const thermalFormat = PdfPageFormat(50 * PdfPageFormat.mm, 25 * PdfPageFormat.mm);

    // Create a SEPARATE page for EACH label (not a grid)
    for (final entry in labelsToPrint) {
      pdf.addPage(
        pw.Page(
          pageFormat: thermalFormat,
          margin: const pw.EdgeInsets.all(1),
          build: (pw.Context context) {
            return _buildThermalLabel(entry.key);
          },
        ),
      );
    }

    return pdf.save();
  }

  pw.Widget _buildThermalLabel(Product product) {
    return pw.Column(
      mainAxisAlignment: pw.MainAxisAlignment.center,
      children: [
        // Top: Product Name
        pw.Text(
          product.name,
          style: pw.TextStyle(
            fontSize: 8,
            fontWeight: pw.FontWeight.bold,
          ),
          maxLines: 1,
          overflow: pw.TextOverflow.clip,
        ),
        pw.SizedBox(height: 1),
        // Middle: Barcode (expands to fill width)
        pw.BarcodeWidget(
          barcode: pw.Barcode.code128(),
          data: product.barcode,
          width: 45 * PdfPageFormat.mm,
          height: 12 * PdfPageFormat.mm,
          textStyle: pw.TextStyle(
            fontSize: 6,
            fontWeight: pw.FontWeight.normal,
          ),
        ),
        pw.SizedBox(height: 1),
        // Bottom: MRP
        pw.Text(
          'MRP: ₹${product.mrp.toStringAsFixed(2)}',
          style: const pw.TextStyle(
            fontSize: 7,
          ),
        ),
      ],
    );
  }
}
