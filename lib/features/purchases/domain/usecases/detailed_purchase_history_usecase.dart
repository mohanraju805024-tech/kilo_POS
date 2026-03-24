import 'package:fpdart/fpdart.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/purchase_record.dart';
import '../entities/product_history_item.dart';
import '../repositories/purchase_repository.dart';

/// Parameters for searching detailed purchase history
class SearchPurchaseParams {
  final String query;

  const SearchPurchaseParams({required this.query});
}

/// Result type for detailed purchase search
/// Can be either a single PurchaseRecord (invoice found) 
/// or a list of ProductHistoryItem (product history found)
class DetailedPurchaseSearchResult {
  final PurchaseRecord? invoice;
  final List<ProductHistoryItem> productHistory;
  final bool isInvoiceSearch;

  const DetailedPurchaseSearchResult({
    this.invoice,
    this.productHistory = const [],
    required this.isInvoiceSearch,
  });

  bool get isInvoiceFound => invoice != null;
  bool get isProductFound => productHistory.isNotEmpty;
}

/// Use case for searching detailed purchase history
/// Supports both invoice number search and product search
class DetailedPurchaseHistoryUseCase
    implements UseCase<DetailedPurchaseSearchResult, SearchPurchaseParams> {
  final PurchaseRepository repository;

  DetailedPurchaseHistoryUseCase(this.repository);

  @override
  Future<Either<Failure, DetailedPurchaseSearchResult>> call(
      SearchPurchaseParams params) async {
    try {
      final query = params.query.trim();
      
      if (query.isEmpty) {
        return const Left(CacheFailure('Please enter a search query'));
      }

      // Get all purchases
      final purchasesResult = await repository.getPurchases();
      
      return purchasesResult.fold(
        (failure) => Left(failure),
        (purchases) {
          // First, try to find by exact invoice number match
          final invoiceMatch = purchases.where(
            (p) => p.id.toLowerCase() == query.toLowerCase()
          ).toList();

          if (invoiceMatch.isNotEmpty) {
            // Invoice found - return the first match
            return Right(DetailedPurchaseSearchResult(
              invoice: invoiceMatch.first,
              isInvoiceSearch: true,
            ));
          }

          // If not an invoice search, try to find product by name or barcode
          final productHistory = <ProductHistoryItem>[];

          for (final purchase in purchases) {
            for (final item in purchase.items) {
              // Check if product name or barcode matches the query
              if (item.productName.toLowerCase().contains(query.toLowerCase()) ||
                  item.barcode.toLowerCase() == query.toLowerCase()) {
                productHistory.add(ProductHistoryItem(
                  invoiceNumber: purchase.id,
                  date: purchase.createdAt,
                  supplierName: purchase.supplierName,
                  quantityPurchased: item.quantity,
                  purchasePrice: item.purchasePrice,
                ));
              }
            }
          }

          // Sort by date descending (newest first)
          productHistory.sort((a, b) => b.date.compareTo(a.date));

          return Right(DetailedPurchaseSearchResult(
            invoice: null,
            productHistory: productHistory,
            isInvoiceSearch: false,
          ));
        },
      );
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }
}
