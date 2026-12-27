import 'package:flutter/material.dart';

import '../../../core/widgets/college_ui.dart';

/// Searchable Campus Directory & Emergency Helplines.
class DirectoryScreen extends StatefulWidget {
  const DirectoryScreen({super.key});

  @override
  State<DirectoryScreen> createState() => _DirectoryScreenState();
}

class _DirectoryScreenState extends State<DirectoryScreen> {
  String _query = '';

  static const List<Map<String, String>> _contacts = [
    {
      'name': 'Academic Office / Registrar',
      'detail': 'Admin Block, Ground Floor · Mon–Sat 09:30–17:00',
      'ext': 'Ext. 101',
    },
    {
      'name': 'Controller of Examinations',
      'detail': 'Exam Cell, Block A · Hall tickets & results',
      'ext': 'Ext. 114',
    },
    {
      'name': 'Accounts & Fee Counter',
      'detail': 'Admin Block, Room 108 · Receipts & scholarships',
      'ext': 'Ext. 122',
    },
    {
      'name': 'Central Library Helpdesk',
      'detail': 'Library Building · Book renewals & e-resources',
      'ext': 'Ext. 205',
    },
    {
      'name': 'IT & Portal Support',
      'detail': 'Computer Centre · Wi-Fi, email & ERP login',
      'ext': 'Ext. 308',
    },
    {
      'name': 'Campus Security / Medical Room',
      'detail': '24×7 Emergency Desk, Main Gate',
      'ext': 'Ext. 911',
    },
  ];

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? _contacts
        : _contacts
            .where(
              (c) =>
                  (c['name'] ?? '').toLowerCase().contains(q) ||
                  (c['detail'] ?? '').toLowerCase().contains(q),
            )
            .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Campus Directory')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          TextField(
            decoration: const InputDecoration(
              hintText: 'Search office, block, or service…',
              prefixIcon: Icon(Icons.search_rounded),
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
          const SizedBox(height: 14),
          for (final c in filtered) ...[
            CollegeModuleCard(
              icon: Icons.contacts_outlined,
              title: c['name'] ?? '',
              preview: c['detail'] ?? '',
              trailingBadge: CollegeStatusPill(label: c['ext'] ?? ''),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}
