import 'package:flutter/material.dart';

import '../../../core/supabase/supabase_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/college_ui.dart';
import '../domain/fee_invoice.dart';

class FeesScreen extends StatefulWidget {
  final List<FeeInvoice>? initialInvoices;

  const FeesScreen({super.key, this.initialInvoices});

  @override
  State<FeesScreen> createState() => _FeesScreenState();
}

class _FeesScreenState extends State<FeesScreen> {
  List<FeeInvoice> _invoices = const [];
  bool _loading = true;
  bool _usingSample = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialInvoices != null) {
      _invoices = widget.initialInvoices!;
      _loading = false;
    } else {
      _loadInvoices();
    }
  }

  Future<void> _loadInvoices() async {
    setState(() => _loading = true);
    final client = SupabaseService.client;
    if (client == null || client.auth.currentUser == null) {
      if (!mounted) return;
      setState(() {
        _invoices = FeeSamples.fallback;
        _usingSample = true;
        _loading = false;
      });
      return;
    }

    try {
      final rows = await client
          .from(CollegeTables.feeInvoices)
          .select(
            'id, invoice_number, title, category, amount_due, amount_paid, due_date, status, receipt_url',
          )
          .order('due_date', ascending: true);
      final parsed = (rows as List<dynamic>)
          .map(
            (e) => FeeInvoice.fromSupabase(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList();
      if (!mounted) return;
      setState(() {
        _invoices = parsed.isEmpty ? FeeSamples.fallback : parsed;
        _usingSample = parsed.isEmpty;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _invoices = FeeSamples.fallback;
        _usingSample = true;
        _loading = false;
      });
    }
  }

  String _formatInr(double value) => '₹${value.toStringAsFixed(0)}';

  (String label, Color fg, Color bg) _statusStyle(FeeInvoice invoice) {
    if (invoice.isPaid) {
      return ('Paid', AppTheme.successFg, AppTheme.successBg);
    }
    if (invoice.status == 'overdue') {
      return ('Overdue', AppTheme.errorFg, AppTheme.errorBg);
    }
    if (invoice.status == 'partial') {
      return ('Partial', AppTheme.warningFg, AppTheme.warningBg);
    }
    return ('Due', AppTheme.warningFg, AppTheme.warningBg);
  }

  @override
  Widget build(BuildContext context) {
    final totalBalance = _invoices.fold<double>(0, (s, i) => s + i.balance);
    final totalPaid = _invoices.fold<double>(0, (s, i) => s + i.amountPaid);

    return Scaffold(
      appBar: AppBar(title: const Text('Fees & Receipts')),
      body: _loading
          ? ListView(
              padding: const EdgeInsets.all(20),
              children: const [
                CollegeSkeletonBox(height: 140, radius: 22),
                SizedBox(height: 16),
                CollegeSkeletonBox(height: 92, radius: 16),
              ],
            )
          : RefreshIndicator(
              onRefresh: _loadInvoices,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                children: [
                  CollegeHeroCard(
                    eyebrow: 'TOTAL BALANCE DUE',
                    title: _formatInr(totalBalance),
                    subtitle: '${_formatInr(totalPaid)} paid this academic term',
                    action: CollegeStatusPill(
                      label: totalBalance <= 0 ? 'All Cleared' : 'Payment Pending',
                      fg: totalBalance <= 0
                          ? AppTheme.successFg
                          : AppTheme.warningFg,
                      bg: totalBalance <= 0
                          ? AppTheme.successBg
                          : AppTheme.warningBg,
                    ),
                  ),
                  if (_usingSample) ...[
                    const SizedBox(height: 10),
                    const Text(
                      'Showing sample fee invoices until billing records are posted.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  Text(
                    'Invoices',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  for (final invoice in _invoices) ...[
                    Builder(
                      builder: (context) {
                        final badge = _statusStyle(invoice);
                        return CollegeModuleCard(
                          icon: invoice.isPaid
                              ? Icons.receipt_long_rounded
                              : Icons.account_balance_wallet_outlined,
                          title: invoice.title,
                          preview:
                              'Due ${_formatInr(invoice.amountDue)} · '
                              'Paid ${_formatInr(invoice.amountPaid)}\n'
                              'Due date: ${invoice.dueDate}',
                          iconBg: invoice.isPaid
                              ? AppTheme.successBg
                              : AppTheme.warningBg,
                          iconColor: invoice.isPaid
                              ? AppTheme.successFg
                              : AppTheme.warningFg,
                          trailingBadge: CollegeStatusPill(
                            label: badge.$1,
                            fg: badge.$2,
                            bg: badge.$3,
                          ),
                          onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                invoice.receiptUrl != null
                                    ? 'Receipt available for ${invoice.title}.'
                                    : '${invoice.title} (${invoice.invoiceNumber ?? 'Invoice'}) — Balance ${_formatInr(invoice.balance)}.',
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
              ),
            ),
    );
  }
}
