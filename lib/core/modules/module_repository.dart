import 'package:flutter/foundation.dart';

import '../storage/content_cache.dart';
import '../supabase/supabase_service.dart';
import 'module_definition.dart';
import 'module_registry.dart';

/// Repository for dynamic modules backed by Supabase + offline cache.
class ModuleRepository {
  ModuleRepository({ContentCache? cache}) : _cache = cache ?? ContentCache();

  final ContentCache _cache;
  static const String _cacheKey = 'app_modules_v1';

  /// Loads modules from Supabase, falling back to local cache, then defaults.
  Future<List<ModuleDefinition>> fetchModules({
    bool includeDisabled = false,
  }) async {
    final client = SupabaseService.client;
    if (client != null) {
      try {
        var query = client
            .from(CollegeTables.appModules)
            .select('*, module_role_access(role_key, can_view)');
        if (!includeDisabled) {
          query = query.eq('is_enabled', true);
        }
        final rows = await query.order('sort_order', ascending: true);
        final list = (rows as List<dynamic>)
            .map(
              (r) => ModuleDefinition.fromJson(
                Map<String, dynamic>.from(r as Map),
              ),
            )
            .toList();
        await _cache.write(
          _cacheKey,
          list.map((m) => m.toCacheJson()).toList(),
        );
        return list;
      } catch (error) {
        debugPrint('fetchModules remote failed: $error');
      }
    }

    final cached = await _cache.read(_cacheKey);
    if (cached != null && cached.records.isNotEmpty) {
      final list = cached.records
          .map(
            (r) => ModuleDefinition.fromJson(
              Map<String, dynamic>.from(r as Map),
              allowedRoles: ((r['allowed_roles'] as List<dynamic>?) ?? [])
                  .cast<String>(),
            ),
          )
          .where((m) => includeDisabled || m.isEnabled)
          .toList();
      if (list.isNotEmpty) return list;
    }

    return ModuleRegistry.defaultCatalog
        .where((m) => includeDisabled || m.isEnabled)
        .toList();
  }

  /// Creates or updates a module and its role access entries.
  Future<ModuleDefinition> upsertModule(ModuleDefinition module) async {
    final client = SupabaseService.client;
    if (client == null) {
      // Offline preview mode: persist to local cache only.
      final current = await fetchModules(includeDisabled: true);
      final updated = [
        ...current.where((m) => m.moduleKey != module.moduleKey),
        module,
      ]..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
      await _cache.write(
        _cacheKey,
        updated.map((m) => m.toCacheJson()).toList(),
      );
      return module;
    }

    final row = await client
        .from(CollegeTables.appModules)
        .upsert(module.toDbInsert(), onConflict: 'module_key')
        .select()
        .single();

    final moduleId = row['id'] as String;

    // Replace role access rows cleanly.
    await client
        .from(CollegeTables.moduleRoleAccess)
        .delete()
        .eq('module_id', moduleId);

    if (module.allowedRoles.isNotEmpty) {
      await client.from(CollegeTables.moduleRoleAccess).insert([
        for (final role in module.allowedRoles)
          {
            'module_id': moduleId,
            'role_key': role,
            'can_view': true,
            'can_manage': role == 'admin',
          },
      ]);
    }

    await SupabaseService.logAudit(
      action: 'module.upserted',
      entityType: 'app_modules',
      entityId: moduleId,
      metadata: {'module_key': module.moduleKey, 'enabled': module.isEnabled},
    );

    return ModuleDefinition.fromJson(
      Map<String, dynamic>.from(row),
      allowedRoles: module.allowedRoles,
    );
  }

  Future<void> setEnabled(ModuleDefinition module, bool enabled) async {
    await upsertModule(module.copyWith(isEnabled: enabled));
  }

  Future<void> deleteModule(ModuleDefinition module) async {
    if (module.isSystem) {
      throw StateError('System modules cannot be deleted — disable them instead.');
    }
    final client = SupabaseService.client;
    if (client == null) {
      final current = await fetchModules(includeDisabled: true);
      final updated = current
          .where((m) => m.moduleKey != module.moduleKey)
          .toList();
      await _cache.write(
        _cacheKey,
        updated.map((m) => m.toCacheJson()).toList(),
      );
      return;
    }

    await client
        .from(CollegeTables.appModules)
        .delete()
        .eq('module_key', module.moduleKey);

    await SupabaseService.logAudit(
      action: 'module.deleted',
      entityType: 'app_modules',
      entityId: module.id,
      metadata: {'module_key': module.moduleKey},
    );
  }
}
