import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/supabase/supabase_service.dart';
import '../../../core/theme/app_theme.dart';

/// Realistic institutional Digital Student / Faculty ID card with offline QR.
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
          .select(
            'full_name, email, roll_number, employee_id, department, semester',
          )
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

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'C3';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final c = CollegeColors.of(context);
    final qrPayload = 'COLLEGE360-ID:$_idCode:$_name';

    return Scaffold(
      appBar: AppBar(title: const Text('Digital ID')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            children: [
              // Physical-card proportions: crisp white/dark surface with thin
              // institutional burgundy header band and lanyard slot.
              Container(
                decoration: BoxDecoration(
                  color: scheme.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: c.borderSubtle, width: 1.2),
                  boxShadow: AppTheme.heroShadow,
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Institutional Header Band
                    Container(
                      color: AppTheme.burgundyPrimary,
                      padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
                      child: Column(
                        children: [
                          // Subtle lanyard slot
                          Container(
                            width: 44,
                            height: 5,
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.28),
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                          Row(
                            children: [
                              Container(
                                width: 30,
                                height: 30,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(
                                  Icons.school_rounded,
                                  color: Colors.white,
                                  size: 18,
                                ),
                              ),
                              const SizedBox(width: 10),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'COLLEGE 360',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 1.1,
                                      ),
                                    ),
                                    Text(
                                      'CAMPUS IDENTITY CARD',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Color(0xFFEED9E0),
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 0.9,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    // Identity Body
                    Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Photo / Initials Frame
                              Container(
                                width: 72,
                                height: 86,
                                decoration: BoxDecoration(
                                  color: c.surfaceSubtle,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: c.borderSubtle),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  _initials(_name),
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                    color: scheme.primary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _name,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge
                                          ?.copyWith(fontSize: 18),
                                    ),
                                    const SizedBox(height: 4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: c.infoBg,
                                        borderRadius: BorderRadius.circular(5),
                                      ),
                                      child: Text(
                                        _role.toUpperCase(),
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.5,
                                          color: c.infoFg,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      _idCode,
                                      style: AppTheme.numericStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: scheme.onSurface,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      _semester,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          const Divider(),
                          const SizedBox(height: 12),
                          _IdRow(label: 'Department', value: _department),
                          if (_email.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            _IdRow(label: 'Email', value: _email),
                          ],
                          const SizedBox(height: 8),
                          const _IdRow(label: 'Valid Thru', value: 'May 2027'),
                          const SizedBox(height: 16),
                          // High-contrast QR verification strip
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppTheme.borderSubtle),
                            ),
                            child: Column(
                              children: [
                                QrImageView(
                                  data: qrPayload,
                                  size: 148,
                                  backgroundColor: Colors.white,
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'Scan at library, gate & exam desk · Works offline',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppTheme.textSecondary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Subtle footer bar
                    Container(
                      color: c.surfaceSubtle,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 10,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'AY 2026–27',
                            style: AppTheme.numericStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              'Official Digital Pass',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.end,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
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
    final scheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 84,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: scheme.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}
