import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/auth/unauthorized_session_handler.dart';
import '../../../core/design/app_colors.dart';
import '../../../core/design/app_spacing.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/widgets/stitch_components.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  DateTime _start = DateTime.now().subtract(const Duration(days: 30));
  DateTime _end = DateTime.now();
  Map<String, dynamic>? _report;
  String _kind = 'sales';
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_end.isBefore(_start) ||
        _end.difference(_start).inDays > 366) {
      setState(() => _error = 'Choose a range of 366 days or fewer.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final client = ref.read(apiClientProvider);
      final start = _date(_start);
      final end = _date(_end);
      final response = await client.get(
        '/api/v1/reports/$_kind',
        queryParameters: {'start_date': start, 'end_date': end},
      );
      if (response.data is! Map) {
        throw const FormatException('Invalid report response');
      }
      if (!mounted) return;
      setState(() {
        _report = (response.data as Map).cast<String, dynamic>();
      });
    } on DioException catch (error) {
      final exception = ApiException.fromDio(error);
      handleUnauthorizedSession(ref, exception);
      if (mounted) setState(() => _error = exception.message);
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _error =
              error is ApiException ? error.message : 'Could not load report.';
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickRange() async {
    final start = await showDatePicker(
      context: context,
      initialDate: _start,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (!mounted) return;
    if (start == null) return;
    final end = await showDatePicker(
      context: context,
      initialDate: _end.isBefore(start) ? start : _end,
      firstDate: start,
      lastDate: DateTime.now(),
    );
    if (!mounted) return;
    if (end == null) return;
    setState(() {
      _start = start;
      _end = end;
    });
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 840;
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: EdgeInsets.all(wide ? AppSpacing.xl : AppSpacing.lg),
          children: [
            StitchPageHeader(
              title: 'Reports',
              subtitle: 'Date-range summaries',
              trailing: IconButton(
                tooltip: 'Change date range',
                onPressed: _pickRange,
                icon: const Icon(Icons.calendar_month_outlined),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            StitchSurface(
              child: Row(
                children: [
                  Expanded(
                    child: SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'sales', label: Text('Sales')),
                        ButtonSegment(
                          value: 'purchases',
                          label: Text('Purchases'),
                        ),
                      ],
                      selected: {_kind},
                      onSelectionChanged: (values) {
                        setState(() => _kind = values.first);
                        _load();
                      },
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  TextButton(
                    onPressed: _pickRange,
                    child: Text('${_date(_start)} – ${_date(_end)}'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              )
            else if (_error != null)
              StitchSurface(
                child: Column(
                  children: [
                    Text(_error!, textAlign: TextAlign.center),
                    TextButton(onPressed: _load, child: const Text('Try again')),
                  ],
                ),
              )
            else if (_report != null)
              _ReportContent(report: _report!, kind: _kind),
          ],
        ),
      ),
    );
  }
}

class _ReportContent extends StatelessWidget {
  const _ReportContent({required this.report, required this.kind});

  final Map<String, dynamic> report;
  final String kind;

  @override
  Widget build(BuildContext context) {
    final totalKey = kind == 'sales' ? 'total_sales' : 'total_purchases';
    final total = report[totalKey]?.toString() ?? '0';
    final daily = report['daily'] is List
        ? (report['daily'] as List).cast<Map>()
        : const <Map>[];
    final products = report['products'] is List
        ? (report['products'] as List).cast<Map>()
        : const <Map>[];
    final collections = report['collections_by_payment_mode'] is List
        ? (report['collections_by_payment_mode'] as List).cast<Map>()
        : const <Map>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StitchSurface(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                kind == 'sales' ? 'Total sales' : 'Total purchases',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text(
                _money(total),
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        StitchSectionHeader(title: 'Daily totals'),
        const SizedBox(height: AppSpacing.sm),
        if (daily.isEmpty)
          const StitchSurface(
            child: Text('No transactions in this range.', textAlign: TextAlign.center),
          )
        else
          StitchSurface(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final row in daily)
                  ListTile(
                    title: Text(row['date']?.toString() ?? ''),
                    subtitle: Text(
                      '${row['transaction_count'] ?? 0} transactions',
                    ),
                    trailing: Text(_money(row['total']?.toString() ?? '0')),
                  ),
              ],
            ),
          ),
        if (kind == 'sales') ...[
          const SizedBox(height: AppSpacing.lg),
          StitchSectionHeader(title: 'Products sold'),
          const SizedBox(height: AppSpacing.sm),
          if (products.isEmpty)
            const StitchSurface(
              child: Text('No product sales in this range.',
                  textAlign: TextAlign.center),
            )
          else
            StitchSurface(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final row in products)
                    ListTile(
                      title: Text(row['product_name']?.toString() ?? ''),
                      subtitle: Text(row['product_code']?.toString() ?? ''),
                      trailing: Text(
                        '${row['quantity']} • ${_money(row['total']?.toString() ?? '0')}',
                      ),
                    ),
                ],
              ),
            ),
          const SizedBox(height: AppSpacing.lg),
          StitchSectionHeader(title: 'Received payments'),
          const SizedBox(height: AppSpacing.sm),
          if (collections.isEmpty)
            const StitchSurface(
              child: Text('No received payments in this range.',
                  textAlign: TextAlign.center),
            )
          else
            StitchSurface(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final row in collections)
                    ListTile(
                      title: Text(
                        _paymentLabel(row['payment_mode']?.toString()),
                      ),
                      trailing: Text(
                        _money(row['amount']?.toString() ?? '0'),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}

String _paymentLabel(String? mode) {
  switch (mode) {
    case 'bank_transfer':
      return 'Bank transfer';
    case 'upi':
      return 'UPI';
    case 'card':
      return 'Card';
    case 'cash':
      return 'Cash';
    default:
      return 'Other';
  }
}

String _date(DateTime date) {
  return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}

String _money(String value) {
  final normalized = value.replaceAll(',', '');
  final parts = normalized.split('.');
  final whole = parts.first;
  final fraction = parts.length > 1
      ? parts[1].padRight(2, '0').substring(0, 2)
      : '00';
  var rest = whole;
  if (rest.length <= 3) return '₹$rest.$fraction';
  final lastThree = rest.substring(rest.length - 3);
  rest = rest.substring(0, rest.length - 3);
  final groups = <String>[];
  while (rest.length > 2) {
    groups.insert(0, rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) groups.insert(0, rest);
  return '₹${groups.join(',')},$lastThree.$fraction';
}
