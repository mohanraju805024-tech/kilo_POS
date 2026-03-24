import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../product/domain/usecases/product_usecases.dart';
import 'inventory_alert_state.dart';

class InventoryAlertCubit extends Cubit<InventoryAlertState> {
  final GetLowStockProductsUseCase getLowStockProductsUseCase;

  InventoryAlertCubit({
    required this.getLowStockProductsUseCase,
  }) : super(InventoryAlertInitial());

  Future<void> loadLowStockProducts() async {
    emit(InventoryAlertLoading());

    final result = await getLowStockProductsUseCase(NoParams());

    result.fold(
      (failure) => emit(InventoryAlertError(failure.message)),
      (products) => emit(InventoryAlertLoaded(products)),
    );
  }
}
