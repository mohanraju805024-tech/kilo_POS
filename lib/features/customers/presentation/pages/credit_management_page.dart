import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/service_locator.dart';
import '../bloc/credit_bloc.dart';
import 'ledger_history_page.dart';

class CreditManagementPage extends StatelessWidget {
  final String? initialCustomerId;

  const CreditManagementPage({super.key, this.initialCustomerId});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<CreditBloc>()..add(LoadCustomersWithCreditEvent()),
      child: _CreditManagementView(initialCustomerId: initialCustomerId),
    );
  }
}

class _CreditManagementView extends StatefulWidget {
  final String? initialCustomerId;

  const _CreditManagementView({this.initialCustomerId});

  @override
  State<_CreditManagementView> createState() => _CreditManagementViewState();
}

class _CreditManagementViewState extends State<_CreditManagementView> {
  bool _hasNavigated = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Auto-navigate to customer ledger if initialCustomerId is provided
    if (widget.initialCustomerId != null && !_hasNavigated) {
      _hasNavigated = true;
      // Use WidgetsBinding to ensure navigation happens after build
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _navigateToCustomerLedger(widget.initialCustomerId!);
      });
    }
  }

  void _navigateToCustomerLedger(String customerId) {
    if (!mounted) return;
    final state = context.read<CreditBloc>().state;
    if (state is CreditCustomersLoaded) {
      final customer = state.customers.firstWhere(
        (c) => c.id == customerId,
        orElse: () => state.customers.first,
      );
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => BlocProvider.value(
            value: context.read<CreditBloc>(),
            child: LedgerHistoryPage(
              customerId: customer.id,
              customerName: customer.name,
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Creditor Balances',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: BlocBuilder<CreditBloc, CreditState>(
        builder: (context, state) {
          if (state is CreditLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is CreditError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 48, color: Colors.red[300]),
                  const SizedBox(height: 16),
                  Text(state.message),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      context.read<CreditBloc>().add(LoadCustomersWithCreditEvent());
                    },
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          if (state is CreditCustomersLoaded) {
            if (state.customers.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.account_balance_wallet_outlined,
                        size: 64, color: Colors.grey[400]),
                    const SizedBox(height: 16),
                    Text(
                      'No outstanding credits',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'All customers have zero balance',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[500],
                      ),
                    ),
                  ],
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: state.customers.length,
              itemBuilder: (context, index) {
                final customer = state.customers[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    leading: CircleAvatar(
                      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                      child: Text(
                        customer.name.isNotEmpty ? customer.name[0].toUpperCase() : '?',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onPrimaryContainer,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    title: Text(
                      customer.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      customer.phone,
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '₹${customer.creditBalance.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                        Text(
                          'Outstanding',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[500],
                          ),
                        ),
                      ],
                    ),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => LedgerHistoryPage(
                            customerId: customer.id,
                            customerName: customer.name,
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            );
          }

          return const SizedBox.shrink();
        },
      ),
    );
  }
}
