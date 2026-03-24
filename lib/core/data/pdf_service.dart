import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:fpdart/fpdart.dart';
import 'package:intl/intl.dart';
import '../../features/billing/domain/entities/cart_item.dart';
import '../../features/billing/presentation/bloc/billing_mode_cubit.dart';
import '../error/failure.dart';
import '../utils/file_utils.dart';
import '../../features/sales/domain/entities/sale_record.dart';
import '../../features/shop/domain/entities/shop.dart';
import '../../features/product/domain/entities/product.dart';
import '../data/hive_database.dart';
import '../../features/purchases/domain/entities/supplier_order_item.dart';

// Use ExternalFolderType from file_utils
typedef PdfExternalFolderType = ExternalFolderType;

// Simple font helpers using built-in PDF fonts
pw.Font _getRegularFont() {
  return pw.Font.helvetica();
}

pw.Font _getBoldFont() {
  return pw.Font.helveticaBold();
}

class PdfService {
  /// Generate a bill PDF and return the bytes - Thermal Receipt Format (58mm roll)
  static Future<Either<Failure, List<int>>> generateBillPdf({
    required SaleRecord sale,
    required Shop shop,
    double? customerOutstandingBalance,
  }) async {
    try {
      // Use google_fonts to support Unicode characters like ₹ (Rupee symbol)
      final pdfFont = _getRegularFont();
      final pdfBoldFont = _getBoldFont();
      
      final pdf = pw.Document(
        theme: pw.ThemeData.withFont(
          base: pdfFont,
          bold: pdfBoldFont,
        ),
      );
      
      // Get custom thermal paper width from settings (default: 80mm)
      final paperWidthMm = HiveDatabase.settingsBox.get('paperWidthMm', defaultValue: 80.0) as double;
      
      // Use thermal roll format (custom width in mm, dynamic height)
      // 1mm = 2.83465 points (approximately)
      final thermalWidth = PdfPageFormat(paperWidthMm * PdfPageFormat.mm, double.infinity);
      
      pdf.addPage(
        pw.MultiPage(
          pageFormat: thermalWidth,
          margin: pw.EdgeInsets.all(2 * PdfPageFormat.mm), // Very small margins for thermal
          build: (context) => [
            // Shop Header - Centered
            _buildThermalHeader(shop, sale),
            pw.SizedBox(height: 3),
            // Dashed divider after header
            pw.Divider(borderStyle: pw.BorderStyle.dashed, thickness: 0.5),
            pw.SizedBox(height: 3),
            // Customer Info - Compact (with credit balance if applicable)
            _buildThermalCustomerInfo(sale, customerOutstandingBalance: customerOutstandingBalance),
            pw.SizedBox(height: 3),
            // Dashed divider before items
            pw.Divider(borderStyle: pw.BorderStyle.dashed, thickness: 0.5),
            pw.SizedBox(height: 3),
            // Items Table - Ultra compact (now with Price column)
            _buildThermalItemsTable(sale),
            pw.SizedBox(height: 3),
            // Dashed divider before totals
            pw.Divider(borderStyle: pw.BorderStyle.dashed, thickness: 0.5),
            pw.SizedBox(height: 3),
            // Totals
            _buildThermalTotals(sale),
            if (shop.footerText != null && shop.footerText!.isNotEmpty) ...[
              pw.SizedBox(height: 5),
              pw.Center(
                child: pw.Text(
                  shop.footerText!,
                  style: const pw.TextStyle(fontSize: 6),
                ),
              ),
            ],
            pw.SizedBox(height: 5),
            // Footer dashed line
            pw.Divider(borderStyle: pw.BorderStyle.dashed, thickness: 0.5),
            pw.SizedBox(height: 2),
            pw.Center(
              child: pw.Text(
                'Thank you for visiting!',
                style: const pw.TextStyle(fontSize: 7),
              ),
            ),
            pw.SizedBox(height: 5),
            // QR Code at the bottom of receipt
            pw.Center(
              child: pw.BarcodeWidget(
                barcode: pw.Barcode.qrCode(),
                data: 'Inv: ${sale.invoiceNumber ?? sale.id.substring(0, 8)} | Total: Rs.${sale.total.toStringAsFixed(2)}',
                width: 60,
                height: 60,
              ),
            ),
          ],
        ),
      );
      
      return Right(await pdf.save());
    } catch (e) {
      return Left(ExportFailure('Failed to generate bill PDF: $e'));
    }
  }

  // Thermal-specific header (centered, smaller fonts)
  static pw.Widget _buildThermalHeader(Shop shop, SaleRecord sale) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        pw.Text(
          shop.name,
          style: pw.TextStyle(
            fontSize: 12,
            fontWeight: pw.FontWeight.bold,
          ),
          textAlign: pw.TextAlign.center,
        ),
        if (shop.addressLine1 != null && shop.addressLine1!.isNotEmpty)
          pw.Text(shop.addressLine1!, style: const pw.TextStyle(fontSize: 7)),
        if (shop.addressLine2 != null && shop.addressLine2!.isNotEmpty)
          pw.Text(shop.addressLine2!, style: const pw.TextStyle(fontSize: 7)),
        if (shop.phoneNumber != null && shop.phoneNumber!.isNotEmpty)
          pw.Text('Ph: ${shop.phoneNumber}', style: const pw.TextStyle(fontSize: 7)),
        pw.SizedBox(height: 2),
        // Fix 2: Split Invoice Number and Date into separate lines with explicit labels
        pw.Text(
          'Inv: ${sale.invoiceNumber ?? sale.id.substring(0, 8)}',
          style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
        ),
        pw.Text(
          'Date: ${DateFormat('dd/MM/yyyy HH:mm').format(sale.dateTime)}',
          style: const pw.TextStyle(fontSize: 7),
        ),
      ],
    );
  }

  // Thermal customer info (compact)
  static pw.Widget _buildThermalCustomerInfo(SaleRecord sale, {double? customerOutstandingBalance}) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              sale.customerName ?? 'Walk-in',
              style: const pw.TextStyle(fontSize: 7),
            ),
            pw.Text(
              sale.paymentMethod ?? 'Cash',
              style: const pw.TextStyle(fontSize: 7),
            ),
          ],
        ),
        // Fix 5: Add Credit Balance Visibility - show balance for credit sales
        if (sale.paymentMethod != null && 
            sale.paymentMethod!.toLowerCase() == 'credit' && 
            customerOutstandingBalance != null) ...[
          pw.SizedBox(height: 2),
          pw.Text(
            'Current Balance: ₹${customerOutstandingBalance.toStringAsFixed(2)}',
            style: pw.TextStyle(fontSize: 7, fontWeight: pw.FontWeight.bold),
          ),
        ],
      ],
    );
  }

  // Thermal items table (5 columns: Sl.no | Item | Qty | Rate | Total)
  static pw.Widget _buildThermalItemsTable(SaleRecord sale) {
    return pw.Table(
      columnWidths: {
        0: const pw.FlexColumnWidth(0.6), // Sl.no
        1: const pw.FlexColumnWidth(2.2), // Item name
        2: const pw.FlexColumnWidth(0.8), // Qty
        3: const pw.FlexColumnWidth(0.9), // Rate
        4: const pw.FlexColumnWidth(1.0), // Total
      },
      children: [
        // Header row
        pw.TableRow(
          children: [
            _buildThermalCell('Sl.no', isHeader: true, alignment: pw.Alignment.center),
            _buildThermalCell('Item', isHeader: true),
            _buildThermalCell('Qty', isHeader: true, alignment: pw.Alignment.center),
            _buildThermalCell('Rate', isHeader: true, alignment: pw.Alignment.centerRight),
            _buildThermalCell('Total', isHeader: true, alignment: pw.Alignment.centerRight),
          ],
        ),
        // Dashed line below header row
        pw.TableRow(
          decoration: const pw.BoxDecoration(
            border: pw.Border(
              bottom: pw.BorderSide(
                width: 0.5,
                style: pw.BorderStyle.dashed,
              ),
            ),
          ),
          children: [
            pw.SizedBox(height: 2),
            pw.SizedBox(height: 2),
            pw.SizedBox(height: 2),
            pw.SizedBox(height: 2),
            pw.SizedBox(height: 2),
          ],
        ),
        // Data rows with Sl.no (index + 1)
        ...sale.items.asMap().entries.map((entry) {
          final index = entry.key;
          final item = entry.value;
          return pw.TableRow(
            children: [
              // Sl.no column
              _buildThermalCell(
                '${index + 1}',
                alignment: pw.Alignment.center,
              ),
              // Item name - truncate if too long for thermal
              _buildThermalCell(_truncateForThermal(item.productName, 15)),
              // Qty with unit
              _buildThermalCell(
                item.unit != null && item.unit!.isNotEmpty
                    ? '${item.quantity}${item.unit}'
                    : item.quantity.toString(),
                alignment: pw.Alignment.center,
              ),
              // Rate (price per unit)
              _buildThermalCell(
                '₹${item.price.toStringAsFixed(0)}',
                alignment: pw.Alignment.centerRight,
              ),
              // Total
              _buildThermalCell(
                '₹${item.total.toStringAsFixed(0)}',
                alignment: pw.Alignment.centerRight,
              ),
            ],
          );
        }),
      ],
    );
  }

  // Truncate text for thermal receipt (avoid wrapping)
  static String _truncateForThermal(String text, int maxLength) {
    if (text.length <= maxLength) return text;
    return '${text.substring(0, maxLength - 2)}..';
  }

  // Thermal cell (compact padding)
  static pw.Widget _buildThermalCell(
    String text, {
    bool isHeader = false,
    pw.Alignment alignment = pw.Alignment.centerLeft,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(vertical: 1, horizontal: 2),
      alignment: alignment,
      child: pw.Text(
        text,
        style: isHeader
            ? pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold)
            : const pw.TextStyle(fontSize: 7),
      ),
    );
  }

  // Thermal totals (compact, right aligned)
  static pw.Widget _buildThermalTotals(SaleRecord sale) {
    return pw.Container(
      alignment: pw.Alignment.centerRight,
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: [
          pw.Row(
            mainAxisSize: pw.MainAxisSize.min,
            children: [
              pw.Text('Subtotal: ', style: const pw.TextStyle(fontSize: 8)),
              pw.Text('₹${sale.subtotal.toStringAsFixed(2)}', style: const pw.TextStyle(fontSize: 8)),
            ],
          ),
          pw.SizedBox(height: 2),
          pw.Row(
            mainAxisSize: pw.MainAxisSize.min,
            children: [
              pw.Text(
                'TOTAL: ',
                style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
              ),
              pw.Text(
                '₹${sale.total.toStringAsFixed(2)}',
                style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Generate a sales report PDF for a date range
  static Future<Either<Failure, List<int>>> generateSalesReportPdf({
    required List<SaleRecord> sales,
    required DateTime startDate,
    required DateTime endDate,
    required Shop shop,
  }) async {
    try {
      // Use built-in fonts for Unicode characters like ₹ (Rupee symbol)
      final pdfFont = _getRegularFont();
      final pdfBoldFont = _getBoldFont();
      
      final pdf = pw.Document(
        theme: pw.ThemeData.withFont(
          base: pdfFont,
          bold: pdfBoldFont,
        ),
      );
      
      // Calculate totals
      final totalSales = sales.length;
      final totalRevenue = sales.fold<double>(0, (sum, sale) => sum + sale.total);
      final totalItems = sales.fold<int>(
        0, 
        (sum, sale) => sum + sale.items.fold<int>(0, (s, item) => s + item.quantity),
      );
      
      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          header: (context) => _buildReportHeader(shop, startDate, endDate),
          build: (context) => [
            _buildSummarySection(totalSales, totalRevenue, totalItems, startDate, endDate),
            pw.SizedBox(height: 30),
            _buildSalesDetailsTable(sales),
          ],
        ),
      );
      
      return Right(await pdf.save());
    } catch (e) {
      return Left(ExportFailure('Failed to generate sales report PDF: $e'));
    }
  }

  /// Save bill PDF to file
  static Future<Either<Failure, File>> saveBillPdf({
    required SaleRecord sale,
    required Shop shop,
  }) async {
    try {
      final result = await generateBillPdf(sale: sale, shop: shop);
      
      return result.fold(
        (failure) => Left(failure),
        (bytes) async {
          final fileName = 'bill_${sale.id.substring(0, 8)}_${DateTime.now().millisecondsSinceEpoch}.pdf';
          return FileUtils.saveBytesToFile(
            bytes,
            fileName,
            folderType: ExternalFolderType.invoices,
          );
        },
      );
    } catch (e) {
      return Left(ExportFailure('Failed to save bill PDF: $e'));
    }
  }

  /// Save sales report PDF to file
  /// Uses salesReports subfolder inside downloads folder
  static Future<Either<Failure, File>> saveSalesReportPdf({
    required List<SaleRecord> sales,
    required DateTime startDate,
    required DateTime endDate,
    required Shop shop,
  }) async {
    try {
      final result = await generateSalesReportPdf(
        sales: sales,
        startDate: startDate,
        endDate: endDate,
        shop: shop,
      );
      
      return result.fold(
        (failure) => Left(failure),
        (bytes) async {
          final fileName = 'sales_report_${DateFormat('yyyyMMdd').format(startDate)}_${DateFormat('yyyyMMdd').format(endDate)}.pdf';
          // Use salesReports folder (new) instead of invoices
          return FileUtils.saveBytesToFile(
            bytes,
            fileName,
            folderType: ExternalFolderType.salesReports,
          );
        },
      );
    } catch (e) {
      return Left(ExportFailure('Failed to save sales report PDF: $e'));
    }
  }

  /// Print bill directly
  static Future<Either<Failure, bool>> printBill({
    required SaleRecord sale,
    required Shop shop,
  }) async {
    try {
      final result = await generateBillPdf(sale: sale, shop: shop);
      
      return result.fold(
        (failure) => Left(failure),
        (bytes) async {
          await Printing.layoutPdf(
            onLayout: (format) async => Uint8List.fromList(bytes),
          );
          return const Right(true);
        },
      );
    } catch (e) {
      return Left(ExportFailure('Failed to print bill: $e'));
    }
  }

  /// Share bill PDF
  static Future<Either<Failure, bool>> shareBill({
    required SaleRecord sale,
    required Shop shop,
  }) async {
    try {
      final result = await generateBillPdf(sale: sale, shop: shop);
      
      return result.fold(
        (failure) => Left(failure),
        (bytes) async {
          await Printing.sharePdf(
            bytes: Uint8List.fromList(bytes),
            filename: 'bill_${sale.id.substring(0, 8)}.pdf',
          );
          return const Right(true);
        },
      );
    } catch (e) {
      return Left(ExportFailure('Failed to share bill: $e'));
    }
  }

  // Helper methods for building PDF content
  static pw.Widget _buildBillHeader(Shop shop, SaleRecord sale) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        pw.Text(
          shop.name,
          style: pw.TextStyle(
            fontSize: 24,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        if (shop.addressLine1 != null && shop.addressLine1!.isNotEmpty)
          pw.Text(shop.addressLine1!),
        if (shop.addressLine2 != null && shop.addressLine2!.isNotEmpty)
          pw.Text(shop.addressLine2!),
        if (shop.phoneNumber != null && shop.phoneNumber!.isNotEmpty)
          pw.Text('Phone: ${shop.phoneNumber}'),
        pw.SizedBox(height: 10),
        pw.Text(
          'BILL',
          style: pw.TextStyle(
            fontSize: 18,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.Text('Bill #: ${sale.id.substring(0, 8)}'),
        pw.Text('Date: ${DateFormat('dd/MM/yyyy HH:mm').format(sale.dateTime)}'),
      ],
    );
  }

  static pw.Widget _buildCustomerInfo(SaleRecord sale) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Customer Details',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 5),
          pw.Text('Name: ${sale.customerName ?? "Walk-in Customer"}'),
          if (sale.customerPhone != null && sale.customerPhone!.isNotEmpty)
            pw.Text('Phone: ${sale.customerPhone}'),
          if (sale.paymentMethod != null && sale.paymentMethod!.isNotEmpty)
            pw.Text('Payment Method: ${sale.paymentMethod}'),
        ],
      ),
    );
  }

  static pw.Widget _buildItemsTable(SaleRecord sale) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey300),
      columnWidths: {
        0: const pw.FlexColumnWidth(3), // Item name - wider for product names
        1: const pw.FlexColumnWidth(1.5), // Qty + Unit - enough for "10 Pcs"
        2: const pw.FlexColumnWidth(1.2), // Price
        3: const pw.FlexColumnWidth(1.2), // Total
      },
      children: [
        // Header row
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: PdfColors.grey200),
          children: [
            _buildTableCell('Item', isHeader: true),
            _buildTableCell('Qty', isHeader: true, alignment: pw.Alignment.center),
            _buildTableCell('Price', isHeader: true, alignment: pw.Alignment.centerRight),
            _buildTableCell('Total', isHeader: true, alignment: pw.Alignment.centerRight),
          ],
        ),
        // Data rows
        ...sale.items.map((item) => pw.TableRow(
          children: [
            _buildTableCell(item.productName),
            _buildTableCell(
              item.unit != null && item.unit!.isNotEmpty
                  ? '${item.quantity} ${item.unit}'
                  : item.quantity.toString(),
              alignment: pw.Alignment.center,
            ),
            _buildTableCell('₹${item.price.toStringAsFixed(2)}', alignment: pw.Alignment.centerRight),
            _buildTableCell('₹${item.total.toStringAsFixed(2)}', alignment: pw.Alignment.centerRight),
          ],
        )),
      ],
    );
  }

  static pw.Widget _buildTotals(SaleRecord sale) {
    return pw.Container(
      alignment: pw.Alignment.centerRight,
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: [
          pw.Row(
            mainAxisSize: pw.MainAxisSize.min,
            children: [
              pw.Text('Subtotal: '),
              pw.Text('₹${sale.subtotal.toStringAsFixed(2)}'),
            ],
          ),
          pw.SizedBox(height: 5),
          pw.Row(
            mainAxisSize: pw.MainAxisSize.min,
            children: [
              pw.Text(
                'GRAND TOTAL: ',
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              ),
              pw.Text(
                '₹${sale.total.toStringAsFixed(2)}',
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 16),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildTableCell(
    String text, {
    bool isHeader = false,
    pw.Alignment alignment = pw.Alignment.centerLeft,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(5),
      alignment: alignment,
      child: pw.Text(
        text,
        style: isHeader
            ? pw.TextStyle(fontWeight: pw.FontWeight.bold)
            : null,
      ),
    );
  }

  static pw.Widget _buildReportHeader(Shop shop, DateTime startDate, DateTime endDate) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        pw.Text(
          shop.name,
          style: pw.TextStyle(
            fontSize: 20,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.Text('Sales Report'),
        pw.Text(
          '${DateFormat('dd/MM/yyyy').format(startDate)} - ${DateFormat('dd/MM/yyyy').format(endDate)}',
        ),
        pw.SizedBox(height: 10),
      ],
    );
  }

  static pw.Widget _buildSummarySection(
    int totalSales,
    double totalRevenue,
    int totalItems,
    DateTime startDate,
    DateTime endDate,
  ) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(15),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        borderRadius: pw.BorderRadius.circular(5),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Summary',
            style: pw.TextStyle(
              fontSize: 16,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 10),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('Total Bills:'),
              pw.Text(totalSales.toString()),
            ],
          ),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('Total Items Sold:'),
              pw.Text(totalItems.toString()),
            ],
          ),
          pw.Divider(),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'Total Revenue:',
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              ),
              pw.Text(
                '₹${totalRevenue.toStringAsFixed(2)}',
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildSalesDetailsTable(List<SaleRecord> sales) {
    final dateFormat = DateFormat('dd/MM/yyyy');
    final timeFormat = DateFormat('HH:mm');
    
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey300),
      children: [
        // Header row
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: PdfColors.grey200),
          children: [
            _buildTableCell('Date', isHeader: true),
            _buildTableCell('Time', isHeader: true),
            _buildTableCell('Customer', isHeader: true),
            _buildTableCell('Items', isHeader: true, alignment: pw.Alignment.center),
            _buildTableCell('Total', isHeader: true, alignment: pw.Alignment.centerRight),
          ],
        ),
        // Data rows
        ...sales.map((sale) => pw.TableRow(
          children: [
            _buildTableCell(dateFormat.format(sale.dateTime)),
            _buildTableCell(timeFormat.format(sale.dateTime)),
            _buildTableCell(sale.customerName ?? 'Walk-in'),
            _buildTableCell(
              sale.items.length.toString(),
              alignment: pw.Alignment.center,
            ),
            _buildTableCell(
              '₹${sale.total.toStringAsFixed(2)}',
              alignment: pw.Alignment.centerRight,
            ),
          ],
        )),
      ],
    );
  }

  /// Generate a product barcode sticker PDF (50mm x 25mm)
  /// Supports single or 2-column layout
  /// Uses 2-column layout within sticker: Left = Barcode + Number, Right = Name + MRP
  static Future<Either<Failure, List<int>>> generateProductStickerPdf({
    required Product product,
    int stickerWidth = 50,
    int stickerHeight = 25,
    String stickerLayoutTemplate = 'single',
  }) async {
    try {
      // Use built-in fonts for Unicode characters like ₹ (Rupee symbol)
      final pdfFont = _getRegularFont();
      
      final pdf = pw.Document(
        theme: pw.ThemeData.withFont(
          base: pdfFont,
        ),
      );
      
      // Sticker dimensions in mm
      final singleStickerFormat = PdfPageFormat(
        stickerWidth * PdfPageFormat.mm, 
        stickerHeight * PdfPageFormat.mm
      );
      
      // Helper function to build the sticker content (used for both single and two-column)
      pw.Widget buildStickerContent({bool isTwoColumnMode = false}) {
        return pw.Column(
          mainAxisAlignment: pw.MainAxisAlignment.center,
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            pw.BarcodeWidget(
              barcode: pw.Barcode.code128(),
              data: product.barcode,
              width: isTwoColumnMode ? 20 * PdfPageFormat.mm : 25 * PdfPageFormat.mm,
              height: isTwoColumnMode ? 8 * PdfPageFormat.mm : 10 * PdfPageFormat.mm,
              drawText: false,
            ),
            pw.SizedBox(height: 1 * PdfPageFormat.mm),
            pw.Text(
              product.barcode,
              style: const pw.TextStyle(fontSize: 8),
            ),
            pw.SizedBox(height: 2 * PdfPageFormat.mm),
            pw.Text(
              product.name,
              style: pw.TextStyle(
                fontSize: isTwoColumnMode ? 8 : 10, 
                fontWeight: pw.FontWeight.bold,
              ),
              maxLines: 1,
              overflow: pw.TextOverflow.clip,
            ),
            pw.SizedBox(height: 1 * PdfPageFormat.mm),
            pw.Text(
              'MRP: ₹${product.mrp.toStringAsFixed(2)}',
              style: pw.TextStyle(font: pdfFont, fontSize: isTwoColumnMode ? 8 : 10),
            ),
          ],
        );
      }
      
      if (stickerLayoutTemplate == 'two_column') {
        // Two-column layout: Two identical stickers side by side on a wider page
        final twoColumnFormat = PdfPageFormat(
          stickerWidth * 2 * PdfPageFormat.mm, 
          stickerHeight * PdfPageFormat.mm
        );
        
        pdf.addPage(
          pw.Page(
            pageFormat: twoColumnFormat,
            margin: const pw.EdgeInsets.all(1 * PdfPageFormat.mm),
            build: (context) => pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceEvenly,
              children: [
                // First column - identical sticker content
                pw.Expanded(
                  child: pw.Container(
                    alignment: pw.Alignment.center,
                    padding: const pw.EdgeInsets.all(2 * PdfPageFormat.mm),
                    child: buildStickerContent(isTwoColumnMode: true),
                  ),
                ),
                // Second column - identical sticker content
                pw.Expanded(
                  child: pw.Container(
                    alignment: pw.Alignment.center,
                    padding: const pw.EdgeInsets.all(2 * PdfPageFormat.mm),
                    child: buildStickerContent(isTwoColumnMode: true),
                  ),
                ),
              ],
            ),
          ),
        );
      } else {
        // Single layout: Standard single sticker per page
        pdf.addPage(
          pw.Page(
            pageFormat: singleStickerFormat,
            margin: const pw.EdgeInsets.all(1 * PdfPageFormat.mm),
            build: (context) => pw.Center(
              child: buildStickerContent(isTwoColumnMode: false),
            ),
          ),
        );
      }
      
      return Right(await pdf.save());
    } catch (e) {
      return Left(ExportFailure('Failed to generate product sticker PDF: $e'));
    }
  }

  /// Print product sticker directly
  static Future<Either<Failure, bool>> printProductSticker({
    required Product product,
    int stickerWidth = 50,
    int stickerHeight = 25,
    String stickerLayoutTemplate = 'single',
  }) async {
    try {
      final result = await generateProductStickerPdf(
        product: product,
        stickerWidth: stickerWidth,
        stickerHeight: stickerHeight,
        stickerLayoutTemplate: stickerLayoutTemplate,
      );
      
      return result.fold(
        (failure) => Left(failure),
        (bytes) async {
          await Printing.layoutPdf(
            onLayout: (format) async => Uint8List.fromList(bytes),
          );
          return const Right(true);
        },
      );
    } catch (e) {
      return Left(ExportFailure('Failed to print product sticker: $e'));
    }
  }

  /// Generate multiple product stickers in a single PDF
  static Future<Either<Failure, List<int>>> generateMultipleStickersPdf({
    required List<Product> products,
    Map<String, int>? quantities,
    int stickerWidth = 50,
    int stickerHeight = 25,
    String stickerLayoutTemplate = 'single',
  }) async {
    try {
      final pdfFont = _getRegularFont();
      
      final pdf = pw.Document(
        theme: pw.ThemeData.withFont(
          base: pdfFont,
        ),
      );
      
      // Sticker dimensions in mm
      final singleStickerFormat = PdfPageFormat(
        stickerWidth * PdfPageFormat.mm, 
        stickerHeight * PdfPageFormat.mm
      );
      
      // Generate list of all stickers to print
      final List<Product> stickersToPrint = [];
      
      for (final product in products) {
        final quantity = quantities?[product.id] ?? 1;
        for (int i = 0; i < quantity; i++) {
          stickersToPrint.add(product);
        }
      }
      
      if (stickerLayoutTemplate == 'two_column') {
        // Two-column layout: Pair up stickers and place them side by side
        final twoColumnFormat = PdfPageFormat(
          stickerWidth * 2 * PdfPageFormat.mm, 
          stickerHeight * PdfPageFormat.mm
        );
        
        // Create pages with pairs of stickers
        for (int i = 0; i < stickersToPrint.length; i += 2) {
          final product1 = stickersToPrint[i];
          final product2 = (i + 1 < stickersToPrint.length) ? stickersToPrint[i + 1] : null;
          
          pdf.addPage(
            pw.Page(
              pageFormat: twoColumnFormat,
              margin: const pw.EdgeInsets.all(1 * PdfPageFormat.mm),
              build: (context) {
                return pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceEvenly,
                  children: [
                    // First column
                    pw.Expanded(
                      child: pw.Container(
                        alignment: pw.Alignment.center,
                        padding: const pw.EdgeInsets.all(2 * PdfPageFormat.mm),
                        child: pw.Column(
                          mainAxisAlignment: pw.MainAxisAlignment.center,
                          crossAxisAlignment: pw.CrossAxisAlignment.center,
                          children: [
                            pw.BarcodeWidget(
                              barcode: pw.Barcode.code128(),
                              data: product1.barcode,
                              width: 20 * PdfPageFormat.mm,
                              height: 8 * PdfPageFormat.mm,
                              drawText: false,
                            ),
                            pw.SizedBox(height: 1 * PdfPageFormat.mm),
                            pw.Text(
                              product1.barcode,
                              style: const pw.TextStyle(fontSize: 8),
                            ),
                            pw.SizedBox(height: 2 * PdfPageFormat.mm),
                            pw.Text(
                              product1.name,
                              style: pw.TextStyle(
                                fontSize: 8, 
                                fontWeight: pw.FontWeight.bold,
                              ),
                              maxLines: 1,
                              overflow: pw.TextOverflow.clip,
                            ),
                            pw.SizedBox(height: 1 * PdfPageFormat.mm),
                            pw.Text(
                              'MRP: Rs.${product1.mrp.toStringAsFixed(2)}',
                              style: const pw.TextStyle(fontSize: 8),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Second column (or empty if odd number)
                    pw.Expanded(
                      child: pw.Container(
                        alignment: pw.Alignment.center,
                        padding: const pw.EdgeInsets.all(2 * PdfPageFormat.mm),
                        child: product2 != null
                            ? pw.Column(
                                mainAxisAlignment: pw.MainAxisAlignment.center,
                                crossAxisAlignment: pw.CrossAxisAlignment.center,
                                children: [
                                  pw.BarcodeWidget(
                                    barcode: pw.Barcode.code128(),
                                    data: product2.barcode,
                                    width: 20 * PdfPageFormat.mm,
                                    height: 8 * PdfPageFormat.mm,
                                    drawText: false,
                                  ),
                                  pw.SizedBox(height: 1 * PdfPageFormat.mm),
                                  pw.Text(
                                    product2.barcode,
                                    style: const pw.TextStyle(fontSize: 8),
                                  ),
                                  pw.SizedBox(height: 2 * PdfPageFormat.mm),
                                  pw.Text(
                                    product2.name,
                                    style: pw.TextStyle(
                                      fontSize: 8, 
                                      fontWeight: pw.FontWeight.bold,
                                    ),
                                    maxLines: 1,
                                    overflow: pw.TextOverflow.clip,
                                  ),
                                  pw.SizedBox(height: 1 * PdfPageFormat.mm),
                                  pw.Text(
                                    'MRP: Rs.${product2.mrp.toStringAsFixed(2)}',
                                    style: const pw.TextStyle(fontSize: 8),
                                  ),
                                ],
                              )
                            : pw.SizedBox(),
                      ),
                    ),
                  ],
                );
              },
            ),
          );
        }
      } else {
        // Single layout: One sticker per page
        for (final product in stickersToPrint) {
          pdf.addPage(
            pw.Page(
              pageFormat: singleStickerFormat,
              margin: const pw.EdgeInsets.all(1 * PdfPageFormat.mm),
              build: (context) => pw.Center(
                child: pw.Column(
                  mainAxisAlignment: pw.MainAxisAlignment.center,
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.BarcodeWidget(
                      barcode: pw.Barcode.code128(),
                      data: product.barcode,
                      width: 25 * PdfPageFormat.mm,
                      height: 10 * PdfPageFormat.mm,
                      drawText: false,
                    ),
                    pw.SizedBox(height: 1 * PdfPageFormat.mm),
                    pw.Text(
                      product.barcode,
                      style: const pw.TextStyle(fontSize: 8),
                    ),
                    pw.SizedBox(height: 2 * PdfPageFormat.mm),
                    pw.Text(
                      product.name,
                      style: pw.TextStyle(
                        fontSize: 10, 
                        fontWeight: pw.FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: pw.TextOverflow.clip,
                    ),
                    pw.SizedBox(height: 1 * PdfPageFormat.mm),
                    pw.Text(
                      'MRP: Rs.${product.mrp.toStringAsFixed(2)}',
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
      }
      
      return Right(await pdf.save());
    } catch (e) {
      return Left(ExportFailure('Failed to generate stickers PDF: $e'));
    }
  }

  /// Data class for thermal receipt items
  /// Can be created from CartItem or SaleItem
  static List<ReceiptItem> _convertToReceiptItems(List<dynamic> items) {
    return items.map((item) {
      // Handle CartItem
      if (item is CartItem) {
        return ReceiptItem(
          productName: item.product.name,
          quantity: item.quantity.toInt(),
          price: item.getUnitPrice(BillingMode.retail),
          total: item.getTotal(BillingMode.retail),
          unit: item.product.unit,
        );
      }
      // Handle SaleItem
      return ReceiptItem(
        productName: item.productName,
        quantity: item.quantity,
        price: item.price,
        total: item.total,
        unit: item.unit,
      );
    }).toList();
  }

  /// Generate a thermal receipt PDF following the exact blueprint layout
  /// Uses PdfPageFormat.roll80 (58mm thermal paper)
  /// 
  /// Parameters:
  /// - [items]: List of cart items or sale items
  /// - [invoiceNumber]: Invoice number string
  /// - [dateTime]: Date and time of the sale
  /// - [customerName]: Customer name (can be null for walk-in)
  /// - [previousBalance]: Previous outstanding balance from customer ledger
  /// - [currentBillTotal]: Current bill total amount
  /// - [shop]: Shop entity with business details
  /// - [billingMode]: Billing mode for price calculation (default: retail)
  static Future<Uint8List> generateThermalReceipt({
    required List<dynamic> items,
    required String invoiceNumber,
    required DateTime dateTime,
    String? customerName,
    double previousBalance = 0.00,
    required double currentBillTotal,
    required Shop shop,
    BillingMode billingMode = BillingMode.retail,
  }) async {
    final pdf = pw.Document();
    
    // Convert items to ReceiptItem format
    final receiptItems = _convertToReceiptItems(items);
    
    // Calculate totals
    final totalItems = receiptItems.fold<int>(
      0, 
      (sum, item) => sum + item.quantity
    );
    final currentBalance = currentBillTotal + previousBalance;
    
    // Format date and time
    final dateStr = DateFormat('dd/MM/yyyy').format(dateTime);
    final timeStr = DateFormat('hh:mm a').format(dateTime);
    
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.roll80,
        margin: const pw.EdgeInsets.all(2 * PdfPageFormat.mm),
        build: (context) => [
          // ========== 1. HEADER SECTION (CENTERED) ==========
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              // Shop Name (Bold, larger font)
              pw.Text(
                shop.name,
                style: pw.TextStyle(
                  fontSize: 14,
                  fontWeight: pw.FontWeight.bold,
                ),
                textAlign: pw.TextAlign.center,
              ),
              pw.SizedBox(height: 2),
              // Address lines
              if (shop.addressLine1 != null && shop.addressLine1!.isNotEmpty)
                pw.Text(
                  shop.addressLine1!,
                  style: const pw.TextStyle(fontSize: 7),
                  textAlign: pw.TextAlign.center,
                ),
              if (shop.addressLine2 != null && shop.addressLine2!.isNotEmpty)
                pw.Text(
                  shop.addressLine2!,
                  style: const pw.TextStyle(fontSize: 7),
                  textAlign: pw.TextAlign.center,
                ),
              pw.SizedBox(height: 2),
              // Phone No
              if (shop.phoneNumber != null && shop.phoneNumber!.isNotEmpty)
                pw.Text(
                  'Ph: ${shop.phoneNumber}',
                  style: const pw.TextStyle(fontSize: 7),
                  textAlign: pw.TextAlign.center,
                ),
              // Email (if available in shop)
              // Note: Shop entity doesn't have email field, but we can add it later
              // if (shop.email != null && shop.email!.isNotEmpty)
              //   pw.Text('Email: ${shop.email}', style: const pw.TextStyle(fontSize: 7)),
              // GSTIN (if available - can be added to shop entity)
              // if (shop.gstin != null && shop.gstin!.isNotEmpty)
              //   pw.Text('GSTIN: ${shop.gstin}', style: const pw.TextStyle(fontSize: 7)),
            ],
          ),
          
          // Dashed line separator after header
          pw.Divider(borderStyle: pw.BorderStyle.dashed, thickness: 0.5),
          pw.SizedBox(height: 3),
          
          // ========== 2. META DATA SECTION ==========
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              // Centered Title: "Bill of Supply"
              pw.Text(
                'Bill of Supply',
                style: pw.TextStyle(
                  fontSize: 10,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 3),
              
              // Customer Name (Left aligned, bold)
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  // Left side: Customer Name
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'Customer:',
                          style: const pw.TextStyle(fontSize: 6),
                        ),
                        pw.Text(
                          customerName ?? 'Walk-in Customer',
                          style: pw.TextStyle(
                            fontSize: 8,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Right side: Date, Time, Invoice No
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(
                        'Date: $dateStr',
                        style: const pw.TextStyle(fontSize: 7),
                      ),
                      pw.Text(
                        'Time: $timeStr',
                        style: const pw.TextStyle(fontSize: 7),
                      ),
                      pw.Text(
                        'Invoice No: $invoiceNumber',
                        style: const pw.TextStyle(fontSize: 7),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          
          // Dashed line separator
          pw.Divider(borderStyle: pw.BorderStyle.dashed, thickness: 0.5),
          pw.SizedBox(height: 3),
          
          // ========== 3. ITEMIZED TABLE ==========
          _buildReceiptItemsTable(receiptItems),
          
          // Dashed line separator below table
          pw.Divider(borderStyle: pw.BorderStyle.dashed, thickness: 0.5),
          pw.SizedBox(height: 3),
          
          // ========== 4. TOTALS & LEDGER SECTION ==========
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              // Total items count under Qty column
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Total Items:',
                      style: const pw.TextStyle(fontSize: 7),
                    ),
                    pw.Text(
                      '$totalItems',
                      style: pw.TextStyle(
                        fontSize: 9,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              // Grand Total under Amount column
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    'Grand Total:',
                    style: const pw.TextStyle(fontSize: 7),
                  ),
                  pw.Text(
                    '₹${currentBillTotal.toStringAsFixed(2)}',
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 5),
          
          // Right-aligned ledger block
          pw.Container(
            alignment: pw.Alignment.centerRight,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Row(
                  mainAxisSize: pw.MainAxisSize.min,
                  children: [
                    pw.Text(
                      'Total          : ',
                      style: const pw.TextStyle(fontSize: 8),
                    ),
                    pw.Text(
                      '₹${currentBillTotal.toStringAsFixed(2)}',
                      style: pw.TextStyle(
                        fontSize: 8,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 2),
                pw.Row(
                  mainAxisSize: pw.MainAxisSize.min,
                  children: [
                    pw.Text(
                      'Previous Bal.  : ',
                      style: const pw.TextStyle(fontSize: 8),
                    ),
                    pw.Text(
                      '₹${previousBalance.toStringAsFixed(2)}',
                      style: pw.TextStyle(
                        fontSize: 8,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 2),
                pw.Row(
                  mainAxisSize: pw.MainAxisSize.min,
                  children: [
                    pw.Text(
                      'Current Bal.   : ',
                      style: pw.TextStyle(
                        fontSize: 9,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      '₹${currentBalance.toStringAsFixed(2)}',
                      style: pw.TextStyle(
                        fontSize: 9,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          // Dashed line separator
          pw.Divider(borderStyle: pw.BorderStyle.dashed, thickness: 0.5),
          pw.SizedBox(height: 3),
          
          // ========== 5. FOOTER ==========
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'Terms & Conditions',
                style: pw.TextStyle(
                  fontSize: 7,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                'We are under composition we are not able to collect GST',
                style: const pw.TextStyle(fontSize: 6),
              ),
              pw.SizedBox(height: 3),
              // Thank you message
              pw.Center(
                child: pw.Text(
                  'Thank you for visiting!',
                  style: const pw.TextStyle(fontSize: 7),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    
    return pdf.save();
  }

  /// Build the items table for thermal receipt
  /// Columns: #, Name, Qty, Price, Amount
  static pw.Widget _buildReceiptItemsTable(List<ReceiptItem> items) {
    return pw.Table(
      columnWidths: {
        0: const pw.FlexColumnWidth(0.5), // # (Sl.no)
        1: const pw.FlexColumnWidth(2.0), // Name
        2: const pw.FlexColumnWidth(1.0), // Qty (with unit)
        3: const pw.FlexColumnWidth(0.9), // Price
        4: const pw.FlexColumnWidth(1.1), // Amount
      },
      children: [
        // Header row
        pw.TableRow(
          children: [
            _buildReceiptCell('#', isHeader: true, alignment: pw.Alignment.center),
            _buildReceiptCell('Name', isHeader: true),
            _buildReceiptCell('Qty', isHeader: true, alignment: pw.Alignment.center),
            _buildReceiptCell('Price', isHeader: true, alignment: pw.Alignment.centerRight),
            _buildReceiptCell('Amount', isHeader: true, alignment: pw.Alignment.centerRight),
          ],
        ),
        // Dashed line below header
        pw.TableRow(
          decoration: const pw.BoxDecoration(
            border: pw.Border(
              bottom: pw.BorderSide(
                width: 0.3,
                style: pw.BorderStyle.dashed,
              ),
            ),
          ),
          children: [
            pw.SizedBox(height: 2),
            pw.SizedBox(height: 2),
            pw.SizedBox(height: 2),
            pw.SizedBox(height: 2),
            pw.SizedBox(height: 2),
          ],
        ),
        // Data rows
        ...items.asMap().entries.map((entry) {
          final index = entry.key;
          final item = entry.value;
          return pw.TableRow(
            children: [
              // Sl.no column
              _buildReceiptCell(
                '${index + 1}',
                alignment: pw.Alignment.center,
              ),
              // Item name
              _buildReceiptCell(_truncateForThermal(item.productName, 12)),
              // Qty with unit appended
              _buildReceiptCell(
                item.unit != null && item.unit!.isNotEmpty
                    ? '${item.quantity} ${item.unit}'
                    : item.quantity.toString(),
                alignment: pw.Alignment.center,
              ),
              // Price
              _buildReceiptCell(
                '₹${item.price.toStringAsFixed(0)}',
                alignment: pw.Alignment.centerRight,
              ),
              // Amount (Total)
              _buildReceiptCell(
                '₹${item.total.toStringAsFixed(0)}',
                alignment: pw.Alignment.centerRight,
              ),
            ],
          );
        }),
      ],
    );
  }

  /// Thermal cell widget with compact padding for receipt
  static pw.Widget _buildReceiptCell(
    String text, {
    bool isHeader = false,
    pw.Alignment alignment = pw.Alignment.centerLeft,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(vertical: 1, horizontal: 2),
      alignment: alignment,
      child: pw.Text(
        text,
        style: isHeader
            ? pw.TextStyle(fontSize: 7, fontWeight: pw.FontWeight.bold)
            : const pw.TextStyle(fontSize: 6),
      ),
    );
  }
}

/// Data class for receipt items
class ReceiptItem {
  final String productName;
  final int quantity;
  final double price;
  final double total;
  final String? unit;

  const ReceiptItem({
    required this.productName,
    required this.quantity,
    required this.price,
    required this.total,
    this.unit,
  });
}

/// Generate A4 Purchase Order PDF for supplier orders
Future<Uint8List> generateSupplierOrderPdf({
  required List<SupplierOrderItem> items,
  required String orderId,
}) async {
  // Use built-in fonts for Unicode characters like ₹ (Rupee symbol)
  final pdfFont = _getRegularFont();
  final pdfBoldFont = _getBoldFont();
  
  final pdf = pw.Document(
    theme: pw.ThemeData.withFont(
      base: pdfFont,
      bold: pdfBoldFont,
    ),
  );
  
  // Get shop info from Hive
  final shopBox = HiveDatabase.shopBox;
  final shop = shopBox.isNotEmpty ? shopBox.values.first : null;
  final shopName = shop?.name ?? 'Quick Bill POS';
  
  // Format date and time
  final now = DateTime.now();
  final dateFormat = DateFormat('dd/MM/yyyy');
  final timeFormat = DateFormat('HH:mm');
  
  pdf.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      build: (context) => [
        // Header Section
        _buildSupplierOrderHeader(shopName, orderId, now, dateFormat, timeFormat),
        pw.SizedBox(height: 20),
        // Solid divider line
        pw.Divider(thickness: 2, color: PdfColors.black),
        pw.SizedBox(height: 20),
        // Itemized Data Table
        _buildSupplierOrderTable(items),
        pw.SizedBox(height: 20),
        // Footer Section
        _buildSupplierOrderFooter(items),
        pw.SizedBox(height: 30),
        // Generated by footer
        pw.Center(
          child: pw.Text(
            'Generated by Quick Bill POS',
            style: pw.TextStyle(
              fontSize: 10,
              fontStyle: pw.FontStyle.italic,
              color: PdfColors.grey600,
            ),
          ),
        ),
      ],
    ),
  );
  
  return await pdf.save();
}

/// Build supplier order header
pw.Widget _buildSupplierOrderHeader(
  String shopName,
  String orderId,
  DateTime now,
  DateFormat dateFormat,
  DateFormat timeFormat,
) {
  return pw.Row(
    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      // Left side: Shop name and PURCHASE ORDER title
      pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            shopName,
            style: pw.TextStyle(
              fontSize: 24,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 5),
          pw.Text(
            'PURCHASE ORDER',
            style: pw.TextStyle(
              fontSize: 18,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.blue800,
            ),
          ),
        ],
      ),
      // Right side: Date, Time, and Order ID
      pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: [
          pw.Text(
            'Date: ${dateFormat.format(now)}',
            style: const pw.TextStyle(fontSize: 12),
          ),
          pw.Text(
            'Time: ${timeFormat.format(now)}',
            style: const pw.TextStyle(fontSize: 12),
          ),
          pw.SizedBox(height: 5),
          pw.Text(
            'PO-$orderId',
            style: pw.TextStyle(
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ],
      ),
    ],
  );
}

/// Build supplier order table with items
pw.Widget _buildSupplierOrderTable(List<SupplierOrderItem> items) {
  return pw.Table(
    border: pw.TableBorder.all(color: PdfColors.black, width: 1),
    columnWidths: {
      0: const pw.FlexColumnWidth(0.5),  // #
      1: const pw.FlexColumnWidth(2.5),  // Product Name
      2: const pw.FlexColumnWidth(1.2),  // Current Stock
      3: const pw.FlexColumnWidth(1.2),  // Required Qty
      4: const pw.FlexColumnWidth(1.5),  // Supplied Qty (Blank)
    },
    children: [
      // Header row
      pw.TableRow(
        decoration: const pw.BoxDecoration(color: PdfColors.grey200),
        children: [
          _buildSupplierOrderCell('#', isHeader: true, alignment: pw.Alignment.center),
          _buildSupplierOrderCell('Product Name', isHeader: true),
          _buildSupplierOrderCell('Current Stock', isHeader: true, alignment: pw.Alignment.center),
          _buildSupplierOrderCell('Required Qty', isHeader: true, alignment: pw.Alignment.center),
          _buildSupplierOrderCell('Supplied Qty', isHeader: true, alignment: pw.Alignment.center),
        ],
      ),
      // Data rows
      ...items.asMap().entries.map((entry) {
        final index = entry.key;
        final item = entry.value;
        return pw.TableRow(
          children: [
            // # column
            _buildSupplierOrderCell(
              '${index + 1}',
              alignment: pw.Alignment.center,
            ),
            // Product Name
            _buildSupplierOrderCell(item.productName),
            // Current Stock
            _buildSupplierOrderCell(
              item.currentStock.toStringAsFixed(0),
              alignment: pw.Alignment.center,
            ),
            // Required Qty
            _buildSupplierOrderCell(
              '${item.requiredQty.toStringAsFixed(0)} ${item.unit}',
              alignment: pw.Alignment.center,
            ),
            // Supplied Qty - Empty box for manual entry
            pw.Container(
              padding: const pw.EdgeInsets.all(8),
              alignment: pw.Alignment.center,
              child: pw.Container(
                width: 60,
                height: 20,
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey400, width: 1),
                ),
              ),
            ),
          ],
        );
      }),
    ],
  );
}

/// Build supplier order cell
pw.Widget _buildSupplierOrderCell(
  String text, {
  bool isHeader = false,
  pw.Alignment alignment = pw.Alignment.centerLeft,
}) {
  return pw.Container(
    padding: const pw.EdgeInsets.all(8),
    alignment: alignment,
    child: pw.Text(
      text,
      style: isHeader
          ? pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)
          : const pw.TextStyle(fontSize: 10),
    ),
  );
}

/// Build supplier order footer
pw.Widget _buildSupplierOrderFooter(List<SupplierOrderItem> items) {
  return pw.Container(
    alignment: pw.Alignment.centerLeft,
    child: pw.Text(
      'Total Items: ${items.length}',
      style: pw.TextStyle(
        fontSize: 12,
        fontWeight: pw.FontWeight.bold,
      ),
    ),
  );
}
