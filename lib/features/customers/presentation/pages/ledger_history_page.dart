import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/data/hive_database.dart';
import '../../../../core/service_locator.dart';
import '../../domain/entities/credit_transaction.dart';
import '../bloc/credit_bloc.dart';

class LedgerHistoryPage extends StatelessWidget {
  final String customerId;
  final String customerName;

  const LedgerHistoryPage({
    super.key,
    required this.customerId,
    required this.customerName,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<CreditBloc>()..add(LoadCustomerTransactionsEvent(customerId)),
      child: _LedgerHistoryView(
        customerId: customerId,
        customerName: customerName,
      ),
    );
  }
}

class _LedgerHistoryView extends StatelessWidget {
  final String customerId;
  final String customerName;

  const _LedgerHistoryView({
    required this.customerId,
    required this.customerName,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          customerName,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_month),
            onPressed: () => _showDatePicker(context),
            tooltip: 'Set Due Reminder Date',
          ),
        ],
      ),
      body: BlocConsumer<CreditBloc, CreditState>(
        listener: (context, state) {
          if (state is CreditOperationSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Colors.green,
              ),
            );
          } else if (state is CreditError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Colors.red,
              ),
            );
          }
        },
        builder: (context, state) {
          if (state is CreditTransactionsLoading || state is CreditProcessing) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is CreditTransactionsLoaded) {
            return Column(
              children: [
                // Balance header
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  margin: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Theme.of(context).colorScheme.primary,
                        Theme.of(context).colorScheme.primary.withValues(alpha: 0.8),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'Current Balance',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '₹${state.customer.creditBalance.toStringAsFixed(2)}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        state.customer.phone,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Due Reminder Date Display
                      if (state.customer.dueReminderDate != null)
                        InkWell(
                          onTap: () => _showDatePicker(context),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.orange.withValues(alpha: 0.3),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.calendar_today,
                                  color: Colors.white,
                                  size: 16,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Due: ${DateFormat('dd MMM yyyy').format(state.customer.dueReminderDate!)}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        TextButton.icon(
                          onPressed: () => _showDatePicker(context),
                          icon: const Icon(
                            Icons.add_alert,
                            color: Colors.white70,
                            size: 18,
                          ),
                          label: const Text(
                            'Set Due Date',
                            style: TextStyle(color: Colors.white70),
                          ),
                        ),
                    ],
                  ),
                ),

                // Transaction history
                Expanded(
                  child: state.transactions.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.receipt_long_outlined,
                                  size: 64, color: Colors.grey[400]),
                              const SizedBox(height: 16),
                              Text(
                                'No transactions yet',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: state.transactions.length,
                          itemBuilder: (context, index) {
                            final transaction = state.transactions[index];
                            final isBill = transaction.type == CreditTransactionType.bill;

                            return Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: InkWell(
                                onTap: isBill && transaction.relatedSaleId != null
                                    ? () => _navigateToBillView(context, transaction.relatedSaleId!)
                                    : null,
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: isBill
                                        ? Colors.red.shade50
                                        : Colors.green.shade50,
                                    child: Icon(
                                      isBill ? Icons.add : Icons.remove,
                                      color: isBill ? Colors.red : Colors.green,
                                    ),
                                  ),
                                  title: Text(
                                    isBill
                                        ? _getInvoiceDisplay(transaction)
                                        : (transaction.description ?? 'Payment Received'),
                                    style: const TextStyle(fontWeight: FontWeight.w600),
                                  ),
                                  subtitle: Text(
                                    DateFormat('dd MMM yyyy, hh:mm a').format(transaction.date),
                                    style: TextStyle(
                                      color: Colors.grey[600],
                                      fontSize: 12,
                                    ),
                                  ),
                                  trailing: Text(
                                    '${isBill ? '+' : '-'}₹${transaction.amount.toStringAsFixed(2)}',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: isBill ? Colors.red : Colors.green,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),

                // Action buttons
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 10,
                        offset: const Offset(0, -2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _showPaymentDialog(context),
                          icon: const Icon(Icons.payments_outlined),
                          label: const Text('Receive Payment'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _showBillDialog(context),
                          icon: const Icon(Icons.add_card),
                          label: const Text('Add Bill'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          }

          return const SizedBox.shrink();
        },
      ),
    );
  }

  void _showPaymentDialog(BuildContext context) {
    final amountController = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Receive Payment'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter the payment amount to reduce the customer\'s balance.',
              style: TextStyle(fontSize: 14, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Amount',
                prefixText: '₹ ',
                border: OutlineInputBorder(),
              ),
              autofocus: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final amount = double.tryParse(amountController.text);
              if (amount != null && amount > 0) {
                context.read<CreditBloc>().add(RecordPaymentEvent(
                  customerId: customerId,
                  amount: amount,
                  description: 'Payment received',
                ));
                Navigator.pop(dialogContext);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please enter a valid amount'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            child: const Text('Receive', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showBillDialog(BuildContext context) {
    final amountController = TextEditingController();
    final descriptionController = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Add Bill'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Enter the bill amount to add to the customer\'s balance.',
              style: TextStyle(fontSize: 14, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Amount',
                prefixText: '₹ ',
                border: OutlineInputBorder(),
              ),
              autofocus: true,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: descriptionController,
              decoration: const InputDecoration(
                labelText: 'Description (optional)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final amount = double.tryParse(amountController.text);
              if (amount != null && amount > 0) {
                context.read<CreditBloc>().add(RecordBillEvent(
                  customerId: customerId,
                  amount: amount,
                  description: descriptionController.text.isNotEmpty
                      ? descriptionController.text
                      : 'Manual Bill',
                ));
                Navigator.pop(dialogContext);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please enter a valid amount'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Add Bill', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  String _getInvoiceDisplay(CreditTransaction transaction) {
    if (transaction.relatedSaleId != null) {
      final saleModel = HiveDatabase.salesBox.get(transaction.relatedSaleId);
      if (saleModel != null && saleModel.invoiceNumber != null) {
        return 'Bill #${saleModel.invoiceNumber}';
      }
    }
    return transaction.description ?? 'Bill';
  }

  Future<void> _showDatePicker(BuildContext context) async {
    final state = context.read<CreditBloc>().state;
    if (state is! CreditTransactionsLoaded) return;

    final currentDate = state.customer.dueReminderDate;

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: currentDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2100),
      helpText: 'Select Due Reminder Date',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Colors.red,
              onPrimary: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && context.mounted) {
      context.read<CreditBloc>().add(UpdateDueReminderDateEvent(
        customerId: customerId,
        dueReminderDate: picked,
      ));
    }
  }

  Future<void> _navigateToBillView(BuildContext context, String saleId) async {
    final saleModel = HiveDatabase.salesBox.get(saleId);
    if (saleModel != null) {
      final sale = saleModel.toEntity();
      if (context.mounted) {
        context.push('/settings/sales/invoice', extra: sale);
      }
    }
  }
}
