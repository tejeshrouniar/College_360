import 'package:flutter/material.dart';

import '../../../core/modules/module_definition.dart';
import '../../../core/modules/module_registry.dart';
import '../../../core/modules/module_repository.dart';
import '../../../core/supabase/supabase_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/college_ui.dart';

/// Admin console screen to add, remove, enable/disable, reorder, and role-gate
/// College 360 modules live without shipping an app update.
class ModuleManagerScreen extends StatefulWidget {
  final ModuleRepository? repository;

  const ModuleManagerScreen({super.key, this.repository});

  @override
  State<ModuleManagerScreen> createState() => _ModuleManagerScreenState();
}

class _ModuleManagerScreenState extends State<ModuleManagerScreen> {
  late final ModuleRepository _repository;
  List<ModuleDefinition> _modules = const [];
  List<String> _knownRoles = const [
    'student',
    'faculty',
    'admin',
    'hod',
    'librarian',
    'accountant',
  ];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? ModuleRepository();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await _repository.fetchModules(includeDisabled: true);
      final client = SupabaseService.client;
      if (client != null) {
        try {
          final roleRows = await client
              .from(CollegeTables.roles)
              .select('key')
              .order('key');
          final fetched = (roleRows as List<dynamic>)
              .map((r) => (r as Map)['key'] as String)
              .toList();
          if (fetched.isNotEmpty) _knownRoles = fetched;
        } catch (_) {
          // Keep fallback known roles.
        }
      }
      if (!mounted) return;
      setState(() {
        _modules = items;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load modules: $e';
        _loading = false;
      });
    }
  }

  Future<void> _toggleModule(ModuleDefinition module, bool value) async {
    try {
      await _repository.setEnabled(module, value);
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update ${module.title}: $e')),
      );
    }
  }

  Future<void> _deleteModule(ModuleDefinition module) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Remove "${module.title}"?'),
        content: const Text(
          'Users will stop seeing this module on their dashboard right away.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel', maxLines: 1, softWrap: false),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove', maxLines: 1, softWrap: false),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await _repository.deleteModule(module);
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not remove module: $e')),
      );
    }
  }

  Future<void> _openEditor({ModuleDefinition? existing}) async {
    final saved = await showModalBottomSheet<ModuleDefinition>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _ModuleEditorSheet(
        existing: existing,
        knownRoles: _knownRoles,
      ),
    );
    if (saved == null) return;
    try {
      await _repository.upsertModule(saved);
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save ${saved.title}: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Module Manager'),
        actions: [
          IconButton(
            tooltip: 'Refresh modules',
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.burgundyPrimary,
        foregroundColor: Colors.white,
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Add Module',
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppSpacing.maxContentWidth,
          ),
          child: RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.sm,
                AppSpacing.screen,
                100,
              ),
              children: [
                if (!SupabaseService.isAvailable) ...[
                  const CollegeErrorBanner(
                    title: 'Offline preview mode',
                    message:
                        'Connect Supabase via --dart-define to sync module changes live across all users.',
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
                if (_error != null) ...[
                  CollegeErrorBanner(
                    title: 'Could not load modules',
                    message: _error!,
                    actionLabel: 'Retry',
                    onAction: _load,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
                if (_loading) ...[
                  for (var i = 0; i < 4; i++) ...[
                    const CollegeSkeletonBox(height: 82, radius: 16),
                    const SizedBox(height: AppSpacing.md),
                  ],
                ] else if (_modules.isEmpty) ...[
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(AppSpacing.xl),
                      child: Text('No modules yet. Tap Add Module to create one.'),
                    ),
                  ),
                ] else ...[
                  for (final module in _modules) ...[
                    _ModuleManageTile(
                      module: module,
                      onToggle: (v) => _toggleModule(module, v),
                      onEdit: () => _openEditor(existing: module),
                      onDelete: module.isSystem
                          ? null
                          : () => _deleteModule(module),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ModuleManageTile extends StatelessWidget {
  final ModuleDefinition module;
  final ValueChanged<bool> onToggle;
  final VoidCallback onEdit;
  final VoidCallback? onDelete;

  const _ModuleManageTile({
    required this.module,
    required this.onToggle,
    required this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final c = CollegeColors.of(context);
    final (fg, bg) = ModuleRegistry.colorsFor(module.colorToken);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  ModuleRegistry.iconFor(module.iconName),
                  color: fg,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      module.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      module.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              Switch(
                value: module.isEnabled,
                onChanged: onToggle,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              CollegeStatusPill(label: module.type.label),
              CollegeStatusPill(
                label: 'Order ${module.sortOrder}',
                fg: scheme.onSurfaceVariant,
                bg: c.surfaceSubtle,
              ),
              if (module.isSystem)
                CollegeStatusPill(
                  label: 'System',
                  fg: c.warningFg,
                  bg: c.warningBg,
                ),
              TextButton.icon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: const Text('Edit', maxLines: 1, softWrap: false),
              ),
              if (onDelete != null)
                TextButton.icon(
                  onPressed: onDelete,
                  style: TextButton.styleFrom(
                    foregroundColor: c.errorFg,
                  ),
                  icon: const Icon(Icons.delete_outline_rounded, size: 16),
                  label: const Text('Remove', maxLines: 1, softWrap: false),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ModuleEditorSheet extends StatefulWidget {
  final ModuleDefinition? existing;
  final List<String> knownRoles;

  const _ModuleEditorSheet({this.existing, required this.knownRoles});

  @override
  State<_ModuleEditorSheet> createState() => _ModuleEditorSheetState();
}

class _ModuleEditorSheetState extends State<_ModuleEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _subtitleCtrl;
  late final TextEditingController _urlCtrl;
  late final TextEditingController _quoteCtrl;
  late final TextEditingController _orderCtrl;

  late ModuleType _type;
  late String _iconName;
  late String _colorToken;
  late Set<String> _roles;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _subtitleCtrl = TextEditingController(text: e?.subtitle ?? '');
    _urlCtrl = TextEditingController(text: (e?.config['url'] as String?) ?? '');
    _quoteCtrl = TextEditingController(
      text: (e?.config['quote'] as String?) ?? '',
    );
    _orderCtrl = TextEditingController(text: '${e?.sortOrder ?? 120}');
    _type = e?.type ?? ModuleType.link;
    _iconName = e?.iconName ?? 'link';
    _colorToken = e?.colorToken ?? 'burgundy';
    _roles = Set<String>.from(
      e?.allowedRoles ?? const ['student', 'faculty', 'admin'],
    );
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _subtitleCtrl.dispose();
    _urlCtrl.dispose();
    _quoteCtrl.dispose();
    _orderCtrl.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final existing = widget.existing;
    final config = Map<String, dynamic>.from(existing?.config ?? const {});
    if (_type == ModuleType.link) {
      config['url'] = _urlCtrl.text.trim();
    } else if (_type == ModuleType.customCard && _quoteCtrl.text.trim().isNotEmpty) {
      config['quote'] = _quoteCtrl.text.trim();
    }

    final result = ModuleDefinition(
      id: existing?.id ?? 'new-${DateTime.now().millisecondsSinceEpoch}',
      moduleKey: existing?.moduleKey ?? ModuleDefinition.slugify(_titleCtrl.text),
      title: _titleCtrl.text.trim(),
      subtitle: _subtitleCtrl.text.trim(),
      iconName: _iconName,
      colorToken: _colorToken,
      type: _type,
      category: existing?.category ?? 'campus',
      config: config,
      sortOrder: int.tryParse(_orderCtrl.text.trim()) ?? 120,
      isEnabled: existing?.isEnabled ?? true,
      isSystem: existing?.isSystem ?? false,
      allowedRoles: _roles.isEmpty ? const ['admin'] : _roles.toList(),
    );

    Navigator.pop(context, result);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, bottomInset + 24),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.existing == null ? 'Add Module' : 'Edit Module',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _titleCtrl,
                decoration: const InputDecoration(labelText: 'Title'),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Enter a module title'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _subtitleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Short preview subtitle',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<ModuleType>(
                initialValue: _type,
                decoration: const InputDecoration(labelText: 'Module Type'),
                items: ModuleType.values
                    .map(
                      (t) => DropdownMenuItem(value: t, child: Text(t.label)),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _type = v ?? _type),
              ),
              if (_type == ModuleType.link) ...[
                const SizedBox(height: 12),
                TextFormField(
                  controller: _urlCtrl,
                  decoration: const InputDecoration(
                    labelText: 'HTTPS URL',
                    hintText: 'https://library.college360.edu',
                  ),
                  validator: (v) {
                    if (_type != ModuleType.link) return null;
                    final uri = Uri.tryParse((v ?? '').trim());
                    if (uri == null || !uri.isScheme('https')) {
                      return 'Enter a valid https:// URL';
                    }
                    return null;
                  },
                ),
              ],
              if (_type == ModuleType.customCard) ...[
                const SizedBox(height: 12),
                TextFormField(
                  controller: _quoteCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Highlight note (optional)',
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _iconName,
                      decoration: const InputDecoration(labelText: 'Icon'),
                      items: ModuleRegistry.icons.keys
                          .map(
                            (k) => DropdownMenuItem(value: k, child: Text(k)),
                          )
                          .toList(),
                      onChanged: (v) =>
                          setState(() => _iconName = v ?? _iconName),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 100,
                    child: TextFormField(
                      controller: _orderCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Order'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'Visible to roles',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final role in widget.knownRoles)
                    FilterChip(
                      label: Text(role),
                      selected: _roles.contains(role),
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            _roles.add(role);
                          } else {
                            _roles.remove(role);
                          }
                        });
                      },
                    ),
                ],
              ),
              const SizedBox(height: 20),
              CollegeOneLineButton(
                label: widget.existing == null ? 'Create Module' : 'Save Changes',
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
