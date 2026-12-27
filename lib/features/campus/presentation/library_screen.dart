import 'package:flutter/material.dart';

import '../../../core/supabase/supabase_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/college_ui.dart';

/// Library Loans & Due Dates screen synced from `public.library_loans`.
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  List<Map<String, String>> _loans = const [];
  bool _loading = true;

  static const _sample = [
    {
      'title': 'Operating System Concepts',
      'author': 'Silberschatz, Galvin & Gagne',
      'due': '08 Jan 2027',
      'status': 'issued',
    },
    {
      'title': 'Introduction to Algorithms',
      'author': 'CLRS (4th Ed.)',
      'due': '24 Dec 2026',
      'status': 'overdue',
    },
    {
      'title': 'Clean Architecture',
      'author': 'Robert C. Martin',
      'due': 'Returned 12 Dec 2026',
      'status': 'returned',
    },
  ];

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
        _loans = _sample;
        _loading = false;
      });
      return;
    }

    try {
      final rows = await client
          .from(CollegeTables.libraryLoans)
          .select('book_title, author, due_date, status')
          .order('due_date', ascending: true);
      final parsed = (rows as List<dynamic>).map((r) {
        final m = Map<String, dynamic>.from(r as Map);
        return {
          'title': (m['book_title'] as String?) ?? 'Book',
          'author': (m['author'] as String?) ?? '',
          'due': (m['due_date'] as String?) ?? '',
          'status': (m['status'] as String?) ?? 'issued',
        };
      }).toList();
      if (!mounted) return;
      setState(() {
        _loans = parsed.isEmpty ? _sample : parsed;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loans = _sample;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = CollegeColors.of(context);
    final activeCount =
        _loans.where((l) => l['status'] != 'returned').length;
    final overdueCount =
        _loans.where((l) => l['status'] == 'overdue').length;

    return Scaffold(
      appBar: AppBar(title: const Text('Library')),
      body: _loading
          ? ListView(
              padding: const EdgeInsets.all(16),
              children: const [CollegeSkeletonBox(height: 82)],
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: CollegeStatTile(
                          label: 'Borrowed',
                          value: '$activeCount',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: CollegeStatTile(
                          label: 'Overdue',
                          value: '$overdueCount',
                          valueColor:
                              overdueCount > 0 ? c.errorFg : c.successFg,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  for (final loan in _loans) ...[
                    Builder(
                      builder: (context) {
                        final st = loan['status'] ?? 'issued';
                        return CollegeModuleCard(
                          icon: Icons.menu_book_outlined,
                          title: loan['title'] ?? 'Book',
                          preview: '${loan['author']} · ${loan['due']}',
                          trailingBadge: CollegeStatusPill(
                            label: st[0].toUpperCase() + st.substring(1),
                            fg: st == 'overdue'
                                ? c.errorFg
                                : st == 'returned'
                                    ? c.successFg
                                    : c.infoFg,
                            bg: st == 'overdue'
                                ? c.errorBg
                                : st == 'returned'
                                    ? c.successBg
                                    : c.infoBg,
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              ),
            ),
    );
  }
}
