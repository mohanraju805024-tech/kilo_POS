import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/customer.dart';
import '../../domain/usecases/customer_usecases.dart';
import 'customer_event.dart';
import 'customer_state.dart';

class CustomerBloc extends Bloc<CustomerEvent, CustomerState> {
  final GetCustomersUseCase getCustomersUseCase;
  final AddCustomerUseCase addCustomerUseCase;
  final UpdateCustomerUseCase updateCustomerUseCase;
  final DeleteCustomerUseCase deleteCustomerUseCase;

  CustomerBloc({
    required this.getCustomersUseCase,
    required this.addCustomerUseCase,
    required this.updateCustomerUseCase,
    required this.deleteCustomerUseCase,
  }) : super(CustomerInitial()) {
    on<LoadCustomersEvent>(_onLoadCustomers);
    on<AddCustomerEvent>(_onAddCustomer);
    on<UpdateCustomerEvent>(_onUpdateCustomer);
    on<DeleteCustomerEvent>(_onDeleteCustomer);
    on<SearchCustomersEvent>(_onSearchCustomers);
  }

  Future<void> _onLoadCustomers(
    LoadCustomersEvent event,
    Emitter<CustomerState> emit,
  ) async {
    emit(CustomerLoading());
    final result = await getCustomersUseCase(NoParams());
    result.fold(
      (failure) => emit(CustomerError(failure.message)),
      (customers) => emit(CustomerLoaded(customers: customers)),
    );
  }

  Future<void> _onAddCustomer(
    AddCustomerEvent event,
    Emitter<CustomerState> emit,
  ) async {
    final currentState = state;
    final customer = Customer(
      id: const Uuid().v4(),
      name: event.name,
      phone: event.phone,
      email: event.email,
      address: event.address,
    );

    final result = await addCustomerUseCase(customer);
    await result.fold(
      (failure) async => emit(CustomerError(failure.message)),
      (_) async {
        // Reload customers after adding
        final customersResult = await getCustomersUseCase(NoParams());
        customersResult.fold(
          (failure) => emit(CustomerError(failure.message)),
          (customers) {
            if (currentState is CustomerLoaded) {
              emit(CustomerLoaded(
                customers: customers,
                searchQuery: currentState.searchQuery,
                filteredCustomers: _filterCustomers(
                  customers,
                  currentState.searchQuery,
                ),
              ));
            } else {
              emit(CustomerLoaded(customers: customers));
            }
          },
        );
      },
    );
  }

  Future<void> _onUpdateCustomer(
    UpdateCustomerEvent event,
    Emitter<CustomerState> emit,
  ) async {
    final currentState = state;
    final customer = Customer(
      id: event.id,
      name: event.name,
      phone: event.phone,
      email: event.email,
      address: event.address,
      creditBalance: event.balance,
    );

    final result = await updateCustomerUseCase(customer);
    await result.fold(
      (failure) async => emit(CustomerError(failure.message)),
      (_) async {
        // Reload customers after updating
        final customersResult = await getCustomersUseCase(NoParams());
        customersResult.fold(
          (failure) => emit(CustomerError(failure.message)),
          (customers) {
            if (currentState is CustomerLoaded) {
              emit(CustomerLoaded(
                customers: customers,
                searchQuery: currentState.searchQuery,
                filteredCustomers: _filterCustomers(
                  customers,
                  currentState.searchQuery,
                ),
              ));
            } else {
              emit(CustomerLoaded(customers: customers));
            }
          },
        );
      },
    );
  }

  Future<void> _onDeleteCustomer(
    DeleteCustomerEvent event,
    Emitter<CustomerState> emit,
  ) async {
    final currentState = state;
    final result = await deleteCustomerUseCase(event.id);
    await result.fold(
      (failure) async => emit(CustomerError(failure.message)),
      (_) async {
        // Reload customers after deleting
        final customersResult = await getCustomersUseCase(NoParams());
        customersResult.fold(
          (failure) => emit(CustomerError(failure.message)),
          (customers) {
            if (currentState is CustomerLoaded) {
              emit(CustomerLoaded(
                customers: customers,
                searchQuery: currentState.searchQuery,
                filteredCustomers: _filterCustomers(
                  customers,
                  currentState.searchQuery,
                ),
              ));
            } else {
              emit(CustomerLoaded(customers: customers));
            }
          },
        );
      },
    );
  }

  void _onSearchCustomers(
    SearchCustomersEvent event,
    Emitter<CustomerState> emit,
  ) {
    final currentState = state;
    if (currentState is CustomerLoaded) {
      emit(CustomerLoaded(
        customers: currentState.customers,
        searchQuery: event.query,
        filteredCustomers: _filterCustomers(currentState.customers, event.query),
      ));
    }
  }

  List<Customer> _filterCustomers(List<Customer> customers, String query) {
    if (query.isEmpty) return customers;
    final lowerQuery = query.toLowerCase();
    return customers
        .where((c) =>
            c.name.toLowerCase().contains(lowerQuery) ||
            c.phone.contains(query) ||
            (c.email?.toLowerCase().contains(lowerQuery) ?? false))
        .toList();
  }
}
