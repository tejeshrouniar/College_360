import 'package:flutter/material.dart';

import '../../../core/supabase/supabase_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/college_ui.dart';
import '../domain/college_notice.dart';

class NoticesScreen extends StatefulWidget {
  final List<CollegeNotice>? initialNotices;

  const NoticesScreen({super.key, this.initialNotices});

  @override
  State<NoticesScreen> createState() => _NoticesScreenState();
}

class _NoticesScreenState extends State<NoticesScreen> {
  List<CollegeNotice> _notices = const [];
  bool _loading = true;
  bool _usingSample = false;
  String _selectedCategory = 'all';

  @override
  void initState() {
    super.initState();
    if (widget.initialNotices != null) {
      _notices = widget.initialNotices!;
      _loading = false;
    } else {
      _loadNotices();
    }
  }

  Future<void> _loadNotices() async {
    setState(() => _loading = true);
    final client = SupabaseService.client;
    if (client == null || client.auth.currentUser == null) {
      if (!mounted) return;
      setState(() {
        _notices = NoticeSamples.fallback;
        _usingSample = true;
        _loading = false;
      });
      return;
    }

    try {
      final rows = await client
          .from(CollegeTables.notices)
          .select('id, title, body, category, is_pinned, published_at')
          .order('is_pinned', ascending: false)
          .order('published_at', ascending: false);
      final parsed = (rows as List<dynamic>)
          .map(
            (e) => CollegeNotice.fromSupabase(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList();
      if (!mounted) return;
      setState(() {
        _notices = parsed.isEmpty ? NoticeSamples.fallback : parsed;
        _usingSample = parsed.isEmpty;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _notices = NoticeSamples.fallback;
        _usingSample = true;
        _loading = false;
      });
    }
  }

  void _openDetail(CollegeNotice notice) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppTheme.card,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CollegeStatusPill(
              label: notice.category.toUpperCase(),
              fg: AppTheme.burgundyPrimary,
              bg: AppTheme.burgundySoft,
            ),
            const SizedBox(height: 12),
            Text(
              notice.title,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 6),
            Text(
              'Published ${notice.formattedDate}',
              style: const TextStyle(
                fontSize: 12,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              notice.body,
              style: const TextStyle(
                fontSize: 15,
                height: 1.55,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: CollegeOneLineButton(
                label: 'Close',
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final categories = ['all', 'exam', 'academic', 'fees', 'event', 'general'];
    final filtered = _selectedCategory == 'all'
        ? _notices
        : _notices.where((n) => n.category == _selectedCategory).toList();
    final pinned = filtered.where((n) => n.isPinned).firstOrNull;

    return Scaffold(
      appBar: AppBar(title: const Text('Notices')),
      body: _loading
          ? ListView(
              padding: const EdgeInsets.all(20),
              children: const [
                CollegeSkeletonBox(height: 120, radius: 18),
                SizedBox(height: 12),
                CollegeSkeletonBox(height: 92, radius: 16),
              ],
            )
          : RefreshIndicator(
              onRefresh: _loadNotices,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                children: [
                  if (pinned != null) ...[
                    CollegeQuoteBlock(
                      quote: pinned.title,
                      author: 'Pinned · ${pinned.formattedDate}',
                    ),
                    const SizedBox(height: 14),
                  ],
                  SizedBox(
                    height: 42,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: categories.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final cat = categories[index];
                        final selected = cat == _selectedCategory;
                        return ChoiceChip(
                          label: Text(
                            cat[0].toUpperCase() + cat.substring(1),
                          ),
                          selected: selected,
                          onSelected: (_) =>
                              setState(() => _selectedCategory = cat),
                          selectedColor: AppTheme.burgundySoft,
                        );
                      },
                    ),
                  ),
                  if (_usingSample) ...[
                    const SizedBox(height: 10),
                    const Text(
                      'Showing sample circulars until notices are published.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  if (filtered.isEmpty)
                    const CollegeModuleCard(
                      icon: Icons.mark_email_read_outlined,
                      title: 'No notices here yet',
                      preview: 'Try another category or pull down to refresh.',
                    )
                  else
                    for (final notice in filtered) ...[
                      CollegeModuleCard(
                        icon: notice.isPinned
                            ? Icons.push_pin_rounded
                            : Icons.campaign_rounded,
                        title: notice.title,
                        preview: '${notice.formattedDate} · ${notice.body}',
                        trailingBadge: CollegeStatusPill(
                          label: notice.category.toUpperCase(),
                          fg: notice.category == 'urgent'
                              ? AppTheme.errorFg
                              : AppTheme.burgundyPrimary,
                          bg: notice.category == 'urgent'
                              ? AppTheme.errorBg
                              : AppTheme.burgundySoft,
                        ),
                        onTap: () => _openDetail(notice),
                      ),
                      const SizedBox(height: 12),
                    ],
                ],
              ),
            ),
    );
  }
}
