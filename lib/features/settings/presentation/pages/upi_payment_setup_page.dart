import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:pretty_qr_code/pretty_qr_code.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/input_label.dart';
import '../../../../core/widgets/primary_button.dart';
import '../bloc/app_config_bloc.dart';
import '../bloc/app_config_event.dart';
import '../bloc/app_config_state.dart';

class UpiPaymentSetupPage extends StatefulWidget {
  const UpiPaymentSetupPage({super.key});

  @override
  State<UpiPaymentSetupPage> createState() => _UpiPaymentSetupPageState();
}

class _UpiPaymentSetupPageState extends State<UpiPaymentSetupPage> {
  final TextEditingController _upiIdController = TextEditingController();
  bool _hasLoadedInitial = false;

  @override
  void initState() {
    super.initState();
    context.read<AppConfigBloc>().add(LoadAppConfigEvent());
  }

  @override
  void dispose() {
    _upiIdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('UPI/Payment Setup',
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: BlocConsumer<AppConfigBloc, AppConfigState>(
          listener: (context, state) {
            if (state.status == AppConfigStatus.loaded && !_hasLoadedInitial) {
              _hasLoadedInitial = true;
              if (state.config?.upiId != null && state.config!.upiId!.isNotEmpty) {
                _upiIdController.text = state.config!.upiId!;
              }
            }
          },
          builder: (context, state) {
            if (state.status == AppConfigStatus.loading) {
              return const Center(child: CircularProgressIndicator());
            }

            final savedUpiId = state.config?.upiId;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'UPI Configuration',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Set up your UPI ID to generate a payment QR code.',
                  style: TextStyle(fontSize: 14, color: Colors.grey),
                ),
                const SizedBox(height: 32),

                const InputLabel(text: 'UPI ID'),
                const SizedBox(height: 8),
                TextField(
                  controller: _upiIdController,
                  decoration: const InputDecoration(
                    hintText: 'example@upi',
                    helperText: 'Enter your UPI ID (e.g., 9876543210@upi)',
                  ),
                ),
                const SizedBox(height: 24),

                PrimaryButton(
                  label: 'Save UPI ID',
                  onPressed: () => _saveUpiId(),
                  isLoading: state.status == AppConfigStatus.loading,
                ),
                const SizedBox(height: 48),

                // QR Code Generation Section
                if (savedUpiId != null && savedUpiId.isNotEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey[100]!),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const Text(
                          'Scan to Pay QR Code',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 16),
                        _buildQRCode(savedUpiId),
                        const SizedBox(height: 16),
                        Text(
                          'UPI: $savedUpiId',
                          style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey[600],
                              fontWeight: FontWeight.w500),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Customers can scan this QR code to pay directly to your UPI ID.',
                          style: TextStyle(fontSize: 14, color: Colors.grey),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildQRCode(String upiId) {
    // Generate UPI payment URI
    final upiUri = 'upi://pay?pa=$upiId&pn=Merchant&cu=INR';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            spreadRadius: 5,
            blurRadius: 10,
          ),
        ],
      ),
      child: SizedBox(
        width: 250,
        height: 250,
        child: PrettyQrView.data(
          data: upiUri,
          decoration: PrettyQrDecoration(
            shape: PrettyQrSmoothSymbol(
              color: AppTheme.primaryColor,
            ),
          ),
        ),
      ),
    );
  }

  void _saveUpiId() {
    final upiId = _upiIdController.text.trim();
    if (upiId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a UPI ID')),
      );
      return;
    }

    // Basic validation for UPI ID format
    if (!upiId.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content:
                Text('Please enter a valid UPI ID (e.g., example@upi)')),
      );
      return;
    }

    context.read<AppConfigBloc>().add(SetUpiIdEvent(upiId));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
          content: Text('UPI ID saved successfully'),
          backgroundColor: Colors.green),
    );
  }
}
