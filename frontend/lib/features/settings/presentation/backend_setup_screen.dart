import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/auth_controller.dart';
import '../../../core/config/app_config.dart';
import '../../../core/design/app_colors.dart';
import '../../../core/design/app_spacing.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';

class BackendSetupScreen extends ConsumerStatefulWidget {
  const BackendSetupScreen({super.key});

  @override
  ConsumerState<BackendSetupScreen> createState() => _BackendSetupScreenState();
}

class _BackendSetupScreenState extends ConsumerState<BackendSetupScreen> {
  final _urlController = TextEditingController();
  String? _errorMessage;
  bool _isConnecting = false;

  @override
  void initState() {
    super.initState();
    _urlController.text = ref.read(appConfigProvider).apiBaseUrl;
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _connect() async {
    final config = AppConfig(apiBaseUrl: _urlController.text.trim());
    if (!config.isValid) {
      setState(() {
        _errorMessage = 'Enter a valid http:// or https:// backend URL.';
      });
      return;
    }

    setState(() {
      _isConnecting = true;
      _errorMessage = null;
    });
    ref.read(appConfigProvider.notifier).setApiBaseUrl(config.apiBaseUrl);
    await ref.read(authControllerProvider.notifier).restoreSession();
    if (mounted) setState(() => _isConnecting = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.router_outlined,
                        color: AppColors.primary,
                        size: 36,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Semantics(
                        header: true,
                        child: Text(
                          'Connect to Dukaan Manager',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Enter the address where your FastAPI backend is '
                        'running. We will verify it before opening the app.',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      AppTextField(
                        controller: _urlController,
                        label: 'Backend URL',
                        icon: Icons.link_rounded,
                        keyboardType: TextInputType.url,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _connect(),
                      ),
                      if (_errorMessage != null) ...[
                        const SizedBox(height: AppSpacing.md),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            _errorMessage!,
                            style: const TextStyle(color: AppColors.error),
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.md),
                      AppButton(
                        label: 'Test connection and continue',
                        icon: Icons.arrow_forward_rounded,
                        isLoading: _isConnecting,
                        onPressed: _connect,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      const Divider(),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'USB debugging (recommended)',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      const SelectableText(
                        'Run: adb reverse tcp:8000 tcp:8000\n'
                        'Use: http://127.0.0.1:8000',
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Or use your laptop’s reachable LAN address, for '
                        'example http://192.168.1.20:8000. The phone and '
                        'laptop must be on the same network.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
