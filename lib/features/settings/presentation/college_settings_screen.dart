import 'package:flutter/material.dart';

import '../../../core/settings/app_preferences.dart';
import '../../../core/supabase/supabase_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/college_ui.dart';
import '../../auth/data/supabase_auth_service.dart';

/// College 360 Settings & Preferences screen.
///
/// Includes Appearance (System / Light / Dark), Accessibility (Large text),
/// Low-data mode, Account profile editing synced to Supabase, connection status,
/// and sign-out.
class CollegeSettingsScreen extends StatefulWidget {
  final String userName;
  final String userRole;
  final String? userEmail;
  final VoidCallback? onLogout;

  const CollegeSettingsScreen({
    super.key,
    required this.userName,
    required this.userRole,
    this.userEmail,
    this.onLogout,
  });

  @override
  State<CollegeSettingsScreen> createState() => _CollegeSettingsScreenState();
}

class _CollegeSettingsScreenState extends State<CollegeSettingsScreen> {
  final _auth = SupabaseAuthService();
  bool _savingProfile = false;
  bool? _darkModeFlag;
  bool? _qrAttendanceFlag;

  @override
  void initState() {
    super.initState();
    _loadFlags();
  }

  Future<void> _loadFlags() async {
    if (!SupabaseService.isAvailable) return;
    final results = await Future.wait([
      SupabaseService.isFeatureEnabled('dark_mode', fallback: true),
      SupabaseService.isFeatureEnabled('qr_attendance', fallback: true),
    ]);
    if (!mounted) return;
    setState(() {
      _darkModeFlag = results[0];
      _qrAttendanceFlag = results[1];
    });
  }

  Future<void> _editProfile() async {
    final nameCtrl = TextEditingController(text: widget.userName);
    final deptCtrl = TextEditingController();
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Update profile'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Full name'),
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: deptCtrl,
              decoration: const InputDecoration(
                labelText: 'Department (optional)',
                hintText: 'Computer Science & Engineering',
              ),
            ),
          ],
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
    );

    if (saved != true || !mounted) {
      disposeAfterRouteExit([nameCtrl, deptCtrl]);
      return;
    }

    final newName = nameCtrl.text.trim();
    final newDept = deptCtrl.text.trim();
    disposeAfterRouteExit([nameCtrl, deptCtrl]);

    if (!SupabaseService.isAvailable || _auth.currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sign in with Supabase to save profile changes.'),
        ),
      );
      return;
    }

    setState(() => _savingProfile = true);
    try {
      await _auth.updateProfile(
        fullName: newName.isEmpty ? null : newName,
        department: newDept.isEmpty ? null : newDept,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update profile: $e')),
      );
    } finally {
      if (mounted) setState(() => _savingProfile = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final prefs = AppPreferences.of(context);
    final scheme = Theme.of(context).colorScheme;
    final c = CollegeColors.of(context);
    final isConnected = SupabaseService.isAvailable;
    final isSignedIn = _auth.currentUser != null;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppSpacing.maxContentWidth,
          ),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            children: [
              _SettingsSection(
                title: 'Appearance',
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Theme',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Choose light, dark, or match your device.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: SegmentedButton<ThemeMode>(
                            segments: const [
                              ButtonSegment(
                                value: ThemeMode.system,
                                label: Text('Auto'),
                                icon: Icon(Icons.brightness_auto_outlined, size: 16),
                              ),
                              ButtonSegment(
                                value: ThemeMode.light,
                                label: Text('Light'),
                                icon: Icon(Icons.light_mode_outlined, size: 16),
                              ),
                              ButtonSegment(
                                value: ThemeMode.dark,
                                label: Text('Dark'),
                                icon: Icon(Icons.dark_mode_outlined, size: 16),
                              ),
                            ],
                            selected: {prefs.themeMode},
                            onSelectionChanged: (set) =>
                                prefs.setThemeMode(set.first),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Divider(),
                  SwitchListTile(
                    title: const Text('Larger text'),
                    subtitle: const Text('Increase minimum reading size across screens'),
                    value: prefs.largeText,
                    onChanged: prefs.setLargeText,
                  ),
                  const Divider(),
                  SwitchListTile(
                    title: const Text('Low-data mode'),
                    subtitle: const Text('Prefer cached views and skip heavy previews'),
                    value: prefs.lowData,
                    onChanged: prefs.setLowData,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _SettingsSection(
                title: 'Account',
                children: [
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: scheme.primaryContainer,
                      foregroundColor: scheme.onPrimaryContainer,
                      child: Text(
                        widget.userName.isNotEmpty
                            ? widget.userName[0].toUpperCase()
                            : 'U',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    title: Text(
                      widget.userName,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    subtitle: Text(
                      '${widget.userRole.toUpperCase()}'
                      '${(widget.userEmail ?? '').isNotEmpty ? ' · ${widget.userEmail}' : ''}',
                    ),
                    trailing: _savingProfile
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : TextButton(
                            onPressed: _editProfile,
                            child: const Text('Edit'),
                          ),
                  ),
                  const Divider(),
                  ListTile(
                    leading: Icon(
                      isConnected
                          ? Icons.cloud_done_outlined
                          : Icons.cloud_off_outlined,
                      color: isConnected ? c.successFg : c.warningFg,
                    ),
                    title: const Text('Backend connection'),
                    subtitle: Text(
                      isConnected
                          ? (isSignedIn
                              ? 'Connected to Supabase · Signed in'
                              : 'Connected to Supabase · Preview mode')
                          : 'Offline preview (no Supabase keys configured)',
                    ),
                  ),
                  if (_darkModeFlag != null || _qrAttendanceFlag != null) ...[
                    const Divider(),
                    ListTile(
                      leading: const Icon(Icons.flag_outlined),
                      title: const Text('Campus feature flags'),
                      subtitle: Text(
                        'Dark mode: ${_darkModeFlag == true ? 'On' : 'Off'} · '
                        'QR attendance: ${_qrAttendanceFlag == true ? 'On' : 'Off'}',
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 20),
              _SettingsSection(
                title: 'About',
                children: const [
                  ListTile(
                    leading: Icon(Icons.school_outlined),
                    title: Text('College 360'),
                    subtitle: Text('Version 1.0.0 · Modular campus companion'),
                  ),
                  Divider(),
                  ListTile(
                    leading: Icon(Icons.privacy_tip_outlined),
                    title: Text('Privacy & security'),
                    subtitle: Text(
                      'Roles are verified on the server. Preferences stay on this device.',
                    ),
                  ),
                ],
              ),
              if (prefs.saveFailed) ...[
                const SizedBox(height: 12),
                Text(
                  'Could not persist settings on this device storage.',
                  style: TextStyle(fontSize: 12, color: c.errorFg),
                ),
              ],
              if (widget.onLogout != null) ...[
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop();
                    widget.onLogout!();
                  },
                  icon: Icon(Icons.logout_rounded, size: 18, color: c.errorFg),
                  label: Text(
                    isSignedIn ? 'Sign out' : 'Exit preview',
                    style: TextStyle(color: c.errorFg),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsSection extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _SettingsSection({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final c = CollegeColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            title.toUpperCase(),
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.7,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
        Material(
          color: scheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(color: c.borderSubtle),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(children: children),
        ),
      ],
    );
  }
}
