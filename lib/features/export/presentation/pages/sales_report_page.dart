import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/data/hive_database.dart';
import '../../../../core/data/pdf_service.dart';
import '../../../shop/presentation/bloc/shop_bloc.dart';
import '../../../sales/domain/entities/sale_record.dart';
import '../bloc/export_bloc.dart';
import '../bloc/export_state.dart';

class SalesReportPage extends StatefulWidget {
  const SalesReportPage({super.key});

  @override
  State<SalesReportPage> createState() => _SalesReportPageState();
}

class _SalesReportPageState extends State<SalesReportPage> {
  DateTime? _startDate;
  DateTime? _endDate;
  bool _isGenerating = false;
  String? _errorMessage;
  List<SaleRecord> _filteredSales = [];
  double _totalSalesAmount = 0.0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sales Report'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: BlocListener<ExportBloc, ExportState>(
        listener: (context, state) {
          if (state is ExportLoading) {
            setState(() => _isGenerating = true);
          } else if (state is ExportSuccess) {
            setState(() => _isGenerating = false);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Colors.green,
              ),
            );
          } else if (state is ExportError) {
            setState(() => _isGenerating = false);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Colors.red,
              ),
            );
          }
        },
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Generate Sales Report',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Select a date range to generate a PDF report of your sales.',
                        style: TextStyle(
                          color: Colors.grey[600],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Date Range Selection
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Select Date Range',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildDateButton(
                                      label: 'From Date',
                                      date: _startDate,
                                      onTap: () => _selectDate(context, isStart: true),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: _buildDateButton(
                                      label: 'To Date',
                                      date: _endDate,
                                      onTap: () => _selectDate(context, isStart: false),
                                    ),
                                  ),
                                ],
                              ),
                              if (_startDate != null && _endDate != null) ...[
                                const SizedBox(height: 16),
                                _buildQuickDateButtons(),
                              ],
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Preview Section
                      if (_startDate != null && _endDate != null) ...[
                        _buildPreviewSection(),
                        const SizedBox(height: 24),
                      ],

                      // Generate Button
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _canGenerateReport() && !_isGenerating
                              ? () => _generateReport(context)
                              : null,
                          icon: _isGenerating
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.picture_as_pdf),
                          label: Text(_isGenerating ? 'Generating...' : 'Generate PDF Report'),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                        ),
                      ),

                      if (_errorMessage != null) ...[
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.error, color: Colors.red.shade700),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _errorMessage!,
                                  style: TextStyle(color: Colors.red.shade700),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 16),

                      // Sales List Section
                      if (_startDate != null && _endDate != null) ...[
                        const Text(
                          'Sales Details',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _buildSalesList(),
                      ],
                    ],
                  ),
                ),
              ),

              // Bottom Total Footer
              if (_filteredSales.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.inversePrimary,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 4,
                        offset: const Offset(0, -2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Total Sales:',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '₹${_totalSalesAmount.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDateButton({
    required String label,
    required DateTime? date,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.calendar_today, size: 16),
                const SizedBox(width: 8),
                Text(
                  date != null
                      ? DateFormat('dd/MM/yyyy').format(date)
                      : 'Select',
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickDateButtons() {
    return Wrap(
      spacing: 8,
      children: [
        _buildQuickDateChip('Today', _getToday()),
        _buildQuickDateChip('Yesterday', _getYesterday()),
        _buildQuickDateChip('This Week', _getThisWeek()),
        _buildQuickDateChip('This Month', _getThisMonth()),
        _buildQuickDateChip('Last Month', _getLastMonth()),
      ],
    );
  }

  Widget _buildQuickDateChip(String label, DateTime date) {
    final isSelected = _startDate != null && 
        _startDate!.year == date.startOfMonth.year &&
        _startDate!.month == date.startOfMonth.month;
    
    return ActionChip(
      label: Text(label),
      onPressed: () {
        setState(() {
          _startDate = date.startOfMonth;
          _endDate = date.endOfMonth;
        });
      },
    );
  }

  Widget _buildPreviewSection() {
    final sales = _getSalesInDateRange();
    final totalSales = sales.length;
    final totalRevenue = sales.fold<double>(0, (sum, sale) => sum + sale.total);
    final totalItems = sales.fold<int>(
      0, 
      (sum, sale) => sum + sale.items.fold<int>(0, (s, item) => s + item.quantity),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Report Preview',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            _buildPreviewRow('Date Range', 
                '${DateFormat('dd/MM/yyyy').format(_startDate!)} - ${DateFormat('dd/MM/yyyy').format(_endDate!)}'),
            _buildPreviewRow('Total Bills', totalSales.toString()),
            _buildPreviewRow('Total Items', totalItems.toString()),
            const Divider(),
            _buildPreviewRow('Total Revenue', '₹${totalRevenue.toStringAsFixed(2)}',
                isBold: true),
          ],
        ),
      ),
    );
  }

  Widget _buildPreviewRow(String label, String value, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey.shade600)),
          Text(
            value,
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
              fontSize: isBold ? 18 : 14,
            ),
          ),
        ],
      ),
    );
  }

  bool _canGenerateReport() {
    return _startDate != null && _endDate != null && !_startDate!.isAfter(_endDate!);
  }

  Future<void> _selectDate(BuildContext context, {required bool isStart}) async {
    final initialDate = isStart 
        ? (_startDate ?? DateTime.now()) 
        : (_endDate ?? DateTime.now());
    
    final firstDate = isStart 
        ? DateTime(2020) 
        : (_startDate ?? DateTime(2020));
    
    final lastDate = DateTime.now();

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
    );

    if (picked != null) {
      setState(() {
        if (isStart) {
          _startDate = picked;
          if (_endDate != null && _endDate!.isBefore(picked)) {
            _endDate = picked;
          }
        } else {
          _endDate = picked;
        }
        // Filter sales and calculate total when dates change
        if (_startDate != null && _endDate != null) {
          _filterSales();
        }
      });
    }
  }

  void _filterSales() {
    if (_startDate == null || _endDate == null) {
      _filteredSales = [];
      _totalSalesAmount = 0.0;
      return;
    }

    final sales = _getSalesInDateRange();
    _filteredSales = sales;
    _totalSalesAmount = sales.fold<double>(0, (sum, sale) => sum + sale.total);
  }

  Widget _buildSalesList() {
    if (_filteredSales.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(32),
        alignment: Alignment.center,
        child: Text(
          'No sales found for this period',
          style: TextStyle(
            fontSize: 16,
            color: Colors.grey[600],
          ),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _filteredSales.length,
      itemBuilder: (context, index) {
        final sale = _filteredSales[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: InkWell(
            onTap: () => context.push('/settings/sales/invoice', extra: sale),
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          sale.invoiceNumber ?? 'Bill #${sale.id.substring(0, 8)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${DateFormat('dd/MM/yyyy HH:mm').format(sale.dateTime)}${sale.customerName != null ? ' | ${sale.customerName}' : ''}',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '₹${sale.total.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Colors.green,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.chevron_right),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  List<SaleRecord> _getSalesInDateRange() {
    final allSales = HiveDatabase.salesBox.values
        .map((model) => model.toEntity())
        .toList();

    return allSales.where((sale) {
      final saleDate = DateTime(
        sale.dateTime.year,
        sale.dateTime.month,
        sale.dateTime.day,
      );
      final start = DateTime(
        _startDate!.year,
        _startDate!.month,
        _startDate!.day,
      );
      final end = DateTime(
        _endDate!.year,
        _endDate!.month,
        _endDate!.day,
      );
      return !saleDate.isBefore(start) && !saleDate.isAfter(end);
    }).toList();
  }

  DateTime get _today => DateTime.now();
  DateTime get _startOfToday => DateTime(_today.year, _today.month, _today.day);
  DateTime get _endOfToday => DateTime(_today.year, _today.month, _today.day, 23, 59, 59);
  
  DateTime _getToday() => _today;
  DateTime _getYesterday() => _today.subtract(const Duration(days: 1));
  DateTime _getThisWeek() {
    final weekday = _today.weekday;
    return _today.subtract(Duration(days: weekday - 1));
  }
  DateTime _getThisMonth() => DateTime(_today.year, _today.month, 1);
  DateTime _getLastMonth() => DateTime(_today.year, _today.month - 1, 1);

  Future<void> _generateReport(BuildContext context) async {
    if (!_canGenerateReport()) {
      setState(() => _errorMessage = 'Please select a valid date range');
      return;
    }

    final shopState = context.read<ShopBloc>().state;
    if (shopState is! ShopLoaded) {
      setState(() => _errorMessage = 'Shop data not available');
      return;
    }

    final sales = _getSalesInDateRange();
    
    // Use the PDF service directly
    final result = await PdfService.saveSalesReportPdf(
      sales: sales,
      startDate: _startDate!,
      endDate: _endDate!,
      shop: shopState.shop,
    );

    result.fold(
      (failure) {
        setState(() => _errorMessage = failure.message);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(failure.message),
            backgroundColor: Colors.red,
          ),
        );
      },
      (file) {
        setState(() => _errorMessage = null);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Report saved to: ${file.path}'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 5),
          ),
        );
      },
    );
  }
}

extension DateTimeExtension on DateTime {
  DateTime get startOfMonth => DateTime(year, month, 1);
  DateTime get endOfMonth => DateTime(year, month + 1, 0, 23, 59, 59);
}
