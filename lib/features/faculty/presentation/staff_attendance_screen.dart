import 'package:flutter/material.dart';

import '../../../core/location/campus_geofence.dart';
import '../../../core/supabase/supabase_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/college_ui.dart';

/// Faculty & Staff Attendance Tracker.
/// - Faculty / Staff: one-tap daily Check-In / Check-Out + own attendance log.
/// - Admin / HOD: overview & status management for all faculty/staff members.
class StaffAttendanceScreen extends StatefulWidget {
  final String userRole;
  final String userName;
  final String? userEmail;

  const StaffAttendanceScreen({
    super.key,
    this.userRole = 'faculty',
    this.userName = 'Faculty',
    this.userEmail,
  });

  @override
  State<StaffAttendanceScreen> createState() => _StaffAttendanceScreenState();
}

class _StaffAttendanceScreenState extends State<StaffAttendanceScreen> {
  bool get _isAdminOrHod =>
      widget.userRole == 'admin' || widget.userRole == 'hod';

  bool _checkedInToday = false;
  DateTime? _checkInAt;
  DateTime? _checkOutAt;
  bool _saving = false;
  String? _locationStatus;
  double? _lastDistanceMeters;

  @override
  void initState() {
    super.initState();
    CampusGeofenceStore.instance.addListener(_onGeoUpdate);
    CampusGeofenceStore.instance.load();
  }

  void _onGeoUpdate() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    CampusGeofenceStore.instance.removeListener(_onGeoUpdate);
    super.dispose();
  }

  // Preview/live staff roster for Admin & HOD monitoring
  final List<Map<String, String>> _staffRoster = [
    {
      'name': 'Dr. Meera Iyer',
      'dept': 'CSE',
      'id': 'FAC-104',
      'status': 'present',
      'time': '08:52 AM',
    },
    {
      'name': 'Prof. Rajesh Nair',
      'dept': 'CSE',
      'id': 'FAC-109',
      'status': 'late',
      'time': '09:24 AM',
    },
    {
      'name': 'Dr. Arjun Rao',
      'dept': 'ECE',
      'id': 'FAC-201',
      'status': 'on_leave',
      'time': '-',
    },
    {
      'name': 'Prof. Kavita Sen',
      'dept': 'ME',
      'id': 'FAC-305',
      'status': 'present',
      'time': '08:45 AM',
    },
  ];

  final List<Map<String, String>> _myHistory = [
    {'date': '26 Dec 2026', 'in': '08:54 AM', 'out': '04:32 PM', 'status': 'present'},
    {'date': '25 Dec 2026', 'in': '08:59 AM', 'out': '04:40 PM', 'status': 'present'},
    {'date': '24 Dec 2026', 'in': '09:21 AM', 'out': '04:35 PM', 'status': 'late'},
    {'date': '23 Dec 2026', 'in': '-', 'out': '-', 'status': 'on_leave'},
  ];

  String _formatTime(DateTime dt) {
    final h = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
    final m = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    return '$h:$m $ampm';
  }

  Future<void> _toggleCheckIn() async {
    setState(() {
      _saving = true;
      _locationStatus = null;
    });
    final now = DateTime.now();
    final today = now.toIso8601String().split('T').first;
    final client = SupabaseService.client;
    final uid = client?.auth.currentUser?.id;
    final geo = CampusGeofenceStore.instance;
    final cfg = geo.config;

    try {
      if (!_checkedInToday) {
        double? lat;
        double? lng;
        double? dist;

        if (cfg.isActive) {
          final loc = await geo.getCurrentPosition();
          if (loc.position == null) {
            if (!mounted) return;
            setState(() {
              _locationStatus = loc.error ?? 'Could not verify location.';
              _saving = false;
            });
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(_locationStatus!)),
            );
            return;
          }
          lat = loc.position!.latitude;
          lng = loc.position!.longitude;
          dist = haversineMeters(lat, lng, cfg.latitude!, cfg.longitude!);
          _lastDistanceMeters = dist;

          if (dist > cfg.radiusMeters) {
            final msg =
                'Outside campus range: you are ${formatDistance(dist)} away (allowed: ${formatDistance(cfg.radiusMeters)}).';
            if (!mounted) return;
            setState(() {
              _locationStatus = msg;
              _saving = false;
            });
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(msg)),
            );
            return;
          }
        }

        if (client != null && uid != null) {
          await client.rpc(
            'staff_check_in_geofenced',
            params: {'p_lat': lat, 'p_lng': lng},
          );
        }
        if (!mounted) return;
        setState(() {
          _checkedInToday = true;
          _checkInAt = now;
          _locationStatus = dist != null
              ? 'Verified inside campus (${formatDistance(dist)} away).'
              : null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Checked in at ${_formatTime(now)}.')),
        );
      } else if (_checkOutAt == null) {
        if (client != null && uid != null) {
          await client
              .from(CollegeTables.staffAttendance)
              .update({'check_out_at': now.toIso8601String()})
              .eq('staff_id', uid)
              .eq('attendance_date', today);
        }
        if (!mounted) return;
        setState(() => _checkOutAt = now);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Checked out at ${_formatTime(now)}.')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not record attendance: $e')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  (Color fg, Color bg, String label) _statusBadge(
    BuildContext context,
    String status,
  ) {
    final c = CollegeColors.of(context);
    return switch (status) {
      'present' => (c.successFg, c.successBg, 'Present'),
      'late' => (c.warningFg, c.warningBg, 'Late'),
      'on_leave' => (c.infoFg, c.infoBg, 'On Leave'),
      'absent' => (c.errorFg, c.errorBg, 'Absent'),
      _ => (c.infoFg, c.infoBg, status),
    };
  }

  @override
  Widget build(BuildContext context) {
    final c = CollegeColors.of(context);
    final presentCount = _staffRoster
        .where((s) => s['status'] == 'present' || s['status'] == 'late')
        .length;

    if (!_isAdminOrHod) {
      return Scaffold(
        appBar: AppBar(title: const Text('My Attendance')),
        body: _buildSelfView(context, c),
      );
    }

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Staff Attendance'),
          bottom: TabBar(
            tabs: [
              Tab(text: 'Faculty Today ($presentCount/${_staffRoster.length})'),
              const Tab(text: 'My Check-In'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildAdminRosterView(context, c, presentCount),
            _buildSelfView(context, c),
          ],
        ),
      ),
    );
  }

  Widget _buildSelfView(BuildContext context, CollegeColors c) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        CollegeHeroCard(
          eyebrow: 'TODAY · FACULTY ATTENDANCE',
          title: _checkedInToday
              ? (_checkOutAt != null ? 'Shift Completed' : 'Checked In')
              : 'Not Checked In Yet',
          subtitle: _checkedInToday
              ? 'In: ${_formatTime(_checkInAt!)}'
                  '${_checkOutAt != null ? ' · Out: ${_formatTime(_checkOutAt!)}' : ''}'
              : 'Tap below to record your daily attendance.',
        ),
        const SizedBox(height: 14),
        if (CampusGeofenceStore.instance.config.isActive ||
            _locationStatus != null) ...[
          CollegeModuleCard(
            icon: Icons.location_on_outlined,
            title: CampusGeofenceStore.instance.config.isActive
                ? 'Campus Geofence: ${formatDistance(CampusGeofenceStore.instance.config.radiusMeters)}'
                : 'Location Check',
            preview: _locationStatus ??
                'You must be within ${formatDistance(CampusGeofenceStore.instance.config.radiusMeters)} of ${CampusGeofenceStore.instance.config.campusName} to check in.',
            iconColor: _lastDistanceMeters != null &&
                    _lastDistanceMeters! <=
                        CampusGeofenceStore.instance.config.radiusMeters
                ? c.successFg
                : c.infoFg,
            iconBg: _lastDistanceMeters != null &&
                    _lastDistanceMeters! <=
                        CampusGeofenceStore.instance.config.radiusMeters
                ? c.successBg
                : c.infoBg,
          ),
          const SizedBox(height: 12),
        ],
        CollegeOneLineButton(
          label: _saving
              ? 'Saving...'
              : (!_checkedInToday
                  ? 'Check In Now'
                  : (_checkOutAt == null ? 'Check Out Now' : 'Completed for Today')),
          icon: !_checkedInToday
              ? Icons.login_rounded
              : Icons.logout_rounded,
          onPressed: (_saving || _checkOutAt != null) ? null : _toggleCheckIn,
        ),
        const SizedBox(height: 18),
        const Row(
          children: [
            Expanded(
              child: CollegeStatTile(label: 'Present (month)', value: '19 / 21'),
            ),
            SizedBox(width: 10),
            Expanded(
              child: CollegeStatTile(label: 'Leaves taken', value: '1'),
            ),
          ],
        ),
        const SizedBox(height: 18),
        const CollegeSectionHeader(title: 'Recent Log'),
        const SizedBox(height: 8),
        for (final row in _myHistory) ...[
          Builder(
            builder: (context) {
              final badge = _statusBadge(context, row['status'] ?? 'present');
              return CollegeModuleCard(
                icon: Icons.event_available_outlined,
                title: row['date'] ?? '',
                preview: 'In: ${row['in']} · Out: ${row['out']}',
                trailingBadge: CollegeStatusPill(
                  label: badge.$3,
                  fg: badge.$1,
                  bg: badge.$2,
                ),
              );
            },
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _buildAdminRosterView(
    BuildContext context,
    CollegeColors c,
    int presentCount,
  ) {
    final onLeave = _staffRoster.where((s) => s['status'] == 'on_leave').length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        Row(
          children: [
            Expanded(
              child: CollegeStatTile(
                label: 'Present Today',
                value: '$presentCount / ${_staffRoster.length}',
                valueColor: c.successFg,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: CollegeStatTile(
                label: 'On Leave',
                value: '$onLeave',
                valueColor: c.infoFg,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        for (var i = 0; i < _staffRoster.length; i++) ...[
          Builder(
            builder: (context) {
              final s = _staffRoster[i];
              final badge = _statusBadge(context, s['status'] ?? 'present');
              return CollegeModuleCard(
                icon: Icons.badge_outlined,
                title: '${s['name']} (${s['id']})',
                preview: '${s['dept']} Dept · Check-in: ${s['time']}',
                trailingBadge: PopupMenuButton<String>(
                  initialValue: s['status'],
                  onSelected: (next) =>
                      setState(() => _staffRoster[i]['status'] = next),
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'present', child: Text('Present')),
                    PopupMenuItem(value: 'late', child: Text('Late')),
                    PopupMenuItem(value: 'on_leave', child: Text('On Leave')),
                    PopupMenuItem(value: 'absent', child: Text('Absent')),
                  ],
                  child: CollegeStatusPill(
                    label: badge.$3,
                    fg: badge.$1,
                    bg: badge.$2,
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}
