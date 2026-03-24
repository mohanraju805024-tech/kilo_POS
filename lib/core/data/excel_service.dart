import 'dart:io';
import 'package:excel/excel.dart';
import 'package:fpdart/fpdart.dart';
import '../error/failure.dart';
import '../utils/file_utils.dart';

class ExcelService {
  /// Export products to Excel file
  static Future<Either<Failure, File>> exportProducts(
    List<Map<String, dynamic>> products,
    String fileName,
  ) async {
    try {
      final excel = Excel.createExcel();
      
      // Create Products sheet
      final sheet = excel['Products'];
      
      // Add header row
      sheet.appendRow([
        TextCellValue('name'),
        TextCellValue('barcode'),
        TextCellValue('price'),
        TextCellValue('ws'),
        TextCellValue('mrp'),
        TextCellValue('stock'),
        TextCellValue('batchNo'),
      ]);
      
      // Add data rows
      for (final product in products) {
        sheet.appendRow([
          TextCellValue(product['name']?.toString() ?? ''),
          TextCellValue(product['barcode']?.toString() ?? ''),
          TextCellValue(product['price']?.toString() ?? '0'),
          TextCellValue(product['ws']?.toString() ?? '0'),
          TextCellValue(product['mrp']?.toString() ?? '0'),
          TextCellValue(product['stock']?.toString() ?? '0'),
          TextCellValue(product['batchNo']?.toString() ?? '1'),
        ]);
      }
      
      // Encode to bytes
      final bytes = excel.encode();
      
      if (bytes == null) {
        return const Left(ExportFailure('Failed to encode Excel file'));
      }
      
      // Save to file in exports folder (billing_app)
      return FileUtils.saveBytesToFile(
        bytes,
        fileName,
        folderType: ExternalFolderType.exports,
      );
    } catch (e) {
      return Left(ExportFailure('Failed to export products: $e'));
    }
  }

  /// Export customers to Excel file
  static Future<Either<Failure, File>> exportCustomers(
    List<Map<String, dynamic>> customers,
    String fileName,
  ) async {
    try {
      final excel = Excel.createExcel();
      
      // Create Customers sheet
      final sheet = excel['Customers'];
      
      // Add header row
      sheet.appendRow([
        TextCellValue('name'),
        TextCellValue('phone'),
        TextCellValue('email'),
        TextCellValue('address'),
        TextCellValue('creditBalance'),
      ]);
      
      // Add data rows
      for (final customer in customers) {
        sheet.appendRow([
          TextCellValue(customer['name']?.toString() ?? ''),
          TextCellValue(customer['phone']?.toString() ?? ''),
          TextCellValue(customer['email']?.toString() ?? ''),
          TextCellValue(customer['address']?.toString() ?? ''),
          TextCellValue(customer['creditBalance']?.toString() ?? '0'),
        ]);
      }
      
      // Encode to bytes
      final bytes = excel.encode();
      
      if (bytes == null) {
        return const Left(ExportFailure('Failed to encode Excel file'));
      }
      
      // Save to file in exports folder (billing_app)
      return FileUtils.saveBytesToFile(
        bytes,
        fileName,
        folderType: ExternalFolderType.exports,
      );
    } catch (e) {
      return Left(ExportFailure('Failed to export customers: $e'));
    }
  }

  /// Generate sample product Excel file
  static Future<Either<Failure, File>> generateSampleProductExcel() async {
    try {
      final excel = Excel.createExcel();
      
      // Delete default Sheet1 if it exists to avoid confusion
      excel.delete('Sheet1');
      
      // Create Products sheet
      final sheet = excel['Products'];
      
      // Add header row - using user-friendly column names that match expected import format
      // Column order: Product Name | Barcode | MRP | Purchase Price | Quantity | Unit | Category
      final headerRow = [
        TextCellValue('Product Name'),
        TextCellValue('Barcode'),
        TextCellValue('MRP'),
        TextCellValue('Purchase Price'),
        TextCellValue('Quantity'),
        TextCellValue('Unit'),
        TextCellValue('Category'),
      ];
      sheet.appendRow(headerRow);
      
      // Add sample data row with realistic example
      final sampleRow = [
        TextCellValue('Example Product'),
        TextCellValue('1234567890123'),
        TextCellValue('150.00'),
        TextCellValue('100.00'),
        TextCellValue('10'),
        TextCellValue('pcs'),
        TextCellValue('General'),
      ];
      sheet.appendRow(sampleRow);
      
      // Add another example row to show multiple products
      final sampleRow2 = [
        TextCellValue('Another Product'),
        TextCellValue('9876543210987'),
        TextCellValue('250.00'),
        TextCellValue('180.00'),
        TextCellValue('5'),
        TextCellValue('kg'),
        TextCellValue('Food Items'),
      ];
      sheet.appendRow(sampleRow2);
      
      // Encode to bytes
      final bytes = excel.encode();
      
      if (bytes == null) {
        return const Left(ExportFailure('Failed to encode Excel file'));
      }
      
      // Save to file in sample formats folder
      return FileUtils.saveBytesToFile(
        bytes,
        'sample_products_format.xlsx',
        folderType: ExternalFolderType.sampleFormats,
      );
    } catch (e) {
      return Left(ExportFailure('Failed to generate sample Excel: $e'));
    }
  }

  /// Generate sample customer Excel file
  static Future<Either<Failure, File>> generateSampleCustomerExcel() async {
    try {
      final excel = Excel.createExcel();
      
      // Create Customers sheet
      final sheet = excel['Customers'];
      
      // Add header row
      sheet.appendRow([
        TextCellValue('name'),
        TextCellValue('phone'),
        TextCellValue('email'),
        TextCellValue('address'),
        TextCellValue('creditBalance'),
      ]);
      
      // Add sample data row
      sheet.appendRow([
        TextCellValue('John Doe'),
        TextCellValue('9876543210'),
        TextCellValue('john@example.com'),
        TextCellValue('123 Main Street, City'),
        TextCellValue('0'),
      ]);
      
      // Add additional empty rows
      sheet.appendRow([
        TextCellValue(''),
        TextCellValue(''),
        TextCellValue(''),
        TextCellValue(''),
        TextCellValue(''),
      ]);
      
      // Encode to bytes
      final bytes = excel.encode();
      
      if (bytes == null) {
        return const Left(ExportFailure('Failed to encode Excel file'));
      }
      
      // Save to file in sample formats folder
      return FileUtils.saveBytesToFile(
        bytes,
        'sample_customers_format.xlsx',
        folderType: ExternalFolderType.sampleFormats,
      );
    } catch (e) {
      return Left(ExportFailure('Failed to generate sample Excel: $e'));
    }
  }

  /// Import products from Excel file
  /// Handles both old format (lowercase keys) and new format (user-friendly headers)
  static Future<Either<Failure, List<Map<String, dynamic>>>> importProducts(
    String filePath,
  ) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) {
        return const Left(ImportFailure('File does not exist'));
      }
      
      final bytes = await file.readAsBytes();
      final excel = Excel.decodeBytes(bytes);
      
      final products = <Map<String, dynamic>>[];
      
      // Get the first sheet
      final sheet = excel.tables.keys.first;
      final rows = excel.tables[sheet]?.rows;
      
      if (rows == null || rows.isEmpty) {
        return const Left(ImportFailure('Excel file is empty'));
      }
      
      // Get header row to determine format
      final headerRow = rows.isNotEmpty ? rows[0] : [];
      final headers = headerRow.map((h) => _getCellValue(headerRow, headerRow.indexOf(h)).toLowerCase().trim()).toList();
      
      // Map column indices based on header names
      // Support both old format (name, barcode, price, ws, mrp, stock, batchNo)
      // and new format (Product Name, Barcode, MRP, Purchase Price, Quantity, Unit, Category)
      final columnMap = _buildColumnMap(headers);
      
      // Skip header row (first row) and process data rows
      for (var i = 1; i < rows.length; i++) {
        final row = rows[i];
        
        // Skip empty rows
        if (row.isEmpty || 
            (row.length == 1 && row[0] == null)) {
          continue;
        }
        
        try {
          // Extract values using column map
          final name = _getCellValueFromMap(row, columnMap, 'name', 'product name');
          final barcode = _getCellValueFromMap(row, columnMap, 'barcode', 'barcode');
          final mrpStr = _getCellValueFromMap(row, columnMap, 'mrp', 'mrp');
          final priceStr = _getCellValueFromMap(row, columnMap, 'price', 'purchase price');
          final quantityStr = _getCellValueFromMap(row, columnMap, 'stock', 'quantity');
          final unit = _getCellValueFromMap(row, columnMap, 'unit', 'unit');
          final category = _getCellValueFromMap(row, columnMap, 'category', 'category');
          
          // Skip rows without name
          if (name.isEmpty) {
            continue;
          }
          
          final product = <String, dynamic>{
            'name': name,
            'barcode': barcode.isNotEmpty ? barcode : _generateBarcode(),
            'mrp': double.tryParse(mrpStr) ?? 0.0,
            'price': double.tryParse(priceStr) ?? 0.0,
            'ws': double.tryParse(priceStr) ?? 0.0, // Use purchase price as wholesale
            'stock': int.tryParse(quantityStr) ?? 0,
            'unit': unit,
            'category': category,
            'batchNo': 1,
          };
          
          products.add(product);
        } catch (e) {
          // Skip malformed rows
          continue;
        }
      }
      
      if (products.isEmpty) {
        return const Left(ImportFailure('No valid products found in file. Please check the format.'));
      }
      
      return Right(products);
    } catch (e) {
      return Left(ImportFailure('Failed to import products: $e'));
    }
  }

  /// Build a map of column names to their indices
  static Map<String, int> _buildColumnMap(List<String> headers) {
    final map = <String, int>{};
    for (var i = 0; i < headers.length; i++) {
      final header = headers[i].toLowerCase().trim();
      map[header] = i;
    }
    return map;
  }

  /// Get cell value using column map with fallback keys
  static String _getCellValueFromMap(
    List<dynamic> row,
    Map<String, int> columnMap,
    String primaryKey, [
    String? fallbackKey1,
    String? fallbackKey2,
  ]) {
    // Try primary key first
    if (columnMap.containsKey(primaryKey)) {
      final index = columnMap[primaryKey]!;
      if (index < row.length) {
        return _getCellValue(row, index);
      }
    }
    
    // Try fallback keys
    final fallbackKeys = [fallbackKey1, fallbackKey2].where((k) => k != null).toList();
    for (final key in fallbackKeys) {
      if (columnMap.containsKey(key)) {
        final index = columnMap[key]!;
        if (index < row.length) {
          return _getCellValue(row, index);
        }
      }
    }
    
    return '';
  }

  /// Generate a random barcode if not provided
  static String _generateBarcode() {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final random = timestamp % 10000000000;
    return random.toString().padLeft(10, '0');
  }

  /// Import customers from Excel file
  static Future<Either<Failure, List<Map<String, dynamic>>>> importCustomers(
    String filePath,
  ) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) {
        return const Left(ImportFailure('File does not exist'));
      }
      
      final bytes = await file.readAsBytes();
      final excel = Excel.decodeBytes(bytes);
      
      final customers = <Map<String, dynamic>>[];
      
      // Get the first sheet
      final sheet = excel.tables.keys.first;
      final rows = excel.tables[sheet]?.rows;
      
      if (rows == null || rows.isEmpty) {
        return const Left(ImportFailure('Excel file is empty'));
      }
      
      // Skip header row (first row)
      for (var i = 1; i < rows.length; i++) {
        final row = rows[i];
        
        // Skip empty rows
        if (row.isEmpty || 
            (row[0] == null && row.length == 1)) {
          continue;
        }
        
        try {
          final customer = <String, dynamic>{
            'name': _getCellValue(row, 0),
            'phone': _getCellValue(row, 1),
            'email': _getCellValue(row, 2),
            'address': _getCellValue(row, 3),
            'creditBalance': double.tryParse(_getCellValue(row, 4)) ?? 0.0,
          };
          
          // Only add if name and phone are not empty
          if (customer['name'].toString().isNotEmpty && 
              customer['phone'].toString().isNotEmpty) {
            customers.add(customer);
          }
        } catch (e) {
          // Skip malformed rows
          continue;
        }
      }
      
      return Right(customers);
    } catch (e) {
      return Left(ImportFailure('Failed to import customers: $e'));
    }
  }

  /// Helper method to get cell value as string
  static String _getCellValue(List<dynamic> row, int index) {
    if (index >= row.length || row[index] == null) {
      return '';
    }
    
    final value = row[index];
    return value.toString();
  }
}
