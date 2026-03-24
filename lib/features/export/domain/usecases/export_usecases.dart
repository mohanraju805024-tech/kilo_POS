import 'dart:io';
import 'package:fpdart/fpdart.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../core/data/excel_service.dart';
import '../../../product/domain/entities/product.dart';
import '../../../customers/domain/entities/customer.dart';

// Export Products Use Case
class ExportProductsParams {
  final List<Product> products;
  final String fileName;

  ExportProductsParams({required this.products, required this.fileName});
}

class ExportProductsUseCase implements UseCase<File, ExportProductsParams> {
  @override
  Future<Either<Failure, File>> call(ExportProductsParams params) async {
    try {
      final productsData = params.products.map((p) => {
        'name': p.name,
        'barcode': p.barcode,
        'price': p.price,
        'ws': p.ws,
        'mrp': p.mrp,
        'stock': p.stock,
        'batchNo': p.batchNo,
      }).toList();

      return ExcelService.exportProducts(productsData, params.fileName);
    } catch (e) {
      return Left(ExportFailure('Failed to export products: $e'));
    }
  }
}

// Export Customers Use Case
class ExportCustomersParams {
  final List<Customer> customers;
  final String fileName;

  ExportCustomersParams({required this.customers, required this.fileName});
}

class ExportCustomersUseCase implements UseCase<File, ExportCustomersParams> {
  @override
  Future<Either<Failure, File>> call(ExportCustomersParams params) async {
    try {
      final customersData = params.customers.map((c) => {
        'name': c.name,
        'phone': c.phone,
        'email': c.email ?? '',
        'address': c.address ?? '',
        'creditBalance': c.creditBalance,
      }).toList();

      return ExcelService.exportCustomers(customersData, params.fileName);
    } catch (e) {
      return Left(ExportFailure('Failed to export customers: $e'));
    }
  }
}

// Generate Sample Product Excel Use Case
class GenerateSampleProductExcelUseCase implements UseCase<File, NoParams> {
  @override
  Future<Either<Failure, File>> call(NoParams params) async {
    return ExcelService.generateSampleProductExcel();
  }
}

// Generate Sample Customer Excel Use Case
class GenerateSampleCustomerExcelUseCase implements UseCase<File, NoParams> {
  @override
  Future<Either<Failure, File>> call(NoParams params) async {
    return ExcelService.generateSampleCustomerExcel();
  }
}

// Import Products Use Case
class ImportProductsParams {
  final String filePath;

  ImportProductsParams({required this.filePath});
}

class ImportProductsUseCase 
    implements UseCase<List<Map<String, dynamic>>, ImportProductsParams> {
  @override
  Future<Either<Failure, List<Map<String, dynamic>>>> call(
    ImportProductsParams params,
  ) async {
    return ExcelService.importProducts(params.filePath);
  }
}

// Import Customers Use Case
class ImportCustomersParams {
  final String filePath;

  ImportCustomersParams({required this.filePath});
}

class ImportCustomersUseCase 
    implements UseCase<List<Map<String, dynamic>>, ImportCustomersParams> {
  @override
  Future<Either<Failure, List<Map<String, dynamic>>>> call(
    ImportCustomersParams params,
  ) async {
    return ExcelService.importCustomers(params.filePath);
  }
}


