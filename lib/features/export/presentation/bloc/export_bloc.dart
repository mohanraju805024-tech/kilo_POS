import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../core/data/hive_database.dart';
import '../../../product/data/models/product_model.dart';
import '../../../customers/data/models/customer_model.dart';
import '../../../sales/domain/entities/sale_record.dart';
import '../../../shop/domain/entities/shop.dart';
import '../../domain/usecases/export_usecases.dart';
import '../../domain/usecases/pdf_usecases.dart';
import 'export_event.dart';
import 'export_state.dart';

class ExportBloc extends Bloc<ExportEvent, ExportState> {
  final ExportProductsUseCase exportProductsUseCase;
  final ExportCustomersUseCase exportCustomersUseCase;
  final GenerateSampleProductExcelUseCase generateSampleProductExcelUseCase;
  final GenerateSampleCustomerExcelUseCase generateSampleCustomerExcelUseCase;
  final ImportProductsUseCase importProductsUseCase;
  final ImportCustomersUseCase importCustomersUseCase;
  final GenerateBillPdfUseCase generateBillPdfUseCase;
  final GenerateSalesReportPdfUseCase generateSalesReportPdfUseCase;
  final ShareBillPdfUseCase shareBillPdfUseCase;

  // Current sale being processed
  SaleRecord? _currentSale;
  Shop? _currentShop;

  ExportBloc({
    required this.exportProductsUseCase,
    required this.exportCustomersUseCase,
    required this.generateSampleProductExcelUseCase,
    required this.generateSampleCustomerExcelUseCase,
    required this.importProductsUseCase,
    required this.importCustomersUseCase,
    required this.generateBillPdfUseCase,
    required this.generateSalesReportPdfUseCase,
    required this.shareBillPdfUseCase,
  }) : super(const ExportInitial()) {
    on<ExportProductsEvent>(_onExportProducts);
    on<ExportCustomersEvent>(_onExportCustomers);
    on<GenerateSampleProductFormatEvent>(_onGenerateSampleProductFormat);
    on<GenerateSampleCustomerFormatEvent>(_onGenerateSampleCustomerFormat);
    on<ImportProductsEvent>(_onImportProducts);
    on<ImportCustomersEvent>(_onImportCustomers);
    on<GenerateBillPdfEvent>(_onGenerateBillPdf);
    on<GenerateSalesReportPdfEvent>(_onGenerateSalesReportPdf);
    on<ShareBillPdfEvent>(_onShareBillPdf);
    on<ResetExportStateEvent>(_onResetState);
  }

  void setCurrentSale(SaleRecord sale) {
    _currentSale = sale;
  }

  void setCurrentShop(Shop shop) {
    _currentShop = shop;
  }

  Future<void> _onExportProducts(
    ExportProductsEvent event,
    Emitter<ExportState> emit,
  ) async {
    emit(const ExportLoading(message: 'Exporting products...'));
    
    try {
      // Get all products from Hive
      final products = HiveDatabase.productBox.values
          .map((model) => model.toEntity())
          .toList();

      if (products.isEmpty) {
        emit(const ExportError(message: 'No products to export'));
        return;
      }

      final fileName = 'products_${DateTime.now().millisecondsSinceEpoch}.xlsx';
      
      final result = await exportProductsUseCase(
        ExportProductsParams(products: products, fileName: fileName),
      );

      result.fold(
        (failure) => emit(ExportError(message: failure.message)),
        (file) => emit(ExportSuccess(
          message: 'Products exported to: ${file.path}',
          filePath: file.path,
        )),
      );
    } catch (e) {
      emit(ExportError(message: 'Failed to export products: $e'));
    }
  }

  Future<void> _onExportCustomers(
    ExportCustomersEvent event,
    Emitter<ExportState> emit,
  ) async {
    emit(const ExportLoading(message: 'Exporting customers...'));
    
    try {
      // Get all customers from Hive
      final customers = HiveDatabase.customerBox.values
          .map((model) => model.toEntity())
          .toList();

      if (customers.isEmpty) {
        emit(const ExportError(message: 'No customers to export'));
        return;
      }

      final fileName = 'customers_${DateTime.now().millisecondsSinceEpoch}.xlsx';
      
      final result = await exportCustomersUseCase(
        ExportCustomersParams(customers: customers, fileName: fileName),
      );

      result.fold(
        (failure) => emit(ExportError(message: failure.message)),
        (file) => emit(ExportSuccess(
          message: 'Customers exported to: ${file.path}',
          filePath: file.path,
        )),
      );
    } catch (e) {
      emit(ExportError(message: 'Failed to export customers: $e'));
    }
  }

  Future<void> _onGenerateSampleProductFormat(
    GenerateSampleProductFormatEvent event,
    Emitter<ExportState> emit,
  ) async {
    emit(const ExportLoading(message: 'Generating sample format...'));
    
    final result = await generateSampleProductExcelUseCase(NoParams());

    result.fold(
      (failure) => emit(ExportError(message: failure.message)),
      (file) => emit(SampleFormatGenerated(
        filePath: file.path,
        formatType: 'products',
      )),
    );
  }

  Future<void> _onGenerateSampleCustomerFormat(
    GenerateSampleCustomerFormatEvent event,
    Emitter<ExportState> emit,
  ) async {
    emit(const ExportLoading(message: 'Generating sample format...'));
    
    final result = await generateSampleCustomerExcelUseCase(NoParams());

    result.fold(
      (failure) => emit(ExportError(message: failure.message)),
      (file) => emit(SampleFormatGenerated(
        filePath: file.path,
        formatType: 'customers',
      )),
    );
  }

  Future<void> _onImportProducts(
    ImportProductsEvent event,
    Emitter<ExportState> emit,
  ) async {
    emit(const ExportLoading(message: 'Importing products...'));
    
    final result = await importProductsUseCase(
      ImportProductsParams(filePath: event.filePath),
    );

    result.fold(
      (failure) => emit(ExportError(message: failure.message)),
      (products) => emit(ImportProductsSuccess(products: products)),
    );
  }

  Future<void> _onImportCustomers(
    ImportCustomersEvent event,
    Emitter<ExportState> emit,
  ) async {
    emit(const ExportLoading(message: 'Importing customers...'));
    
    final result = await importCustomersUseCase(
      ImportCustomersParams(filePath: event.filePath),
    );

    result.fold(
      (failure) => emit(ExportError(message: failure.message)),
      (customers) => emit(ImportCustomersSuccess(customers: customers)),
    );
  }

  Future<void> _onGenerateBillPdf(
    GenerateBillPdfEvent event,
    Emitter<ExportState> emit,
  ) async {
    if (_currentSale == null || _currentShop == null) {
      emit(const ExportError(message: 'Sale or Shop data not available'));
      return;
    }

    emit(const ExportLoading(message: 'Generating bill PDF...'));
    
    final result = await generateBillPdfUseCase(
      GenerateBillPdfParams(sale: _currentSale!, shop: _currentShop!),
    );

    result.fold(
      (failure) => emit(ExportError(message: failure.message)),
      (file) => emit(ExportSuccess(
        message: 'Bill PDF saved successfully',
        filePath: file.path,
      )),
    );
  }

  Future<void> _onGenerateSalesReportPdf(
    GenerateSalesReportPdfEvent event,
    Emitter<ExportState> emit,
  ) async {
    if (_currentShop == null) {
      emit(const ExportError(message: 'Shop data not available'));
      return;
    }

    emit(const ExportLoading(message: 'Generating sales report PDF...'));
    
    try {
      // Get sales within date range
      final allSales = HiveDatabase.salesBox.values
          .map((model) => model.toEntity())
          .toList();

      final filteredSales = allSales.where((sale) {
        final saleDate = DateTime(
          sale.dateTime.year,
          sale.dateTime.month,
          sale.dateTime.day,
        );
        final start = DateTime(
          event.startDate.year,
          event.startDate.month,
          event.startDate.day,
        );
        final end = DateTime(
          event.endDate.year,
          event.endDate.month,
          event.endDate.day,
        );
        return !saleDate.isBefore(start) && !saleDate.isAfter(end);
      }).toList();

      final result = await generateSalesReportPdfUseCase(
        GenerateSalesReportPdfParams(
          sales: filteredSales,
          startDate: event.startDate,
          endDate: event.endDate,
          shop: _currentShop!,
        ),
      );

      result.fold(
        (failure) => emit(ExportError(message: failure.message)),
        (file) => emit(ExportSuccess(
          message: 'Sales report PDF saved successfully',
          filePath: file.path,
        )),
      );
    } catch (e) {
      emit(ExportError(message: 'Failed to generate sales report: $e'));
    }
  }

  Future<void> _onShareBillPdf(
    ShareBillPdfEvent event,
    Emitter<ExportState> emit,
  ) async {
    if (_currentSale == null || _currentShop == null) {
      emit(const ExportError(message: 'Sale or Shop data not available'));
      return;
    }

    emit(const ExportLoading(message: 'Sharing bill...'));
    
    final result = await shareBillPdfUseCase(
      ShareBillPdfParams(sale: _currentSale!, shop: _currentShop!),
    );

    result.fold(
      (failure) => emit(ExportError(message: failure.message)),
      (_) => emit(const ExportSuccess(message: 'Bill shared successfully')),
    );
  }

  void _onResetState(
    ResetExportStateEvent event,
    Emitter<ExportState> emit,
  ) {
    emit(const ExportInitial());
  }
}
