import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/auth/unauthorized_session_handler.dart';
import '../../../core/design/app_colors.dart';
import '../../../core/design/app_spacing.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/widgets/stitch_components.dart';

class ShopProfileScreen extends ConsumerStatefulWidget {
  const ShopProfileScreen({super.key});

  @override
  ConsumerState<ShopProfileScreen> createState() => _ShopProfileScreenState();
}

class _ShopProfileScreenState extends ConsumerState<ShopProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _ownerName = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _category = TextEditingController();
  final _gstin = TextEditingController();
  String? _ownerEmail;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _ownerName.dispose();
    _phone.dispose();
    _address.dispose();
    _category.dispose();
    _gstin.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final response =
          await ref.read(apiClientProvider).get('/api/v1/shops/me');
      if (response.data is! Map) {
        throw const FormatException('Invalid shop profile response');
      }
      final data = (response.data as Map).cast<String, dynamic>();
      _name.text = data['name']?.toString() ?? '';
      _ownerName.text = data['owner_name']?.toString() ?? '';
      _phone.text = data['phone']?.toString() ?? '';
      _address.text = data['address']?.toString() ?? '';
      _category.text = data['business_category']?.toString() ?? '';
      _gstin.text = data['gstin']?.toString() ?? '';
      _ownerEmail = data['owner_email']?.toString();
    } on DioException catch (error) {
      final exception = ApiException.fromDio(error);
      handleUnauthorizedSession(ref, exception);
      _error = exception.message;
    } on Object catch (error) {
      _error =
          error is ApiException ? error.message : 'Could not load shop profile.';
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(apiClientProvider).patch(
        '/api/v1/shops/me',
        data: {
          'name': _name.text.trim(),
          'owner_name': _ownerName.text.trim(),
          'phone': _phone.text.trim().isEmpty ? null : _phone.text.trim(),
          'address':
              _address.text.trim().isEmpty ? null : _address.text.trim(),
          'business_category': _category.text.trim().isEmpty
              ? null
              : _category.text.trim(),
          'gstin':
              _gstin.text.trim().isEmpty ? null : _gstin.text.trim().toUpperCase(),
        },
      );
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Shop profile saved')),
      );
    } on DioException catch (error) {
      final exception = ApiException.fromDio(error);
      handleUnauthorizedSession(ref, exception);
      _error = exception.message;
    } on Object catch (error) {
      _error =
          error is ApiException ? error.message : 'Could not save shop profile.';
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 840;
    return Scaffold(
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : ListView(
              padding: EdgeInsets.all(wide ? AppSpacing.xl : AppSpacing.lg),
              children: [
                const StitchPageHeader(
                  title: 'Shop profile',
                  subtitle: 'Business and owner details',
                ),
                const SizedBox(height: AppSpacing.lg),
                if (_error != null) ...[
                  StitchSurface(
                    child: Text(_error!, textAlign: TextAlign.center),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: StitchSurface(
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TextFormField(
                            controller: _name,
                            decoration:
                                const InputDecoration(labelText: 'Shop name'),
                            validator: (value) =>
                                value == null || value.trim().isEmpty
                                ? 'Enter a shop name'
                                : null,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          TextFormField(
                            controller: _ownerName,
                            decoration:
                                const InputDecoration(labelText: 'Owner name'),
                            validator: (value) =>
                                value == null || value.trim().isEmpty
                                ? 'Enter an owner name'
                                : null,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          TextFormField(
                            controller: _phone,
                            keyboardType: TextInputType.phone,
                            decoration:
                                const InputDecoration(labelText: 'Phone'),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          TextFormField(
                            initialValue: _ownerEmail,
                            enabled: false,
                            decoration:
                                const InputDecoration(labelText: 'Owner email'),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          TextFormField(
                            controller: _address,
                            maxLines: 3,
                            decoration:
                                const InputDecoration(labelText: 'Address'),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          TextFormField(
                            controller: _category,
                            decoration: const InputDecoration(
                              labelText: 'Business category',
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          TextFormField(
                            controller: _gstin,
                            maxLength: 15,
                            decoration:
                                const InputDecoration(labelText: 'GSTIN'),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          SizedBox(
                            height: 48,
                            width: double.infinity,
                            child: FilledButton(
                              onPressed: _saving ? null : _save,
                              child: _saving
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Text('Save shop profile'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
