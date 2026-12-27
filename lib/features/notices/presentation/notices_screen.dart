import 'package:flutter/material.dart';

import '../../../core/data/academic_models.dart';
import '../../../core/data/campus_live_store.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/college_ui.dart';
import '../domain/college_notice.dart';

/// Live Notices & Circulars screen backed by [CampusLiveStore]
/// (Supabase Realtime + instant local optimistic updates).
class NoticesScreen extends StatefulWidget {
  final List<CollegeNotice>? initialNotices;
  final bool canManage;
  final String userRole;
  final String? userEmail;

  const NoticesScreen({
    super.key,
    this.initialNotices,
    this.canManage = false,
    this.userRole = 'student',
    this.userEmail,
  });

  @override
  State<NoticesScreen> createState() => _NoticesScreenState();
}

class _NoticesScreenState extends State<NoticesScreen> {
  final CampusLiveStore _store = CampusLiveStore.instance;
  String _selectedCategory = 'all';

  @override
  void initState() {
    super.initState();
    _store.addListener(_onStoreUpdate);
    if (widget.initialNotices == null) {
      _store.ensureStarted();
    }
  }

  void _onStoreUpdate() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _store.removeListener(_onStoreUpdate);
    super.dispose();
  }

  Future<void> _openComposer() async {
    final assigned = CampusDirectoryStore.instance.assignmentsFor(
      role: widget.userRole,
      email: widget.userEmail,
    );
    final isFaculty = widget.userRole == 'faculty';
    final targetOptions = <String>[
      if (!isFaculty) 'ALL · Entire Campus',
      for (final a in assigned) '${a.classCode} · ${a.courseCode}',
    ];

    final payload = await showModalBottomSheet<
        ({String target, String category, String title, String body, bool pinned})>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _NoticeComposerSheet(
        isFaculty: isFaculty,
        targetOptions: targetOptions,
      ),
    );
    if (payload == null || payload.title.isEmpty || !mounted) return;
    final prefix = payload.target.startsWith('ALL')
        ? ''
        : '[${payload.target.split(' · ').first}] ';
    _store.publishNotice(
      title: '$prefix${payload.title}',
      body: payload.body.isEmpty ? payload.title : payload.body,
      category: payload.category,
      isPinned: payload.pinned,
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Notice "${payload.title}" posted live.')),
    );
  }

  void _openDetail(CollegeNotice notice) {
    final c = CollegeColors.of(context);
    final scheme = Theme.of(context).colorScheme;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: scheme.surface,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CollegeStatusPill(
              label: notice.category.toUpperCase(),
              fg: c.infoFg,
              bg: c.infoBg,
            ),
            const SizedBox(height: 12),
            Text(
              notice.title,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 6),
            Text(
              'Published ${notice.formattedDate}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            Text(
              notice.body,
              style: Theme.of(context).textTheme.bodyLarge,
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
    final c = CollegeColors.of(context);
    final notices = widget.initialNotices ?? _store.notices;
    final categories = ['all', 'exam', 'academic', 'fees', 'event', 'general'];
    final filtered = _selectedCategory == 'all'
        ? notices
        : notices.where((n) => n.category == _selectedCategory).toList();
    final pinned = filtered.where((n) => n.isPinned).firstOrNull;

    return Scaffold(
      appBar: AppBar(title: const Text('Notices')),
      floatingActionButton: widget.canManage
          ? FloatingActionButton.extended(
              onPressed: _openComposer,
              icon: const Icon(Icons.campaign_outlined),
              label: const Text('Post Notice'),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: _store.refreshNotices,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
          children: [
            if (pinned != null) ...[
              CollegeQuoteBlock(
                quote: pinned.title,
                author: 'Pinned · ${pinned.formattedDate}',
                onTap: () => _openDetail(pinned),
              ),
              const SizedBox(height: 14),
            ],
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: categories.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final cat = categories[index];
                  final selected = cat == _selectedCategory;
                  return ChoiceChip(
                    label: Text(cat[0].toUpperCase() + cat.substring(1)),
                    selected: selected,
                    onSelected: (_) => setState(() => _selectedCategory = cat),
                  );
                },
              ),
            ),
            const SizedBox(height: 14),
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
                    fg: notice.category == 'urgent' ? c.errorFg : c.infoFg,
                    bg: notice.category == 'urgent' ? c.errorBg : c.infoBg,
                  ),
                  onTap: () => _openDetail(notice),
                ),
                const SizedBox(height: 10),
              ],
          ],
        ),
      ),
    );
  }
}

class _NoticeComposerSheet extends StatefulWidget {
  final bool isFaculty;
  final List<String> targetOptions;

  const _NoticeComposerSheet({
    required this.isFaculty,
    required this.targetOptions,
  });

  @override
  State<_NoticeComposerSheet> createState() => _NoticeComposerSheetState();
}

class _NoticeComposerSheetState extends State<_NoticeComposerSheet> {
  final _titleCtrl = TextEditingController();
  final _bodyCtrl = TextEditingController();
  String _category = 'academic';
  bool _pinned = false;
  late String _selectedTarget;

  @override
  void initState() {
    super.initState();
    _selectedTarget = widget.targetOptions.isNotEmpty
        ? widget.targetOptions.first
        : 'ALL · Entire Campus';
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _bodyCtrl.dispose();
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
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Post notice', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _selectedTarget,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: widget.isFaculty
                    ? 'Target Assigned Class'
                    : 'Target Audience',
              ),
              items: [
                for (final t in widget.targetOptions)
                  DropdownMenuItem(value: t, child: Text(t)),
              ],
              onChanged: (v) =>
                  setState(() => _selectedTarget = v ?? _selectedTarget),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _category,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Category'),
              items: const [
                DropdownMenuItem(value: 'academic', child: Text('Academic')),
                DropdownMenuItem(value: 'exam', child: Text('Exam')),
                DropdownMenuItem(value: 'fees', child: Text('Fees')),
                DropdownMenuItem(value: 'event', child: Text('Event')),
                DropdownMenuItem(value: 'general', child: Text('General')),
              ],
              onChanged: (v) => setState(() => _category = v ?? _category),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(labelText: 'Headline'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _bodyCtrl,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Message'),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Pin to top of Notices & Today'),
              value: _pinned,
              onChanged: (v) => setState(() => _pinned = v ?? false),
            ),
            const SizedBox(height: 8),
            CollegeOneLineButton(
              label: 'Broadcast notice',
              onPressed: () => Navigator.pop(
                context,
                (
                  target: _selectedTarget,
                  category: _category,
                  title: _titleCtrl.text.trim(),
                  body: _bodyCtrl.text.trim(),
                  pinned: _pinned,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
