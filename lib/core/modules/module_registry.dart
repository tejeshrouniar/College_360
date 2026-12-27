import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../security/safe_url.dart';
import '../theme/app_theme.dart';
import 'dynamic_content_screen.dart';
import 'module_definition.dart';

/// Maps DB icon names & color tokens to Flutter icons & Burgundy-safe accents.
abstract final class ModuleRegistry {
  static const Map<String, IconData> icons = {
    'apps': Icons.apps_rounded,
    'calendar_today': Icons.calendar_today_rounded,
    'fact_check': Icons.fact_check_rounded,
    'payments': Icons.payments_rounded,
    'campaign': Icons.campaign_rounded,
    'assignment': Icons.assignment_rounded,
    'school': Icons.school_rounded,
    'badge': Icons.badge_rounded,
    'support_agent': Icons.support_agent_rounded,
    'event': Icons.event_rounded,
    'menu_book': Icons.menu_book_rounded,
    'directions_bus': Icons.directions_bus_rounded,
    'auto_awesome': Icons.auto_awesome_rounded,
    'contacts': Icons.contacts_rounded,
    'tune': Icons.tune_rounded,
    'link': Icons.open_in_new_rounded,
    'info': Icons.info_outline_rounded,
    'rate_review': Icons.rate_review_outlined,
    'qr_code': Icons.qr_code_2_rounded,
  };

  static const Map<String, (Color fg, Color bg)> colorTokens = {
    'burgundy': (AppTheme.burgundyPrimary, AppTheme.burgundySoft),
    'gold': (AppTheme.warningFg, AppTheme.warningBg),
    'forest': (AppTheme.successFg, AppTheme.successBg),
    'navy': (Color(0xFF1E3A5F), Color(0xFFE8EFF7)),
    'slate': (AppTheme.textSecondary, Color(0xFFF0EAEB)),
  };

  static IconData iconFor(String name) => icons[name] ?? Icons.apps_rounded;

  static (Color fg, Color bg) colorsFor(String token) =>
      colorTokens[token] ?? colorTokens['burgundy']!;

  /// Safe fallback catalog used offline or before Supabase is configured.
  static List<ModuleDefinition> get defaultCatalog => const [
    ModuleDefinition(
      id: 'local-timetable',
      moduleKey: 'timetable',
      title: 'Timetable',
      subtitle: 'Today’s classes, rooms & rotating weeks',
      iconName: 'calendar_today',
      colorToken: 'burgundy',
      category: 'academics',
      sortOrder: 10,
      isSystem: true,
    ),
    ModuleDefinition(
      id: 'local-attendance',
      moduleKey: 'attendance',
      title: 'Attendance',
      subtitle: 'Subject-wise records & overall percentage',
      iconName: 'fact_check',
      colorToken: 'forest',
      category: 'academics',
      sortOrder: 20,
      isSystem: true,
      allowedRoles: ['student'],
      config: {'min_percent': 75},
    ),
    ModuleDefinition(
      id: 'local-fees',
      moduleKey: 'fees',
      title: 'Fees & Receipts',
      subtitle: 'View dues, payment history & receipts',
      iconName: 'payments',
      colorToken: 'gold',
      category: 'services',
      sortOrder: 30,
      isSystem: true,
      allowedRoles: ['student', 'accountant'],
    ),
    ModuleDefinition(
      id: 'local-notices',
      moduleKey: 'notices',
      title: 'Notices',
      subtitle: 'Pinned circulars & department updates',
      iconName: 'campaign',
      colorToken: 'burgundy',
      category: 'campus',
      sortOrder: 40,
      isSystem: true,
    ),
    ModuleDefinition(
      id: 'local-assignments',
      moduleKey: 'assignments',
      title: 'Assignments',
      subtitle: 'Deadlines, submissions & lab reports',
      iconName: 'assignment',
      colorToken: 'burgundy',
      category: 'academics',
      sortOrder: 50,
    ),
    ModuleDefinition(
      id: 'local-exams',
      moduleKey: 'exams',
      title: 'Exams & GPA',
      subtitle: 'Exam schedule, admit card & results',
      iconName: 'school',
      colorToken: 'navy',
      category: 'academics',
      sortOrder: 60,
    ),
    ModuleDefinition(
      id: 'local-feedback',
      moduleKey: 'feedback',
      title: 'Faculty Feedback',
      subtitle: 'Anonymous course & instructor evaluation',
      iconName: 'rate_review',
      colorToken: 'slate',
      category: 'academics',
      sortOrder: 65,
      allowedRoles: ['student'],
    ),
    ModuleDefinition(
      id: 'local-faculty-attendance',
      moduleKey: 'faculty_attendance',
      title: 'Mark Attendance & Clearance',
      subtitle: 'Class roster, QR check-in & student work clearance',
      iconName: 'qr_code',
      colorToken: 'forest',
      category: 'academics',
      sortOrder: 25,
      allowedRoles: ['faculty'],
    ),
    ModuleDefinition(
      id: 'local-academic-calendar',
      moduleKey: 'academic_calendar',
      title: 'Holidays & Exam Dates',
      subtitle: 'Official holiday calendar & semester exam dates',
      iconName: 'event',
      colorToken: 'burgundy',
      category: 'campus',
      sortOrder: 35,
      isSystem: true,
      allowedRoles: ['student', 'faculty', 'hod', 'admin'],
    ),
    ModuleDefinition(
      id: 'local-staff-attendance',
      moduleKey: 'staff_attendance',
      title: 'Staff Attendance',
      subtitle: 'Faculty check-in, check-out & daily log',
      iconName: 'badge',
      colorToken: 'forest',
      category: 'academics',
      sortOrder: 28,
      allowedRoles: ['faculty', 'hod', 'admin'],
    ),
    ModuleDefinition(
      id: 'local-digital-id',
      moduleKey: 'digital_id',
      title: 'Digital ID',
      subtitle: 'Offline QR student & faculty pass',
      iconName: 'badge',
      colorToken: 'burgundy',
      category: 'services',
      sortOrder: 70,
      isSystem: true,
    ),
    ModuleDefinition(
      id: 'local-tickets',
      moduleKey: 'tickets',
      title: 'Support Tickets',
      subtitle: 'Raise & track campus grievances',
      iconName: 'support_agent',
      colorToken: 'gold',
      category: 'services',
      sortOrder: 80,
    ),
    ModuleDefinition(
      id: 'local-events',
      moduleKey: 'events',
      title: 'Campus Events',
      subtitle: 'Talks, clubs, workshops & RSVPs',
      iconName: 'event',
      colorToken: 'burgundy',
      category: 'campus',
      sortOrder: 90,
    ),
    ModuleDefinition(
      id: 'local-library',
      moduleKey: 'library',
      title: 'Library',
      subtitle: 'Issued books, renewals & due dates',
      iconName: 'menu_book',
      colorToken: 'navy',
      category: 'campus',
      sortOrder: 100,
    ),
    ModuleDefinition(
      id: 'local-directory',
      moduleKey: 'directory',
      title: 'Campus Directory',
      subtitle: 'Offices, helplines & contacts',
      iconName: 'contacts',
      colorToken: 'slate',
      category: 'services',
      sortOrder: 130,
      isSystem: true,
    ),
    ModuleDefinition(
      id: 'local-bus',
      moduleKey: 'bus_routes',
      title: 'Bus Timings',
      subtitle: 'Campus shuttle routes & stops',
      iconName: 'directions_bus',
      colorToken: 'navy',
      type: ModuleType.customCard,
      category: 'campus',
      sortOrder: 110,
      config: {
        'quote': 'Arrive 5 minutes early at your pickup stop for morning routes.',
        'items': [
          {'title': 'Route A — Main Gate', 'detail': '07:45 AM · Every 30 min'},
          {
            'title': 'Route B — Hostel Block',
            'detail': '08:00 AM · Direct to Academic Block',
          },
          {
            'title': 'Route C — Railway Station',
            'detail': '07:30 AM · Morning & 05:15 PM return',
          },
        ],
      },
    ),
    ModuleDefinition(
      id: 'local-module-manager',
      moduleKey: 'module_manager',
      title: 'Module Manager',
      subtitle: 'Add, remove, reorder & role-gate modules',
      iconName: 'tune',
      colorToken: 'burgundy',
      category: 'admin',
      sortOrder: 200,
      isSystem: true,
      allowedRoles: ['admin'],
    ),
  ];

  /// Opens a `link` or `custom_card` module directly with safe error feedback.
  static Future<void> openDynamicModule(
    BuildContext context,
    ModuleDefinition module,
  ) async {
    if (module.type == ModuleType.link) {
      final rawUrl = (module.config['url'] as String?)?.trim() ?? '';
      final uri = parseSafeExternalUrl(rawUrl);
      if (uri == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'This link was blocked. Only public HTTPS URLs are allowed.',
            ),
          ),
        );
        return;
      }
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open ${module.title}.')),
        );
      }
      return;
    }

    if (module.type == ModuleType.customCard) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => DynamicContentScreen(module: module),
        ),
      );
    }
  }
}
