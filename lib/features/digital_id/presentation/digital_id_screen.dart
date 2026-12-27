import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/supabase/supabase_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/college_ui.dart';

/// Offline-ready Digital Student / Faculty ID card with QR code.
class DigitalIdScreen extends StatefulWidget {
  final String fallbackName;
  final String fallbackRole;

  const DigitalIdScreen({
    super.key,
    this.fallbackName = 'College 360 Member',
    this.fallbackRole = 'Student',
  });

  @override
  State<DigitalIdScreen> createState() => _DigitalIdScreenState();
}

class _DigitalIdScreenState extends State<DigitalIdScreen> {
  String _name = '';
  String _role = '';
  String _idCode = 'C360-OFFLINE';
  String _department = 'Computer Science & Engineering';
  String _semester = 'Semester 5';
  String _email = '';

  @override
  void initState() {
    super.initState();
    _name = widget.fallbackName;
    _role = widget.fallbackRole;
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final client = SupabaseService.client;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;

    try {
      final profile = await client
          .from(CollegeTables.profiles)
          .select('full_name, email, roll_number, employee_id, department, semester')
          .eq('id', user.id)
          .maybeSingle();

      if (!mounted || profile == null) return;
      setState(() {
        _name = (profile['full_name'] as String?)?.trim().isNotEmpty == true
            ? profile['full_name'] as String
            : widget.fallbackName;
        _email = (profile['email'] as String?) ?? (user.email ?? '');
        _idCode = (profile['roll_number'] as String?) ??
            (profile['employee_id'] as String?) ??
            'C360-${user.id.substring(0, 8).toUpperCase()}';
        _department = (profile['department'] as String?) ?? _department;
        final sem = profile['semester'];
        if (sem != null) _semester = 'Semester $sem';
      });
    } catch (_) {
      // Keep offline fallback card cleanly.
    }
  }

  @override
  Widget build(BuildContext context) {
    final qrPayload = 'COLLEGE360-ID:$_idCode:$_name';

    return Scaffold(
      appBar: AppBar(title: const Text('Digital ID')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: AppTheme.heroGradient,
              borderRadius: BorderRadius.circular(24),
              boxShadow: AppTheme.heroShadow,
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'COLLEGE 360',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Color(0xFFF2D8DF),
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.4,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    CollegeStatusPill(
                      label: _role.toUpperCase(),
                      fg: AppTheme.burgundyDark,
                      bg: Colors.white,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                CircleAvatar(
                  radius: 34,
                  backgroundColor: Colors.white.withValues(alpha: 0.16),
                  child: const Icon(
                    Icons.person_rounded,
                    size: 38,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  _name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _idCode,
                  style: AppTheme.numericStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFFF2D8DF),
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: QrImageView(
                    data: qrPayload,
                    size: 180,
                    backgroundColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Available offline for gate, library & exam check-in',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFFEBD2D9),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppTheme.card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.borderSubtle),
              boxShadow: AppTheme.softShadow,
            ),
            child: Column(
              children: [
                _IdRow(label: 'Department', value: _department),
                const Divider(height: 20),
                _IdRow(label: 'Term', value: _semester),
                if (_email.isNotEmpty) ...[
                  const Divider(height: 20),
                  _IdRow(label: 'Email', value: _email),
                ],
                const Divider(height: 20),
                const _IdRow(label: 'Validity', value: 'Academic Year 2026–27'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _IdRow extends StatelessWidget {
  final String label;
  final String value;

  const _IdRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
