import 'package:college_360/core/config/supabase_config.dart';
import 'package:college_360/core/modules/module_definition.dart';
import 'package:college_360/core/modules/module_registry.dart';
import 'package:college_360/core/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ModuleDefinition', () {
    test('slugify produces safe snake_case keys', () {
      expect(ModuleDefinition.slugify('Bus Timings!'), 'bus_timings');
      expect(ModuleDefinition.slugify('  Fees & Receipts  '), 'fees_receipts');
      expect(ModuleDefinition.slugify(''), 'custom_module');
    });

    test('parses DB JSON with role access cleanly', () {
      final mod = ModuleDefinition.fromJson({
        'id': 'm1',
        'module_key': 'library_opac',
        'title': 'Library OPAC',
        'subtitle': 'Search campus books',
        'icon_name': 'menu_book',
        'color_token': 'slate',
        'module_type': 'link',
        'category': 'campus',
        'config_json': {'url': 'https://library.example.edu'},
        'sort_order': 85,
        'is_enabled': true,
        'is_system': false,
        'module_role_access': [
          {'role_key': 'student', 'can_view': true},
          {'role_key': 'librarian', 'can_view': true},
          {'role_key': 'blocked', 'can_view': false},
        ],
      });

      expect(mod.type, ModuleType.link);
      expect(mod.config['url'], 'https://library.example.edu');
      expect(mod.allowedRoles, ['student', 'librarian']);
    });
  });

  group('ModuleRegistry & Theme', () {
    test('default catalog includes required system modules', () {
      final keys = ModuleRegistry.defaultCatalog.map((m) => m.moduleKey);
      expect(keys, containsAll(['timetable', 'attendance', 'fees', 'digital_id', 'module_manager']));
    });

    test('theme exposes Burgundy tokens and slashed numeric figures', () {
      expect(AppTheme.burgundyPrimary.toARGB32(), 0xFF6D1A36);
      final style = AppTheme.numericStyle();
      expect(style.fontFeatures, isNotEmpty);
    });

    test('SupabaseConfig fails closed when dart-defines are missing', () {
      expect(SupabaseConfig.isConfigured, isFalse);
      expect(SupabaseConfig.redirectUrl, 'com.justy.college360://login-callback');
    });
  });
}
