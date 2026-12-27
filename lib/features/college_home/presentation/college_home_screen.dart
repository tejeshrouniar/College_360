import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/data/academic_models.dart';
import '../../../core/data/campus_live_store.dart';
import '../../../core/modules/module_definition.dart';
import '../../../core/modules/module_registry.dart';
import '../../../core/modules/module_repository.dart';
import '../../../core/supabase/supabase_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/college_ui.dart';
import '../../academics/presentation/assignments_screen.dart';
import '../../academics/presentation/exam_form_screen.dart';
import '../../academics/presentation/exams_screen.dart';
import '../../academics/presentation/feedback_screen.dart';
import '../../attendance/presentation/attendance_screen.dart';
import '../../campus/presentation/academic_calendar_screen.dart';
import '../../campus/presentation/directory_screen.dart';
import '../../campus/presentation/events_screen.dart';
import '../../campus/presentation/library_screen.dart';
import '../../campus/presentation/support_tickets_screen.dart';
import '../../college_admin/presentation/admin_console_screen.dart';
import '../../college_admin/presentation/class_roster_admin_screen.dart';
import '../../college_admin/presentation/module_manager_screen.dart';
import '../../digital_id/presentation/digital_id_screen.dart';
import '../../faculty/presentation/faculty_attendance_screen.dart';
import '../../faculty/presentation/staff_attendance_screen.dart';
import '../../fees/presentation/fees_screen.dart';
import '../../notices/domain/college_notice.dart';
import '../../notices/presentation/notices_screen.dart';
import '../../settings/presentation/college_settings_screen.dart';
import '../../timetable/presentation/timetable_screen.dart';

/// Clean 4-tab College 360 hub (Today · Academics · Campus · Profile).
///
/// Connects every iCloudEMS-parity and College 360 module via [ModuleRegistry],
/// supports light & dark mode, and adapts cleanly for Student, Faculty & Admin.
class CollegeHomeScreen extends StatefulWidget {
  final String userRole; // student | faculty | admin | custom role key
  final String userName;
  final String? userEmail;
  final ModuleRepository? repository;
  final VoidCallback? onLogout;

  const CollegeHomeScreen({
    super.key,
    this.userRole = 'student',
    this.userName = 'Student',
    this.userEmail,
    this.repository,
    this.onLogout,
  });

  @override
  State<CollegeHomeScreen> createState() => _CollegeHomeScreenState();
}

class _CollegeHomeScreenState extends State<CollegeHomeScreen> {
  final CampusLiveStore _liveStore = CampusLiveStore.instance;
  late final ModuleRepository _repository;
  List<ModuleDefinition> _modules = const [];
  bool _loading = true;
  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? ModuleRepository();
    _modules = _filterVisible(ModuleRegistry.defaultCatalog);
    _loading = false;
    _liveStore.addListener(_onLiveUpdate);
    _liveStore.ensureStarted();
    _loadModules();
  }

  void _onLiveUpdate() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _liveStore.removeListener(_onLiveUpdate);
    super.dispose();
  }

  static const Set<String> _studentOnlyKeys = {
    'attendance',
    'fees',
    'feedback',
  };

  List<ModuleDefinition> _filterVisible(List<ModuleDefinition> all) =>
      all
          .where((m) {
            if (!m.isEnabled) return false;
            if (widget.userRole == 'admin') {
              return !_studentOnlyKeys.contains(m.moduleKey);
            }
            if (_isFacultyOrAdmin && _studentOnlyKeys.contains(m.moduleKey)) {
              return false;
            }
            return m.allowedRoles.contains(widget.userRole);
          })
          .toList()
        ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

  Future<void> _loadModules() async {
    final list = await _repository.fetchModules();
    if (!mounted) return;
    setState(() {
      _modules = _filterVisible(list);
      _loading = false;
    });
  }

  void _openCommandPalette() {
    showDialog<void>(
      context: context,
      builder: (ctx) {
        String query = '';
        return StatefulBuilder(
          builder: (ctx, setModal) {
            final q = query.trim().toLowerCase();
            final matches = _modules
                .where(
                  (m) =>
                      q.isEmpty ||
                      m.title.toLowerCase().contains(q) ||
                      m.subtitle.toLowerCase().contains(q),
                )
                .toList();
            return AlertDialog(
              title: const Text('Quick Jump (Ctrl+K)'),
              content: SizedBox(
                width: 420,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      autofocus: true,
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.search_rounded),
                        hintText: 'Search modules, exams, notices...',
                      ),
                      onChanged: (v) => setModal(() => query = v),
                    ),
                    const SizedBox(height: 10),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 260),
                      child: matches.isEmpty
                          ? const Padding(
                              padding: EdgeInsets.all(16),
                              child: Text('No matching modules.'),
                            )
                          : ListView.builder(
                              shrinkWrap: true,
                              itemCount: matches.length,
                              itemBuilder: (_, idx) {
                                final m = matches[idx];
                                return ListTile(
                                  dense: true,
                                  leading: Icon(
                                    ModuleRegistry.iconFor(m.iconName),
                                  ),
                                  title: Text(m.title),
                                  subtitle: Text(
                                    m.subtitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  onTap: () {
                                    Navigator.pop(ctx);
                                    _openModule(m);
                                  },
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Close'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CollegeSettingsScreen(
          userName: widget.userName,
          userRole: widget.userRole,
          userEmail: widget.userEmail,
          onLogout: widget.onLogout,
        ),
      ),
    );
  }

  Future<void> _openModule(ModuleDefinition module) async {
    if (module.type != ModuleType.native) {
      await ModuleRegistry.openDynamicModule(context, module);
      return;
    }

    Widget? screen;
    switch (module.moduleKey) {
      case 'timetable':
        screen = const TimetableScreen();
        break;
      case 'attendance':
        final minPct =
            (module.config['min_percent'] as num?)?.toDouble() ?? 75.0;
        screen = AttendanceScreen(targetPercent: minPct);
        break;
      case 'faculty_attendance':
        screen = FacultyAttendanceScreen(
          userRole: widget.userRole,
          userEmail: widget.userEmail,
        );
        break;
      case 'staff_attendance':
        screen = StaffAttendanceScreen(
          userRole: widget.userRole,
          userName: widget.userName,
          userEmail: widget.userEmail,
        );
        break;
      case 'fees':
        screen = const FeesScreen();
        break;
      case 'notices':
        screen = NoticesScreen(
          canManage: _isFacultyOrAdmin,
          userRole: widget.userRole,
          userEmail: widget.userEmail,
        );
        break;
      case 'academic_calendar':
        screen = AcademicCalendarScreen(userRole: widget.userRole);
        break;
      case 'assignments':
        screen = AssignmentsScreen(
          canManage: widget.userRole == 'faculty',
          userRole: widget.userRole,
          userEmail: widget.userEmail,
        );
        break;
      case 'exams':
        screen = widget.userRole == 'admin' || widget.userRole == 'hod'
            ? ExamFormScreen(
                userRole: widget.userRole,
                userName: widget.userName,
                userEmail: widget.userEmail,
              )
            : ExamsScreen(
                userRole: widget.userRole,
                userName: widget.userName,
                userEmail: widget.userEmail,
              );
        break;
      case 'feedback':
        screen = const FeedbackScreen();
        break;
      case 'digital_id':
        screen = DigitalIdScreen(
          fallbackName: widget.userName,
          fallbackRole: widget.userRole,
        );
        break;
      case 'tickets':
        screen = const SupportTicketsScreen();
        break;
      case 'events':
        screen = const EventsScreen();
        break;
      case 'library':
        screen = const LibraryScreen();
        break;
      case 'directory':
        screen = const DirectoryScreen();
        break;
      case 'module_manager':
        screen = ModuleManagerScreen(repository: _repository);
        break;
    }

    if (screen == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${module.title} is enabled and queued for the next rollout.',
          ),
        ),
      );
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => screen!),
    );
    if (module.moduleKey == 'module_manager') {
      await _loadModules();
    }
  }

  ModuleDefinition? _findModule(String key) =>
      _modules.where((m) => m.moduleKey == key).firstOrNull;

  bool get _isFacultyOrAdmin =>
      widget.userRole == 'faculty' ||
      widget.userRole == 'hod' ||
      widget.userRole == 'admin';

  @override
  Widget build(BuildContext context) {
    final titles = ['College 360', 'Academics', 'Campus', 'Profile'];

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.keyK, control: true):
            _openCommandPalette,
        const SingleActivator(LogicalKeyboardKey.keyK, meta: true):
            _openCommandPalette,
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          appBar: AppBar(
            title: Text(titles[_tabIndex]),
            actions: [
              IconButton(
                tooltip: 'Quick jump (Ctrl+K)',
                onPressed: _openCommandPalette,
                icon: const Icon(Icons.search_rounded),
              ),
              IconButton(
                tooltip: 'Settings',
                onPressed: _openSettings,
                icon: const Icon(Icons.settings_outlined),
              ),
            ],
          ),
          body: _loading
              ? ListView(
                  padding: const EdgeInsets.all(16),
                  children: const [
                    CollegeSkeletonBox(height: 112, radius: 14),
                    SizedBox(height: 14),
                    CollegeSkeletonBox(height: 76, radius: 14),
                  ],
                )
              : AnimatedSwitcher(
                  duration: AppMotion.durationOf(context, AppMotion.normal),
                  switchInCurve: AppMotion.curve,
              child: RefreshIndicator(
                key: ValueKey<int>(_tabIndex),
                onRefresh: _loadModules,
                child: switch (_tabIndex) {
                  0 => _buildTodayTab(),
                  1 => _buildCategoryTab(
                      title: 'Academic Tools',
                      emptyText: 'No academic modules are enabled for your role.',
                      modules: _modules
                          .where((m) => m.category == 'academics')
                          .toList(),
                    ),
                  2 => _buildCategoryTab(
                      title: 'Campus & Updates',
                      emptyText: 'No campus modules are enabled for your role.',
                      modules: _modules
                          .where(
                            (m) =>
                                m.category == 'campus' ||
                                (m.category == 'services' &&
                                    m.moduleKey != 'fees' &&
                                    m.moduleKey != 'digital_id'),
                          )
                          .toList(),
                    ),
                  _ => _buildProfileTab(),
                },
              ),
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'Today',
          ),
          NavigationDestination(
            icon: Icon(Icons.school_outlined),
            selectedIcon: Icon(Icons.school_rounded),
            label: 'Academics',
          ),
          NavigationDestination(
            icon: Icon(Icons.campaign_outlined),
            selectedIcon: Icon(Icons.campaign_rounded),
            label: 'Campus',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
        ),
      ),
    );
  }

  Widget _buildTodayTab() {
    final isConnected = SupabaseService.isAvailable;
    final c = CollegeColors.of(context);
    final scheme = Theme.of(context).colorScheme;
    final quickKeys = _isFacultyOrAdmin
        ? ['timetable', 'faculty_attendance', 'notices', 'digital_id']
        : ['timetable', 'attendance', 'fees', 'digital_id'];
    final quickModules = quickKeys
        .map(_findModule)
        .whereType<ModuleDefinition>()
        .toList();
    final pinned = _liveStore.notices.where((n) => n.isPinned).firstOrNull ??
        _liveStore.notices.firstOrNull ??
        NoticeSamples.fallback.first;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hi, ${widget.userName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isConnected
                        ? 'Synced with Supabase'
                        : 'Offline preview mode',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            CollegeStatusPill(
              label: widget.userRole.toUpperCase(),
              fg: scheme.primary,
              bg: scheme.primaryContainer,
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (!_isFacultyOrAdmin)
          Row(
            children: [
              Expanded(
                child: CollegeStatTile(
                  label: 'Attendance',
                  value: '77.2%',
                  valueColor: c.successFg,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const AttendanceScreen(),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: CollegeStatTile(
                  label: 'Fees Due',
                  value: '₹10.7k',
                  valueColor: c.warningFg,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const FeesScreen(),
                    ),
                  ),
                ),
              ),
            ],
          )
        else if (widget.userRole == 'admin')
          Row(
            children: [
              Expanded(
                child: CollegeStatTile(
                  label: 'Classes',
                  value: '${CampusDirectoryStore.instance.classes.length}',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const ClassRosterAdminScreen(),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: CollegeStatTile(
                  label: 'Pending Forms',
                  value:
                      '${CampusDirectoryStore.instance.examForms.where((f) => f.status == 'submitted').length}',
                  valueColor: c.warningFg,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ExamFormScreen(
                        userRole: widget.userRole,
                        userName: widget.userName,
                        userEmail: widget.userEmail,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          )
        else
          Row(
            children: [
              Expanded(
                child: CollegeStatTile(
                  label: 'Assigned Classes',
                  value:
                      '${CampusDirectoryStore.instance.assignmentsFor(role: widget.userRole, email: widget.userEmail).length}',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => FacultyAttendanceScreen(
                        userRole: widget.userRole,
                        userEmail: widget.userEmail,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: CollegeStatTile(
                  label: 'My Attendance',
                  value: 'Check In',
                  valueColor: c.successFg,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => StaffAttendanceScreen(
                        userRole: widget.userRole,
                        userName: widget.userName,
                        userEmail: widget.userEmail,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        if (widget.userRole == 'faculty') ...[
          const SizedBox(height: 16),
          const CollegeSectionHeader(title: 'Faculty Actions'),
          const SizedBox(height: 8),
          CollegeModuleCard(
            icon: Icons.badge_outlined,
            title: 'My Attendance (Check-In / Log)',
            preview: 'Daily geofenced check-in, check-out & personal monthly log',
            iconColor: c.successFg,
            iconBg: c.successBg,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => StaffAttendanceScreen(
                  userRole: widget.userRole,
                  userName: widget.userName,
                  userEmail: widget.userEmail,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          CollegeModuleCard(
            icon: Icons.qr_code_2_rounded,
            title: 'Class Attendance & Work Clearance',
            preview: 'Mark roster attendance, QR check-in & student work clearance',
            iconColor: c.successFg,
            iconBg: c.successBg,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => FacultyAttendanceScreen(
                  userRole: widget.userRole,
                  userEmail: widget.userEmail,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          CollegeModuleCard(
            icon: Icons.assignment_add,
            title: 'Assignments & Form Quizzes',
            preview: 'Create Google-Form quizzes, set PDF/PPT/Image tasks & grade',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => AssignmentsScreen(
                  canManage: true,
                  userRole: widget.userRole,
                  userEmail: widget.userEmail,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          CollegeModuleCard(
            icon: Icons.event_outlined,
            title: 'Holidays & Exam Dates',
            preview: 'View official semester holiday & exam schedule',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => AcademicCalendarScreen(userRole: widget.userRole),
              ),
            ),
          ),
        ],
        if (widget.userRole == 'admin' || widget.userRole == 'hod') ...[
          const SizedBox(height: 16),
          const CollegeSectionHeader(title: 'Admin Actions'),
          const SizedBox(height: 8),
          CollegeModuleCard(
            icon: Icons.badge_outlined,
            title: 'Staff & Faculty Attendance',
            preview: 'Monitor faculty check-ins, leaves & attendance status',
            iconColor: c.successFg,
            iconBg: c.successBg,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => StaffAttendanceScreen(
                  userRole: widget.userRole,
                  userName: widget.userName,
                  userEmail: widget.userEmail,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          CollegeModuleCard(
            icon: Icons.fact_check_outlined,
            title: 'Exam Form Verification',
            preview: 'Verify student forms & issue QR hall tickets',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ExamFormScreen(
                  userRole: widget.userRole,
                  userName: widget.userName,
                  userEmail: widget.userEmail,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          CollegeModuleCard(
            icon: Icons.event_outlined,
            title: 'Upload Holidays & Exam Dates',
            preview: 'Manage or CSV-import the semester calendar for all roles',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => AcademicCalendarScreen(userRole: widget.userRole),
              ),
            ),
          ),
        ],
        if (widget.userRole == 'admin') ...[
          const SizedBox(height: 10),
          CollegeModuleCard(
            icon: Icons.admin_panel_settings_outlined,
            title: 'Admin Console',
            preview: 'Live stats, Roles, Feature Flags & Module Manager',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => AdminConsoleScreen(repository: _repository),
              ),
            ),
          ),
        ],
        if (quickModules.isNotEmpty) ...[
          const SizedBox(height: 20),
          const CollegeSectionHeader(title: 'Quick Access'),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: quickModules.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.5,
            ),
            itemBuilder: (context, index) {
              final module = quickModules[index];
              return _QuickTile(
                icon: ModuleRegistry.iconFor(module.iconName),
                title: module.title,
                onTap: () => _openModule(module),
              );
            },
          ),
        ],
        const SizedBox(height: 20),
        CollegeSectionHeader(
          title: 'Latest Notice',
          actionLabel: 'View all',
          onAction: () {
            final notices = _findModule('notices');
            if (notices != null) {
              _openModule(notices);
            } else {
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const NoticesScreen()),
              );
            }
          },
        ),
        const SizedBox(height: 6),
        CollegeQuoteBlock(
          quote: pinned.title,
          author: 'Pinned · ${pinned.formattedDate}',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const NoticesScreen()),
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryTab({
    required String title,
    required String emptyText,
    required List<ModuleDefinition> modules,
  }) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        CollegeSectionHeader(title: title),
        const SizedBox(height: 10),
        if (modules.isEmpty)
          CollegeModuleCard(
            icon: Icons.layers_clear_outlined,
            title: 'Nothing here yet',
            preview: emptyText,
          )
        else
          for (var i = 0; i < modules.length; i++) ...[
            Builder(
              builder: (context) {
                final module = modules[i];
                return CollegeModuleCard(
                  icon: ModuleRegistry.iconFor(module.iconName),
                  title: module.title,
                  preview: module.subtitle,
                  onTap: () => _openModule(module),
                );
              },
            ),
            const SizedBox(height: 10),
          ],
      ],
    );
  }

  Widget _buildProfileTab() {
    final isConnected = SupabaseService.isAvailable;
    final fees = _findModule('fees');
    final digitalId = _findModule('digital_id');
    final moduleManager = _findModule('module_manager');

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        CollegeHeroCard(
          eyebrow: widget.userRole.toUpperCase(),
          title: widget.userName,
          subtitle: isConnected
              ? 'Signed in securely with Supabase Auth'
              : 'Running in offline preview mode',
        ),
        const SizedBox(height: 14),
        if (digitalId != null) ...[
          CollegeModuleCard(
            icon: Icons.badge_outlined,
            title: digitalId.title,
            preview: digitalId.subtitle,
            onTap: () => _openModule(digitalId),
          ),
          const SizedBox(height: 10),
        ],
        if (fees != null) ...[
          CollegeModuleCard(
            icon: Icons.payments_outlined,
            title: fees.title,
            preview: fees.subtitle,
            onTap: () => _openModule(fees),
          ),
          const SizedBox(height: 10),
        ],
        CollegeModuleCard(
          icon: Icons.settings_outlined,
          title: 'Settings',
          preview: 'Dark mode, text size, profile & connection',
          onTap: _openSettings,
        ),
        const SizedBox(height: 10),
        if (moduleManager != null) ...[
          const SizedBox(height: 6),
          const CollegeSectionHeader(title: 'Administration'),
          const SizedBox(height: 6),
          CollegeModuleCard(
            icon: Icons.admin_panel_settings_outlined,
            title: 'Admin Console',
            preview: 'Overview metrics, custom roles & feature flags',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => AdminConsoleScreen(repository: _repository),
              ),
            ),
          ),
          const SizedBox(height: 10),
          CollegeModuleCard(
            icon: Icons.tune_rounded,
            title: moduleManager.title,
            preview: moduleManager.subtitle,
            onTap: () => _openModule(moduleManager),
          ),
          const SizedBox(height: 10),
        ],
        if (widget.onLogout != null) ...[
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: CollegeOneLineButton(
              label: 'Sign out',
              icon: Icons.logout_rounded,
              outlined: true,
              onPressed: widget.onLogout,
            ),
          ),
        ],
      ],
    );
  }
}

class _QuickTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _QuickTile({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final c = CollegeColors.of(context);
    return Material(
      color: scheme.surface,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: c.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: scheme.primary, size: 22),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
