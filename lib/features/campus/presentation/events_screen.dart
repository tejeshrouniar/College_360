import 'package:flutter/material.dart';

import '../../../core/supabase/supabase_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/college_ui.dart';

/// Campus Events & RSVP screen synced from `public.campus_events`.
class EventsScreen extends StatefulWidget {
  const EventsScreen({super.key});

  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  final Set<String> _rsvps = {};
  List<Map<String, String>> _events = const [];
  bool _loading = true;

  static const _sample = [
    {
      'id': 'e1',
      'title': 'Annual Tech Symposium',
      'date': '09 Jan 2027 · 10:00 AM',
      'venue': 'Main Auditorium',
      'club': 'CSE Society',
    },
    {
      'id': 'e2',
      'title': 'Resume & Placement Workshop',
      'date': '15 Jan 2027 · 02:30 PM',
      'venue': 'Seminar Hall 2',
      'club': 'Placement Cell',
    },
    {
      'id': 'e3',
      'title': 'Inter-Department Cricket Cup',
      'date': '22 Jan 2027 · 08:00 AM',
      'venue': 'University Ground',
      'club': 'Sports Council',
    },
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final client = SupabaseService.client;
    if (client == null || client.auth.currentUser == null) {
      if (!mounted) return;
      setState(() {
        _events = _sample;
        _loading = false;
      });
      return;
    }

    try {
      final rows = await client
          .from(CollegeTables.campusEvents)
          .select('id, title, starts_at, location, organizer')
          .order('starts_at', ascending: true);
      final parsed = (rows as List<dynamic>).map((r) {
        final m = Map<String, dynamic>.from(r as Map);
        return {
          'id': m['id'].toString(),
          'title': (m['title'] as String?) ?? 'Event',
          'date': ((m['starts_at'] as String?) ?? '').split('T').first,
          'venue': (m['location'] as String?) ?? 'Campus',
          'club': (m['organizer'] as String?) ?? 'College 360',
        };
      }).toList();
      if (!mounted) return;
      setState(() {
        _events = parsed.isEmpty ? _sample : parsed;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _events = _sample;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = CollegeColors.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Campus Events')),
      body: _loading
          ? ListView(
              padding: const EdgeInsets.all(16),
              children: const [CollegeSkeletonBox(height: 82)],
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                children: [
                  for (final ev in _events) ...[
                    Builder(
                      builder: (context) {
                        final id = ev['id'] ?? '';
                        final going = _rsvps.contains(id);
                        return CollegeModuleCard(
                          icon: Icons.event_outlined,
                          title: ev['title'] ?? 'Event',
                          preview:
                              '${ev['date']} · ${ev['venue']}\n${ev['club']}',
                          trailingBadge: CollegeStatusPill(
                            label: going ? 'Going' : 'RSVP',
                            fg: going ? c.successFg : c.infoFg,
                            bg: going ? c.successBg : c.infoBg,
                          ),
                          onTap: () {
                            setState(() {
                              if (going) {
                                _rsvps.remove(id);
                              } else {
                                _rsvps.add(id);
                              }
                            });
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  going
                                      ? 'RSVP cancelled for ${ev['title']}.'
                                      : 'RSVP confirmed for ${ev['title']}.',
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              ),
            ),
    );
  }
}
