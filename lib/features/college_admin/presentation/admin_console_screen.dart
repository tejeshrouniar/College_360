import 'package:flutter/material.dart';

import '../../../core/data/campus_live_store.dart';
import '../../../core/location/campus_geofence.dart';
import '../../../core/modules/module_repository.dart';
import '../../../core/supabase/supabase_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/college_ui.dart';
import '../../campus/presentation/academic_calendar_screen.dart';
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
  double _storageUsedMb = 0;
  int _storageFiles = 0;
  bool _cleaningStorage = false;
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
    CampusGeofenceStore.instance.addListener(_onStoreUpdate);
    CampusGeofenceStore.instance.load();
    _load();
  }

  void _onStoreUpdate() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _store.removeListener(_onStoreUpdate);
    CampusGeofenceStore.instance.removeListener(_onStoreUpdate);
    super.dispose();
  }

  Future<void> _editCampusGeofence() async {
    final geo = CampusGeofenceStore.instance;
    final current = geo.config;
    final nameCtrl = TextEditingController(text: current.campusName);
    final urlCtrl = TextEditingController(
      text: current.mapsUrl.isNotEmpty
          ? current.mapsUrl
          : (current.hasCoordinates
              ? '${current.latitude}, ${current.longitude}'
              : ''),
    );
    final radiusCtrl = TextEditingController(
      text: current.radiusMeters.round().toString(),
    );
    bool enabled = current.enabled;
    ({double lat, double lng})? parsed = current.hasCoordinates
        ? (lat: current.latitude!, lng: current.longitude!)
        : null;

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setModal) => AlertDialog(
          title: const Text('Campus location & geofence'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Enforce 1 km check-in'),
                  subtitle: const Text(
                    'Faculty can only mark attendance inside the radius.',
                  ),
                  value: enabled,
                  onChanged: (v) => setModal(() => enabled = v),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Campus name'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: urlCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Google Maps link or lat, lng',
                    hintText: 'https://www.google.com/maps/@21.2514,81.6296,17z',
                  ),
                  onChanged: (v) => setModal(
                    () => parsed = parseGoogleMapsCoordinates(v),
                  ),
                ),
                const SizedBox(height: 6),
                if (parsed != null)
                  Text(
                    'Detected: ${parsed!.lat.toStringAsFixed(5)}, ${parsed!.lng.toStringAsFixed(5)}',
                    style: TextStyle(
                      fontSize: 12,
                      color: CollegeColors.of(context).successFg,
                      fontWeight: FontWeight.w600,
                    ),
                  )
                else if (isShortGoogleMapsUrl(urlCtrl.text))
                  Text(
                    'Short maps.app.goo.gl link detected. Open it in browser and paste the full URL with @lat,lng (or raw lat, lng).',
                    style: TextStyle(
                      fontSize: 12,
                      color: CollegeColors.of(context).warningFg,
                    ),
                  )
                else if (urlCtrl.text.trim().isNotEmpty)
                  Text(
                    'Could not read coordinates yet. Paste a full Google Maps URL or "lat, lng".',
                    style: TextStyle(
                      fontSize: 12,
                      color: CollegeColors.of(context).errorFg,
                    ),
                  ),
                const SizedBox(height: 10),
                TextField(
                  controller: radiusCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Allowed radius (meters)',
                    helperText: 'Default: 1000 m (1 km)',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    final rawUrl = urlCtrl.text.trim();
    final coords = parseGoogleMapsCoordinates(rawUrl);
    final name = nameCtrl.text.trim().isEmpty
        ? 'Main Campus'
        : nameCtrl.text.trim();
    final radius = (double.tryParse(radiusCtrl.text.trim()) ?? 1000)
        .clamp(50, 20000)
        .toDouble();

    disposeAfterRouteExit([nameCtrl, urlCtrl, radiusCtrl]);

    if (saved != true || !mounted) return;
    if (enabled && coords == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Paste a full Google Maps link with coordinates (or lat, lng) before enabling.',
          ),
        ),
      );
      return;
    }

    final synced = await geo.save(
      CampusGeofenceConfig(
        enabled: enabled,
        campusName: name,
        mapsUrl: rawUrl,
        latitude: coords?.lat,
        longitude: coords?.lng,
        radiusMeters: radius,
      ),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          synced
              ? 'Campus geofence saved to Supabase (${formatDistance(radius)}).'
              : 'Campus geofence saved locally (${formatDistance(radius)}).',
        ),
      ),
    );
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
      try {
        final usage = await client.rpc('get_storage_usage_summary');
        if (usage is Map && mounted) {
          setState(() {
            _storageUsedMb = (usage['used_mb'] as num?)?.toDouble() ?? 0;
            _storageFiles = (usage['file_count'] as num?)?.toInt() ?? 0;
          });
        }
      } catch (_) {}
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _runStorageCleanup() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Run semester storage cleanup?'),
        content: const Text(
          'This deletes assignment & notice files older than 180 days from Supabase Storage to keep the 1 GB free plan healthy. Student grades & scores are preserved.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clean up'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    setState(() => _cleaningStorage = true);
    final client = SupabaseService.client;
    if (client == null || client.auth.currentUser == null) {
      setState(() => _cleaningStorage = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Connect Supabase to run live storage cleanup.'),
        ),
      );
      return;
    }
    try {
      final res = await client.rpc(
        'cleanup_expired_storage_records',
        params: {'p_retention_days': 180},
      );
      final deleted =
          res is Map ? (res['deleted_files'] as num?)?.toInt() ?? 0 : 0;
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Cleanup complete: removed $deleted expired file(s).'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Cleanup failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _cleaningStorage = false);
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
    disposeAfterRouteExit([nameCtrl]);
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
                          icon: Icons.location_on_outlined,
                          title: 'Campus Location (Geofence)',
                          preview: CampusGeofenceStore.instance.config.isActive
                              ? '${CampusGeofenceStore.instance.config.campusName} · Active (${formatDistance(CampusGeofenceStore.instance.config.radiusMeters)})'
                              : 'Paste a Google Maps link to enforce 1 km faculty check-in',
                          trailingBadge: CollegeStatusPill(
                            label: CampusGeofenceStore.instance.config.isActive
                                ? 'On'
                                : 'Off',
                            fg: CampusGeofenceStore.instance.config.isActive
                                ? c.successFg
                                : c.warningFg,
                            bg: CampusGeofenceStore.instance.config.isActive
                                ? c.successBg
                                : c.warningBg,
                          ),
                          onTap: _editCampusGeofence,
                        ),
                        const SizedBox(height: 10),
                        CollegeModuleCard(
                          icon: Icons.event_outlined,
                          title: 'Holidays & Exam Dates',
                          preview:
                              'Upload or CSV-import the semester holiday & exam schedule for everyone',
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const AcademicCalendarScreen(
                                userRole: 'admin',
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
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
                          icon: Icons.cleaning_services_outlined,
                          title: 'Storage & Auto-Cleanup (1 GB Free)',
                          preview:
                              '$_storageUsedMb / 1024 MB used ($_storageFiles files) · Auto-deletes 180+ day assignments & notices (keeps grades)',
                          trailingBadge: CollegeStatusPill(
                            label: _cleaningStorage ? 'Cleaning' : 'Clean',
                            fg: c.infoFg,
                            bg: c.infoBg,
                          ),
                          onTap: _cleaningStorage ? null : _runStorageCleanup,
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
                          borderRadius: BorderRadius.circular(8),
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
