import 'package:flutter/material.dart';

import '../../../core/modules/module_definition.dart';
import '../../../core/modules/module_registry.dart';
import '../../../core/modules/module_repository.dart';
import '../../../core/supabase/supabase_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/college_ui.dart';
import '../../attendance/presentation/attendance_screen.dart';
import '../../college_admin/presentation/module_manager_screen.dart';
import '../../digital_id/presentation/digital_id_screen.dart';
import '../../fees/presentation/fees_screen.dart';
import '../../notices/domain/college_notice.dart';
import '../../notices/presentation/notices_screen.dart';
import '../../timetable/presentation/timetable_screen.dart';

/// Clean 4-tab College 360 hub (Today · Academics · Campus · Profile).
///
/// Directly addresses legacy ERP pain points:
/// - Instant cache-first rendering (no slow blank spinners)
/// - Clear sectioning instead of a cluttered dump of icons
/// - Crisp Burgundy Material 3 UI with subtle 60fps motion
class CollegeHomeScreen extends StatefulWidget {
  final String userRole; // student | faculty | admin | custom role key
  final String userName;
  final ModuleRepository? repository;
  final VoidCallback? onLogout;

  const CollegeHomeScreen({
    super.key,
    this.userRole = 'student',
    this.userName = 'Student',
    this.repository,
    this.onLogout,
  });

  @override
  State<CollegeHomeScreen> createState() => _CollegeHomeScreenState();
}

class _CollegeHomeScreenState extends State<CollegeHomeScreen> {
  late final ModuleRepository _repository;
  List<ModuleDefinition> _modules = const [];
  bool _loading = true;
  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? ModuleRepository();
    // Instant local default render so the UI never feels stuck waiting.
    _modules = _filterVisible(ModuleRegistry.defaultCatalog);
    _loading = false;
    _loadModules();
  }

  List<ModuleDefinition> _filterVisible(List<ModuleDefinition> all) =>
      all
          .where(
            (m) =>
                m.isEnabled &&
                (widget.userRole == 'admin' ||
                    m.allowedRoles.contains(widget.userRole)),
          )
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
      case 'fees':
        screen = const FeesScreen();
        break;
      case 'notices':
        screen = const NoticesScreen();
        break;
      case 'digital_id':
        screen = DigitalIdScreen(
          fallbackName: widget.userName,
          fallbackRole: widget.userRole,
        );
        break;
      case 'module_manager':
        screen = ModuleManagerScreen(repository: _repository);
        break;
    }

    if (screen == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${module.title} is enabled and ready for the next rollout.'),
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

  @override
  Widget build(BuildContext context) {
    final titles = ['College 360', 'Academics', 'Campus', 'Profile'];

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_tabIndex]),
        actions: [
          if (_tabIndex == 3 && widget.onLogout != null)
            IconButton(
              tooltip: 'Sign out',
              onPressed: widget.onLogout,
              icon: const Icon(Icons.logout_rounded),
            ),
        ],
      ),
      body: _loading
          ? ListView(
              padding: const EdgeInsets.all(20),
              children: const [
                CollegeSkeletonBox(height: 140, radius: 22),
                SizedBox(height: 16),
                CollegeSkeletonBox(height: 84, radius: 16),
              ],
            )
          : AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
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
    );
  }

  Widget _buildTodayTab() {
    final isConnected = SupabaseService.isAvailable;
    final quickKeys = ['timetable', 'attendance', 'fees', 'digital_id'];
    final quickModules = quickKeys
        .map(_findModule)
        .whereType<ModuleDefinition>()
        .toList();
    final pinned = NoticeSamples.fallback.first;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        CollegeFadeSlide(
          index: 0,
          child: CollegeHeroCard(
            eyebrow: isConnected ? 'LIVE · SYNCED' : 'INSTANT · OFFLINE CACHE',
            title: 'Hi, ${widget.userName}',
            subtitle:
                'Everything for today — classes, attendance, notices, and fees in one fast view.',
            action: CollegeStatusPill(
              label: widget.userRole.toUpperCase(),
              fg: AppTheme.burgundyDark,
              bg: Colors.white,
            ),
          ),
        ),
        if (quickModules.isNotEmpty) ...[
          const SizedBox(height: 22),
          const CollegeSectionHeader(title: 'Quick Access'),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: quickModules.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.25,
            ),
            itemBuilder: (context, index) {
              final module = quickModules[index];
              final colors = ModuleRegistry.colorsFor(module.colorToken);
              return CollegeFadeSlide(
                index: index + 1,
                child: _QuickTile(
                  icon: ModuleRegistry.iconFor(module.iconName),
                  title: module.title,
                  fg: colors.$1,
                  bg: colors.$2,
                  onTap: () => _openModule(module),
                ),
              );
            },
          ),
        ],
        const SizedBox(height: 22),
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
        CollegeFadeSlide(
          index: 5,
          child: CollegeQuoteBlock(
            quote: pinned.title,
            author: 'Pinned · ${pinned.formattedDate}',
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
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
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
                final colors = ModuleRegistry.colorsFor(module.colorToken);
                return CollegeFadeSlide(
                  index: i,
                  child: CollegeModuleCard(
                    icon: ModuleRegistry.iconFor(module.iconName),
                    title: module.title,
                    preview: module.subtitle,
                    iconColor: colors.$1,
                    iconBg: colors.$2,
                    onTap: () => _openModule(module),
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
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
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        CollegeFadeSlide(
          index: 0,
          child: CollegeHeroCard(
            eyebrow: widget.userRole.toUpperCase(),
            title: widget.userName,
            subtitle: isConnected
                ? 'Signed in securely with Supabase Auth'
                : 'Running from offline cache',
          ),
        ),
        const SizedBox(height: 18),
        if (digitalId != null) ...[
          CollegeModuleCard(
            icon: Icons.badge_rounded,
            title: digitalId.title,
            preview: digitalId.subtitle,
            onTap: () => _openModule(digitalId),
          ),
          const SizedBox(height: 12),
        ],
        if (fees != null) ...[
          CollegeModuleCard(
            icon: Icons.payments_rounded,
            title: fees.title,
            preview: fees.subtitle,
            iconColor: AppTheme.warningFg,
            iconBg: AppTheme.warningBg,
            onTap: () => _openModule(fees),
          ),
          const SizedBox(height: 12),
        ],
        if (moduleManager != null) ...[
          const SizedBox(height: 8),
          const CollegeSectionHeader(title: 'Administration'),
          const SizedBox(height: 8),
          CollegeModuleCard(
            icon: Icons.tune_rounded,
            title: moduleManager.title,
            preview: moduleManager.subtitle,
            onTap: () => _openModule(moduleManager),
          ),
          const SizedBox(height: 12),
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
  final Color fg;
  final Color bg;
  final VoidCallback onTap;

  const _QuickTile({
    required this.icon,
    required this.title,
    required this.fg,
    required this.bg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.borderSubtle),
        boxShadow: AppTheme.softShadow,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(icon, color: fg, size: 20),
                ),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
