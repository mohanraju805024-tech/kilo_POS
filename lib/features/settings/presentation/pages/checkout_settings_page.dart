import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../bloc/app_config_bloc.dart';
import '../bloc/app_config_event.dart';
import '../bloc/app_config_state.dart';

class CheckoutSettingsPage extends StatefulWidget {
  const CheckoutSettingsPage({super.key});

  @override
  State<CheckoutSettingsPage> createState() => _CheckoutSettingsPageState();
}

class _CheckoutSettingsPageState extends State<CheckoutSettingsPage> {
  @override
  void initState() {
    super.initState();
    context.read<AppConfigBloc>().add(LoadAppConfigEvent());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Checkout Settings',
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
        child: BlocBuilder<AppConfigBloc, AppConfigState>(
          builder: (context, state) {
            if (state.status == AppConfigStatus.loading) {
              return const Center(child: CircularProgressIndicator());
            }

            if (state.status == AppConfigStatus.loaded ||
                state.config != null) {
              final showDownload =
                  state.config?.showDownloadBillOption ?? false;
              final enableBillPreview =
                  state.config?.enableBillPreview ?? false;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Checkout Configuration',
                    style:
                        TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Customize the checkout experience for your customers.',
                    style: TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                  const SizedBox(height: 32),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey[100]!),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Download Bill Option',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Show a "Download Bill" button at checkout for customers to download their bill.',
                          style: TextStyle(fontSize: 14, color: Colors.grey),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Enable Download Option',
                              style: TextStyle(fontSize: 14),
                            ),
                            Switch(
                              value: showDownload,
                              onChanged: (value) {
                                context.read<AppConfigBloc>().add(
                                      SetShowDownloadBillOptionEvent(value),
                                    );
                              },
                              activeColor: AppTheme.primaryColor,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey[100]!),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Bill Preview Option',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Show a "Preview Bill" button on the Payment page to preview the receipt before printing.',
                          style: TextStyle(fontSize: 14, color: Colors.grey),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Enable Bill Preview on Payment Page',
                              style: TextStyle(fontSize: 14),
                            ),
                            Switch(
                              value: enableBillPreview,
                              onChanged: (value) {
                                context.read<AppConfigBloc>().add(
                                      SetEnableBillPreviewEvent(value),
                                    );
                              },
                              activeColor: AppTheme.primaryColor,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }

            return const Center(child: Text('Failed to load settings'));
          },
        ),
      ),
    );
  }
}
