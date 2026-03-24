import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../features/settings/presentation/bloc/app_config_bloc.dart';
import '../../../../features/settings/presentation/bloc/app_config_event.dart';
import '../../../../features/settings/presentation/bloc/app_config_state.dart';
import '../../domain/entities/purchase_record.dart';
import '../bloc/purchase_history_bloc.dart';

class PurchaseHistoryPage extends StatefulWidget {
  const PurchaseHistoryPage({super.key});

  @override
  State<PurchaseHistoryPage> createState() => _PurchaseHistoryPageState();
}

class _PurchaseHistoryPageState extends State<PurchaseHistoryPage> {
  @override
  void initState() {
    super.initState();
    context.read<PurchaseHistoryBloc>().add(LoadPurchases());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Purchase History',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.chevron_left,
              size: 28, color: Theme.of(context).primaryColor),
          onPressed: () => context.pop(),
        ),
      ),
      body: Column(
        children: [
          // Date Filter
          _buildDateFilter(),
          
          // Purchase List
          Expanded(
            child: BlocBuilder<PurchaseHistoryBloc, PurchaseHistoryState>(
              builder: (context, state) {
                if (state.status == PurchaseHistoryStatus.loading) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (state.filteredPurchases.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.receipt_long_outlined,
                            size: 64, color: Colors.grey[400]),
                        const SizedBox(height: 16),
                        Text(
                          'No purchases found',
                          style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: state.filteredPurchases.length,
                  itemBuilder: (context, index) {
                    final purchase = state.filteredPurchases[index];
                    return _buildPurchaseCard(purchase);
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/settings/purchases/new'),
        backgroundColor: AppTheme.primaryColor,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildDateFilter() {
    return BlocBuilder<PurchaseHistoryBloc, PurchaseHistoryState>(
      builder: (context, state) {
        return Container(
          padding: const EdgeInsets.all(16),
          color: Colors.white,
          child: Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () => _selectDate(context, isFrom: true),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.grey[50],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey[300]!),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.calendar_today,
                            size: 16, color: Colors.grey[600]),
                        const SizedBox(width: 8),
                        Text(
                          state.fromDate != null
                              ? DateFormat('dd/MM/yyyy').format(state.fromDate!)
                              : 'From Date',
                          style: TextStyle(
                            color: state.fromDate != null
                                ? Colors.black
                                : Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: InkWell(
                  onTap: () => _selectDate(context, isFrom: false),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.grey[50],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey[300]!),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.calendar_today,
                            size: 16, color: Colors.grey[600]),
                        const SizedBox(width: 8),
                        Text(
                          state.toDate != null
                              ? DateFormat('dd/MM/yyyy').format(state.toDate!)
                              : 'To Date',
                          style: TextStyle(
                            color: state.toDate != null
                                ? Colors.black
                                : Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (state.fromDate != null || state.toDate != null) ...[
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    context.read<PurchaseHistoryBloc>().add(ClearDateFilter());
                  },
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Future<void> _selectDate(BuildContext context, {required bool isFrom}) async {
    final state = context.read<PurchaseHistoryBloc>().state;
    final initialDate = isFrom
        ? (state.fromDate ?? DateTime.now())
        : (state.toDate ?? DateTime.now());

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );

    if (picked != null && context.mounted) {
      if (isFrom) {
        if (state.toDate != null && picked.isAfter(state.toDate!)) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('From date must be before To date')),
          );
          return;
        }
        context.read<PurchaseHistoryBloc>().add(FilterPurchasesByDate(
              from: picked,
              to: state.toDate ?? DateTime.now(),
            ));
      } else {
        if (state.fromDate != null && picked.isBefore(state.fromDate!)) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('To date must be after From date')),
          );
          return;
        }
        context.read<PurchaseHistoryBloc>().add(FilterPurchasesByDate(
              from: state.fromDate ?? DateTime(2020),
              to: picked,
            ));
      }
    }
  }

  Widget _buildPurchaseCard(PurchaseRecord purchase) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[100]!),
      ),
      child: InkWell(
        onTap: () {
          context.push('/settings/purchases/edit/${purchase.id}', extra: purchase);
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      purchase.supplierName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      Text(
                        '₹${purchase.totalAmount.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.red),
                        onPressed: () => _showDeleteConfirmation(purchase),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.inventory_2_outlined,
                      size: 14, color: Colors.grey[500]),
                  const SizedBox(width: 4),
                  Text(
                    '${purchase.items.length} items',
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                  const SizedBox(width: 16),
                  Icon(Icons.access_time, size: 14, color: Colors.grey[500]),
                  const SizedBox(width: 4),
                  Text(
                    DateFormat('dd/MM/yyyy HH:mm').format(purchase.createdAt),
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDeleteConfirmation(PurchaseRecord purchase) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Purchase'),
        content: Text(
          'Are you sure you want to delete this purchase from ${purchase.supplierName}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _showPasswordDialog(purchase.id);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _showPasswordDialog(String purchaseId) {
    // Reset the password validation state BEFORE showing the dialog
    // This ensures the BLoC is in a clean state for fresh validation
    context.read<AppConfigBloc>().add(ClearPasswordValidationEvent());
    
    final passwordController = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogContext) => BlocProvider.value(
        value: context.read<AppConfigBloc>(),
        child: BlocConsumer<AppConfigBloc, AppConfigState>(
          listener: (context, state) {
            if (state.status == AppConfigStatus.passwordValidated) {
              // Password is valid, proceed with deletion
              Navigator.pop(dialogContext);
              context.read<PurchaseHistoryBloc>().add(DeletePurchase(purchaseId));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Purchase deleted successfully'),
                  backgroundColor: Colors.green,
                ),
              );
              // Clear the password validation state
              context.read<AppConfigBloc>().add(ClearPasswordValidationEvent());
            } else if (state.status == AppConfigStatus.passwordInvalid) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Incorrect password'),
                  backgroundColor: Colors.red,
                ),
              );
            }
          },
          builder: (context, state) {
            return AlertDialog(
              title: const Text('Enter Admin Password'),
              content: TextField(
                controller: passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  hintText: 'Enter admin password',
                ),
                onSubmitted: (value) {
                  context.read<AppConfigBloc>().add(ValidatePasswordEvent(password: value));
                },
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    context.read<AppConfigBloc>().add(
                          ValidatePasswordEvent(password: passwordController.text),
                        );
                  },
                  child: const Text('Verify'),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
