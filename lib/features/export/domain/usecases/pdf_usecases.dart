import 'dart:io';
import 'package:fpdart/fpdart.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../core/data/pdf_service.dart';
import '../../../sales/domain/entities/sale_record.dart';
import '../../../shop/domain/entities/shop.dart';

// Generate Bill PDF Use Case
class GenerateBillPdfParams {
  final SaleRecord sale;
  final Shop shop;

  GenerateBillPdfParams({required this.sale, required this.shop});
}

class GenerateBillPdfUseCase implements UseCase<File, GenerateBillPdfParams> {
  @override
  Future<Either<Failure, File>> call(GenerateBillPdfParams params) async {
    return PdfService.saveBillPdf(
      sale: params.sale,
      shop: params.shop,
    );
  }
}

// Generate Sales Report PDF Use Case
class GenerateSalesReportPdfParams {
  final List<SaleRecord> sales;
  final DateTime startDate;
  final DateTime endDate;
  final Shop shop;

  GenerateSalesReportPdfParams({
    required this.sales,
    required this.startDate,
    required this.endDate,
    required this.shop,
  });
}

class GenerateSalesReportPdfUseCase 
    implements UseCase<File, GenerateSalesReportPdfParams> {
  @override
  Future<Either<Failure, File>> call(GenerateSalesReportPdfParams params) async {
    return PdfService.saveSalesReportPdf(
      sales: params.sales,
      startDate: params.startDate,
      endDate: params.endDate,
      shop: params.shop,
    );
  }
}

// Print Bill Use Case
class PrintBillParams {
  final SaleRecord sale;
  final Shop shop;

  PrintBillParams({required this.sale, required this.shop});
}

class PrintBillUseCase implements UseCase<bool, PrintBillParams> {
  @override
  Future<Either<Failure, bool>> call(PrintBillParams params) async {
    return PdfService.printBill(
      sale: params.sale,
      shop: params.shop,
    );
  }
}

// Share Bill PDF Use Case
class ShareBillPdfParams {
  final SaleRecord sale;
  final Shop shop;

  ShareBillPdfParams({required this.sale, required this.shop});
}

class ShareBillPdfUseCase implements UseCase<bool, ShareBillPdfParams> {
  @override
  Future<Either<Failure, bool>> call(ShareBillPdfParams params) async {
    return PdfService.shareBill(
      sale: params.sale,
      shop: params.shop,
    );
  }
}

// Get Sales By Date Range Params
class GetSalesByDateRangeParams {
  final DateTime startDate;
  final DateTime endDate;

  GetSalesByDateRangeParams({
    required this.startDate,
    required this.endDate,
  });
}
