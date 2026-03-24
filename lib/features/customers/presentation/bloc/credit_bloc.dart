import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import '../../domain/entities/customer.dart';
import '../../domain/entities/credit_transaction.dart';
import '../../domain/usecases/credit_usecases.dart';
import '../../domain/usecases/customer_usecases.dart';
import '../../../../core/usecase/usecase.dart';

part 'credit_event.dart';
part 'credit_state.dart';

class CreditBloc extends Bloc<CreditEvent, CreditState> {
  final GetCustomersWithCredit getCustomersWithCredit;
  final GetCreditTransactions getCreditTransactions;
  final ProcessCreditSale processCreditSale;
  final RecordCreditPayment recordCreditPayment;
  final RecordCreditBill recordCreditBill;
  final GetCustomerById getCustomerById;
  final UpdateCustomerUseCase updateCustomerUseCase;

  // Keep track of currently selected customer
  String? _selectedCustomerId;

  CreditBloc({
    required this.getCustomersWithCredit,
    required this.getCreditTransactions,
    required this.processCreditSale,
    required this.recordCreditPayment,
    required this.recordCreditBill,
    required this.getCustomerById,
    required this.updateCustomerUseCase,
  }) : super(CreditInitial()) {
    on<LoadCustomersWithCreditEvent>(_onLoadCustomersWithCredit);
    on<LoadCustomerTransactionsEvent>(_onLoadCustomerTransactions);
    on<ProcessCreditSaleEvent>(_onProcessCreditSale);
    on<RecordPaymentEvent>(_onRecordPayment);
    on<RecordBillEvent>(_onRecordBill);
    on<SelectCustomerEvent>(_onSelectCustomer);
    on<UpdateDueReminderDateEvent>(_onUpdateDueReminderDate);
  }

  Future<void> _onLoadCustomersWithCredit(
    LoadCustomersWithCreditEvent event,
    Emitter<CreditState> emit,
  ) async {
    emit(CreditLoading());
    final result = await getCustomersWithCredit(NoParams());
    result.fold(
      (failure) => emit(CreditError(failure.message)),
      (customers) => emit(CreditCustomersLoaded(customers)),
    );
  }

  Future<void> _onLoadCustomerTransactions(
    LoadCustomerTransactionsEvent event,
    Emitter<CreditState> emit,
  ) async {
    emit(CreditTransactionsLoading());
    _selectedCustomerId = event.customerId;

    // Get customer details
    final customerResult = await getCustomerById(event.customerId);
    await customerResult.fold(
      (failure) async => emit(CreditError(failure.message)),
      (customer) async {
        // Get transactions
        final transactionsResult = await getCreditTransactions(event.customerId);
        transactionsResult.fold(
          (failure) => emit(CreditError(failure.message)),
          (transactions) => emit(CreditTransactionsLoaded(
            customer: customer,
            transactions: transactions,
          )),
        );
      },
    );
  }

  Future<void> _onProcessCreditSale(
    ProcessCreditSaleEvent event,
    Emitter<CreditState> emit,
  ) async {
    emit(CreditProcessing());
    final result = await processCreditSale(CreditSaleParams(
      customerId: event.customerId,
      amount: event.amount,
      description: event.description,
      relatedSaleId: event.relatedSaleId,
    ));

    await result.fold(
      (failure) async => emit(CreditError(failure.message)),
      (_) async {
        // Reload customer and transactions
        if (_selectedCustomerId != null) {
          add(LoadCustomerTransactionsEvent(_selectedCustomerId!));
        } else {
          add(LoadCustomersWithCreditEvent());
        }
      },
    );
  }

  Future<void> _onRecordPayment(
    RecordPaymentEvent event,
    Emitter<CreditState> emit,
  ) async {
    emit(CreditProcessing());
    final result = await recordCreditPayment(PaymentParams(
      customerId: event.customerId,
      amount: event.amount,
      description: event.description,
    ));

    await result.fold(
      (failure) async => emit(CreditError(failure.message)),
      (_) async {
        // Reload customer and transactions
        if (_selectedCustomerId != null) {
          add(LoadCustomerTransactionsEvent(_selectedCustomerId!));
        } else {
          add(LoadCustomersWithCreditEvent());
        }
      },
    );
  }

  Future<void> _onRecordBill(
    RecordBillEvent event,
    Emitter<CreditState> emit,
  ) async {
    emit(CreditProcessing());
    final result = await recordCreditBill(BillParams(
      customerId: event.customerId,
      amount: event.amount,
      description: event.description,
    ));

    await result.fold(
      (failure) async => emit(CreditError(failure.message)),
      (_) async {
        // Reload customer and transactions
        if (_selectedCustomerId != null) {
          add(LoadCustomerTransactionsEvent(_selectedCustomerId!));
        } else {
          add(LoadCustomersWithCreditEvent());
        }
      },
    );
  }

  Future<void> _onSelectCustomer(
    SelectCustomerEvent event,
    Emitter<CreditState> emit,
  ) async {
    add(LoadCustomerTransactionsEvent(event.customerId));
  }

  Future<void> _onUpdateDueReminderDate(
    UpdateDueReminderDateEvent event,
    Emitter<CreditState> emit,
  ) async {
    emit(CreditProcessing());
    
    // Get current customer
    final customerResult = await getCustomerById(event.customerId);
    
    await customerResult.fold(
      (failure) async => emit(CreditError(failure.message)),
      (customer) async {
        // Update with new due reminder date
        final updatedCustomer = customer.copyWith(
          dueReminderDate: event.dueReminderDate,
        );
        
        final result = await updateCustomerUseCase(updatedCustomer);
        
        await result.fold(
          (failure) async => emit(CreditError(failure.message)),
          (_) async {
            // Reload customer and transactions
            add(LoadCustomerTransactionsEvent(event.customerId));
          },
        );
      },
    );
  }
}
