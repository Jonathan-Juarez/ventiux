import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/database_helper.dart';
import '../../../../core/result/result.dart';
import '../../../sales/domain/entities/sale.dart';
import '../../data/sources/customer_local_datasource.dart';
import '../../domain/entities/customer.dart';

final customerDataSourceProvider = Provider<CustomerLocalDataSource>((_) => CustomerLocalDataSource(DatabaseHelper.instance));

// Estado y acciones para administrar clientes frecuentes
class CustomerNotifier extends Notifier<List<Customer>> {
  @override
  List<Customer> build() {
    loadCustomers();
    return const [];
  }

  Future<void> loadCustomers() async {
    final result = await ref.read(customerDataSourceProvider).getAll();
    if (result case Success(:final data)) state = data;
  }

  Future<Customer?> createCustomer({required String name, String? phone}) async {
    final draft = Customer(name: name.trim(), phone: phone?.trim(), createdAt: DateTime.now());
    final result = await ref.read(customerDataSourceProvider).create(draft);
    switch (result) {
      case Success(:final data):
        await loadCustomers();
        return draft.copyWith(id: data);
      case Failure():
        return null;
    }
  }

  Future<bool> updateCustomer(Customer customer) async {
    final result = await ref.read(customerDataSourceProvider).update(customer);
    if (result is Success) {
      await loadCustomers();
      return true;
    }
    return false;
  }

  Future<bool> deleteCustomer(int id) async {
    final result = await ref.read(customerDataSourceProvider).delete(id);
    if (result is Success) {
      await loadCustomers();
      return true;
    }
    return false;
  }

  Future<List<Sale>> getCustomerHistory(Customer customer) async {
    final result = await ref.read(customerDataSourceProvider).getSalesForCustomer(customer);
    return switch (result) {
      Success(:final data) => data,
      Failure() => const [],
    };
  }

  Future<List<CustomerLoyaltyProgress>> getCustomerLoyalty(Customer customer) async {
    final result = await ref.read(customerDataSourceProvider).getLoyaltyProgressForCustomer(customer);
    return switch (result) {
      Success(:final data) => data,
      Failure() => const [],
    };
  }

  Future<bool> redeemLoyaltyReward({
    required int customerId,
    required int productId,
    required int unitsRedeemed,
    String? rewardNote,
  }) async {
    final result = await ref.read(customerDataSourceProvider).redeemLoyaltyReward(
          customerId: customerId,
          productId: productId,
          unitsRedeemed: unitsRedeemed,
          rewardNote: rewardNote,
        );
    return result is Success;
  }

  Future<bool> undoLastRedemption({required int customerId, required int productId}) async {
    final result = await ref.read(customerDataSourceProvider).undoLastRedemption(
          customerId: customerId,
          productId: productId,
        );
    return result is Success;
  }
}

final customerProvider = NotifierProvider<CustomerNotifier, List<Customer>>(CustomerNotifier.new);
