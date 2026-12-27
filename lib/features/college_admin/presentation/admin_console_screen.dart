import 'package:flutter/material.dart';

import '../../../core/data/campus_live_store.dart';
import '../../../core/modules/module_repository.dart';
import '../../../core/supabase/supabase_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/college_ui.dart';
import 'class_roster_admin_screen.dart';
import 'module_manager_screen.dart';

/// Admin Console with live Overview metrics, Role Manager, and Feature Flags.
class AdminConsoleScreen extends StatefulWidget {
  final ModuleRepository? repository;

  const AdminConsoleScreen({super.key, this.repository});

  @override
  State<AdminConsoleScreen> createState() => _AdminConsoleScreenState();
}

class _AdminConsoleScreenState extends State<AdminConsoleScreen> {
  final CampusLiveStore _store = CampusLiveStore.instance;
  bool _loading = true;
  int _moduleCount = 16;
  int _userCount = 0;
  List<Map<String, dynamic>> _roles = [
    {'key': 'student', 'display_name': 'Student', 'is_system': true},
    {'key': 'faculty', 'display_name': 'Faculty', 'is_system': true},
    {'key': 'admin', 'display_name': 'Admin', 'is_system': true},
    {'key': 'hod', 'display_name': 'HOD', 'is_system': false},
    {'key': 'librarian', 'display_name': 'Librarian', 'is_system': false},
    {'key': 'accountant', 'display_name': 'Accountant', 'is_system': false},
  ];
  List<Map<String, dynamic>> _flags = [
    {
      'key': 'dark_mode',
      'enabled': true,
      'description': 'Burgundy dark theme toggle',
    },
    {
      'key': 'qr_attendance',
      'enabled': true,
      'description': 'QR-based classroom attendance check-in',
    },
    {
      'key': 'online_fee_payments',
      'enabled': false,
      'description': 'Enable live payment gateway checkout',
    },
    {
      'key': 'ai_assistant',
      'enabled': true,
      'description': 'Campus AI FAQ & Assistant chat',
    },
  ];

  @override
  void initState() {
    super.initState();
    _store.addListener(_onStoreUpdate);
    _load();
  }

  void _onStoreUpdate() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _store.removeListener(_onStoreUpdate);
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final client = SupabaseService.client;
    if (client == null) {
      if (!mounted) return;
      setState(() => _loading = false);
      return;
    }

    try {
      final results = await Future.wait([
        client.from(CollegeTables.roles).select('key, display_name, is_system').order('key'),
        client.from(CollegeTables.featureFlags).select('key, enabled, description').order('key'),
        client.from(CollegeTables.appModules).select('id'),
        client.from(CollegeTables.profiles).select('id'),
      ]);
      if (!mounted) return;
      setState(() {
        _roles = List<Map<String, dynamic>>.from(results[0] as List);
        _flags = List<Map<String, dynamic>>.from(results[1] as List);
        _moduleCount = (results[2] as List).length;
        _userCount = (results[3] as List).length;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _toggleFlag(Map<String, dynamic> flag, bool enabled) async {
    final idx = _flags.indexWhere((f) => f['key'] == flag['key']);
    if (idx != -1) {
      setState(() => _flags[idx]['enabled'] = enabled);
    }
    final client = SupabaseService.client;
    if (client == null) return;
    try {
      await client
          .from(CollegeTables.featureFlags)
          .update({'enabled': enabled})
          .eq('key', flag['key']);
      await SupabaseService.logAudit(
        action: 'feature_flag.updated',
        entityType: 'feature_flags',
        entityId: flag['key'] as String?,
        metadata: {'enabled': enabled},
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update flag: $e')),
      );
    }
  }

  Future<void> _addRole() async {
    final nameCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Create custom role'),
        content: TextField(
          controller: nameCtrl,
          decoration: const InputDecoration(
            labelText: 'Role display name',
            hintText: 'e.g. Hostel Warden',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    final display = nameCtrl.text.trim();
    nameCtrl.dispose();
    if (ok != true || display.isEmpty || !mounted) return;
    final key = display
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    if (key.isEmpty) return;

    setState(() {
      _roles.add({'key': key, 'display_name': display, 'is_system': false});
    });

    final client = SupabaseService.client;
    if (client != null) {
      try {
        await client.from(CollegeTables.roles).insert({
          'key': key,
          'display_name': display,
          'is_system': false,
        });
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save role in Supabase: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final c = CollegeColors.of(context);

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Admin Console'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Overview'),
              Tab(text: 'Roles'),
              Tab(text: 'Flags'),
            ],
          ),
        ),
        body: _loading
            ? ListView(
                padding: const EdgeInsets.all(16),
                children: const [CollegeSkeletonBox(height: 110)],
              )
            : TabBarView(
                children: [
                  RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: CollegeStatTile(
                                label: 'Modules',
                                value: '$_moduleCount',
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: CollegeStatTile(
                                label: 'Users',
                                value: '$_userCount',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: CollegeStatTile(
                                label: 'Assignments',
                                value: '${_store.assignments.length}',
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: CollegeStatTile(
                                label: 'Quizzes',
                                value: '${_store.quizzes.length}',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        CollegeModuleCard(
                          icon: Icons.groups_outlined,
                          title: 'Classes, Faculty & Roster',
                          preview:
                              'Create classes, assign teachers & import student/faculty email roster CSV',
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const ClassRosterAdminScreen(),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        CollegeModuleCard(
                          icon: Icons.tune_rounded,
                          title: 'Module Manager',
                          preview:
                              'Add, edit, toggle, reorder & role-gate app modules live',
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => ModuleManagerScreen(
                                repository: widget.repository,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  ListView(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                    children: [
                      Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton.icon(
                          onPressed: _addRole,
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('Add role'),
                        ),
                      ),
                      const SizedBox(height: 12),
                      for (final r in _roles) ...[
                        CollegeModuleCard(
                          icon: Icons.verified_user_outlined,
                          title: (r['display_name'] as String?) ?? '',
                          preview: 'Key: ${r['key']}',
                          trailingBadge: CollegeStatusPill(
                            label: (r['is_system'] == true) ? 'System' : 'Custom',
                            fg: (r['is_system'] == true)
                                ? c.warningFg
                                : c.infoFg,
                            bg: (r['is_system'] == true)
                                ? c.warningBg
                                : c.infoBg,
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                    ],
                  ),
                  ListView(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                    children: [
                      Material(
                        color: scheme.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(color: c.borderSubtle),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          children: [
                            for (var i = 0; i < _flags.length; i++) ...[
                              if (i > 0) const Divider(),
                              SwitchListTile(
                                title: Text(_flags[i]['key'] as String),
                                subtitle: Text(
                                  (_flags[i]['description'] as String?) ?? '',
                                ),
                                value: _flags[i]['enabled'] == true,
                                onChanged: (v) => _toggleFlag(_flags[i], v),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
      ),
    );
  }
}
