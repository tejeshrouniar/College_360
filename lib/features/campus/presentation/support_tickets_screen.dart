import 'package:flutter/material.dart';

import '../../../core/supabase/supabase_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/college_ui.dart';

/// Campus Support / Grievance Tickets synced from `public.support_tickets`.
class SupportTicketsScreen extends StatefulWidget {
  const SupportTicketsScreen({super.key});

  @override
  State<SupportTicketsScreen> createState() => _SupportTicketsScreenState();
}

class _SupportTicketsScreenState extends State<SupportTicketsScreen> {
  List<Map<String, String>> _tickets = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final client = SupabaseService.client;
    if (client == null || client.auth.currentUser == null) {
      if (!mounted) return;
      setState(() {
        _tickets = [
          {
            'title': 'Wi-Fi drop in Hostel Block B',
            'category': 'tech',
            'status': 'in_progress',
            'date': '25 Dec 2026',
          },
          {
            'title': 'Fee receipt name correction',
            'category': 'fees',
            'status': 'open',
            'date': '26 Dec 2026',
          },
        ];
        _loading = false;
      });
      return;
    }

    try {
      final rows = await client
          .from(CollegeTables.supportTickets)
          .select('title, category, status, created_at')
          .order('created_at', ascending: false);
      final list = (rows as List<dynamic>).map((r) {
        final m = Map<String, dynamic>.from(r as Map);
        return {
          'title': (m['title'] as String?) ?? 'Ticket',
          'category': (m['category'] as String?) ?? 'general',
          'status': (m['status'] as String?) ?? 'open',
          'date': ((m['created_at'] as String?) ?? '').split('T').first,
        };
      }).toList();
      if (!mounted) return;
      setState(() {
        _tickets = list;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _createTicket() async {
    final result = await showModalBottomSheet<
        ({String category, String title, String desc})>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _NewTicketSheet(),
    );
    if (result == null || result.title.isEmpty || !mounted) return;

    final client = SupabaseService.client;
    final uid = client?.auth.currentUser?.id;
    if (client != null && uid != null) {
      try {
        await client.from(CollegeTables.supportTickets).insert({
          'created_by': uid,
          'category': result.category,
          'title': result.title,
          'description': result.desc.isEmpty ? result.title : result.desc,
        });
        await _load();
        return;
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not send your request: $e')),
        );
        return;
      }
    }

    setState(() {
      _tickets.insert(0, {
        'title': result.title,
        'category': result.category,
        'status': 'open',
        'date': 'Today',
      });
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Request added — we will look into it.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = CollegeColors.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Support Tickets')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createTicket,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Ticket'),
      ),
      body: _loading
          ? ListView(
              padding: const EdgeInsets.all(16),
              children: const [CollegeSkeletonBox(height: 82)],
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                children: [
                  if (_tickets.isEmpty)
                    const CollegeModuleCard(
                      icon: Icons.support_agent_outlined,
                      title: 'No open tickets',
                      preview: 'Raise a grievance or IT request anytime.',
                    )
                  else
                    for (final t in _tickets) ...[
                      CollegeModuleCard(
                        icon: Icons.confirmation_number_outlined,
                        title: t['title'] ?? 'Ticket',
                        preview:
                            '${(t['category'] ?? '').toUpperCase()} · ${t['date'] ?? ''}',
                        trailingBadge: CollegeStatusPill(
                          label: (t['status'] ?? 'open').replaceAll('_', ' '),
                          fg: t['status'] == 'resolved'
                              ? c.successFg
                              : t['status'] == 'in_progress'
                                  ? c.infoFg
                                  : c.warningFg,
                          bg: t['status'] == 'resolved'
                              ? c.successBg
                              : t['status'] == 'in_progress'
                                  ? c.infoBg
                                  : c.warningBg,
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                ],
              ),
            ),
    );
  }
}

class _NewTicketSheet extends StatefulWidget {
  const _NewTicketSheet();

  @override
  State<_NewTicketSheet> createState() => _NewTicketSheetState();
}

class _NewTicketSheetState extends State<_NewTicketSheet> {
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  String _category = 'academic';

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        4,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Ask for help', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _category,
            decoration: const InputDecoration(labelText: 'What is this about?'),
            items: const [
              DropdownMenuItem(value: 'academic', child: Text('Classes & Exams')),
              DropdownMenuItem(value: 'fees', child: Text('Fees & Receipts')),
              DropdownMenuItem(value: 'attendance', child: Text('Attendance')),
              DropdownMenuItem(value: 'hostel', child: Text('Hostel')),
              DropdownMenuItem(value: 'tech', child: Text('App or Wi-Fi')),
            ],
            onChanged: (v) => setState(() => _category = v ?? _category),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _titleCtrl,
            decoration: const InputDecoration(labelText: 'Short summary'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _descCtrl,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Tell us more'),
          ),
          const SizedBox(height: 16),
          CollegeOneLineButton(
            label: 'Send request',
            onPressed: () => Navigator.pop(
              context,
              (
                category: _category,
                title: _titleCtrl.text.trim(),
                desc: _descCtrl.text.trim(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
