/// Supported dynamic module types stored in `public.app_modules`.
enum ModuleType {
  native,
  link,
  customCard;

  String get dbValue => switch (this) {
    ModuleType.native => 'native',
    ModuleType.link => 'link',
    ModuleType.customCard => 'custom_card',
  };

  String get label => switch (this) {
    ModuleType.native => 'Built-in',
    ModuleType.link => 'Link',
    ModuleType.customCard => 'Custom Card',
  };

  static ModuleType fromDb(String? raw) => switch (raw) {
    'link' => ModuleType.link,
    'custom_card' => ModuleType.customCard,
    _ => ModuleType.native,
  };
}

/// Represents a single dashboard module resolved from Supabase or offline cache.
class ModuleDefinition {
  final String id;
  final String moduleKey;
  final String title;
  final String subtitle;
  final String iconName;
  final String colorToken;
  final ModuleType type;
  final String category;
  final Map<String, dynamic> config;
  final int sortOrder;
  final bool isEnabled;
  final bool isSystem;
  final List<String> allowedRoles;

  const ModuleDefinition({
    required this.id,
    required this.moduleKey,
    required this.title,
    required this.subtitle,
    this.iconName = 'apps',
    this.colorToken = 'burgundy',
    this.type = ModuleType.native,
    this.category = 'general',
    this.config = const {},
    this.sortOrder = 100,
    this.isEnabled = true,
    this.isSystem = false,
    this.allowedRoles = const ['student', 'faculty', 'admin'],
  });

  factory ModuleDefinition.fromJson(
    Map<String, dynamic> json, {
    List<String>? allowedRoles,
  }) {
    final roles = allowedRoles ??
        ((json['module_role_access'] as List<dynamic>?)
                ?.where((e) => (e as Map<String, dynamic>)['can_view'] != false)
                .map((e) => (e as Map<String, dynamic>)['role_key'] as String)
                .toList() ??
            const ['student', 'faculty', 'admin']);

    return ModuleDefinition(
      id: (json['id'] as String?) ?? (json['module_key'] as String? ?? ''),
      moduleKey: (json['module_key'] as String?) ?? '',
      title: (json['title'] as String?) ?? 'Untitled Module',
      subtitle: (json['subtitle'] as String?) ?? '',
      iconName: (json['icon_name'] as String?) ?? 'apps',
      colorToken: (json['color_token'] as String?) ?? 'burgundy',
      type: ModuleType.fromDb(json['module_type'] as String?),
      category: (json['category'] as String?) ?? 'general',
      config: json['config_json'] is Map<String, dynamic>
          ? Map<String, dynamic>.from(json['config_json'] as Map<String, dynamic>)
          : const {},
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 100,
      isEnabled: (json['is_enabled'] as bool?) ?? true,
      isSystem: (json['is_system'] as bool?) ?? false,
      allowedRoles: roles,
    );
  }

  Map<String, dynamic> toDbInsert() => {
    'module_key': moduleKey,
    'title': title,
    'subtitle': subtitle,
    'icon_name': iconName,
    'color_token': colorToken,
    'module_type': type.dbValue,
    'category': category,
    'config_json': config,
    'sort_order': sortOrder,
    'is_enabled': isEnabled,
    'is_system': isSystem,
  };

  Map<String, dynamic> toCacheJson() => {
    'id': id,
    ...toDbInsert(),
    'allowed_roles': allowedRoles,
  };

  ModuleDefinition copyWith({
    String? title,
    String? subtitle,
    String? iconName,
    String? colorToken,
    ModuleType? type,
    String? category,
    Map<String, dynamic>? config,
    int? sortOrder,
    bool? isEnabled,
    List<String>? allowedRoles,
  }) {
    return ModuleDefinition(
      id: id,
      moduleKey: moduleKey,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      iconName: iconName ?? this.iconName,
      colorToken: colorToken ?? this.colorToken,
      type: type ?? this.type,
      category: category ?? this.category,
      config: config ?? this.config,
      sortOrder: sortOrder ?? this.sortOrder,
      isEnabled: isEnabled ?? this.isEnabled,
      isSystem: isSystem,
      allowedRoles: allowedRoles ?? this.allowedRoles,
    );
  }

  /// Generates a clean URL-safe slug from a module display title.
  static String slugify(String title) {
    final cleaned = title
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    return cleaned.isEmpty ? 'custom_module' : cleaned;
  }
}
