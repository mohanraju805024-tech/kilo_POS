import 'package:fpdart/fpdart.dart';
import '../../../../core/data/hive_database.dart';
import '../../../../core/error/failure.dart';
import '../../domain/entities/customer.dart';
import '../../domain/repositories/customer_repository.dart';
import '../models/customer_model.dart';

class CustomerRepositoryImpl implements CustomerRepository {
  @override
  Future<Either<Failure, List<Customer>>> getCustomers() async {
    try {
      final box = HiveDatabase.customerBox;
      final customers = box.values.map((e) => e.toEntity()).toList();
      // Sort by name
      customers.sort((a, b) => a.name.compareTo(b.name));
      return Right(customers);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Customer>> getCustomerById(String id) async {
    try {
      final box = HiveDatabase.customerBox;
      final customer = box.get(id);
      if (customer != null) {
        return Right(customer.toEntity());
      }
      return Left(CacheFailure('Customer not found'));
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Customer>> getCustomerByPhone(String phone) async {
    try {
      final box = HiveDatabase.customerBox;
      final customer = box.values.firstWhere(
        (c) => c.phone == phone,
        orElse: () => throw Exception('Customer not found'),
      );
      return Right(customer.toEntity());
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> addCustomer(Customer customer) async {
    try {
      final box = HiveDatabase.customerBox;
      final model = CustomerModel.fromEntity(customer);
      await box.put(customer.id, model);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> updateCustomer(Customer customer) async {
    try {
      final box = HiveDatabase.customerBox;
      final model = CustomerModel.fromEntity(customer);
      await box.put(customer.id, model);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteCustomer(String id) async {
    try {
      final box = HiveDatabase.customerBox;
      await box.delete(id);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }
}
