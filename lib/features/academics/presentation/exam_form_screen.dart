import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/data/academic_models.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/college_ui.dart';

/// Examination Form submission & server-backed verification workflow.
/// - Students: fill/submit exam form with automated attendance & fee checks,
///   track status, and view QR-verified hall ticket once issued.
/// - Faculty / HOD / Admin: review queue, verify/reject with remarks, and
///   issue official hall tickets with unique verification QR codes.
class ExamFormScreen extends StatefulWidget {
  final String userRole;
  final String userName;
  final String? userEmail;

  const ExamFormScreen({
    super.key,
    this.userRole = 'student',
    this.userName = 'Student',
    this.userEmail,
  });

  @override
  State<ExamFormScreen> createState() => _ExamFormScreenState();
}

class _ExamFormScreenState extends State<ExamFormScreen> {
  final CampusDirectoryStore _dir = CampusDirectoryStore.instance;
  final _receiptCtrl = TextEditingController();
  final _backlogCtrl = TextEditingController();
  final Set<String> _selectedCourses = {'CS501', 'CS502', 'CS503'};
  bool _declaration = false;
  bool _submitting = false;
  String _examSession = 'May-June 2027';

  bool get _canVerify =>
      widget.userRole == 'admin' ||
      widget.userRole == 'hod' ||
      widget.userRole == 'faculty';

  @override
  void initState() {
    super.initState();
    _dir.addListener(_onUpdate);
    final match = _dir.lookupByEmail(widget.userEmail);
    if (match != null && match.courseCodes.isNotEmpty) {
      _selectedCourses
        ..clear()
        ..addAll(match.courseCodes);
    }
    _dir.refreshAll();
  }

  void _onUpdate() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _dir.removeListener(_onUpdate);
    _receiptCtrl.dispose();
    _backlogCtrl.dispose();
    super.dispose();
  }

  (Color fg, Color bg, String label) _statusStyle(
    BuildContext context,
    String status,
  ) {
    final c = CollegeColors.of(context);
    return switch (status) {
      'hall_ticket_issued' => (c.successFg, c.successBg, 'Hall Ticket Issued'),
      'verified' => (c.successFg, c.successBg, 'Verified'),
      'rejected' => (c.errorFg, c.errorBg, 'Rejected'),
      'under_review' => (c.infoFg, c.infoBg, 'Under Review'),
      'submitted' => (c.warningFg, c.warningBg, 'Submitted'),
      _ => (c.infoFg, c.infoBg, 'Draft'),
    };
  }

  void _showHallTicket(ExamFormRecord form) {
    final c = CollegeColors.of(context);
    final qrData =
        '${form.verificationCode ?? form.id}|${form.rollNumber}|${form.examSession}';
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Verified Hall Ticket',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              '${form.examSession} · Sem ${form.semester}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            if (form.hallTicketNumber != null)
              CollegeStatusPill(
                label: form.hallTicketNumber!,
                fg: c.successFg,
                bg: c.successBg,
              ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: c.borderSubtle),
              ),
              child: QrImageView(
                data: qrData,
                size: 180,
                backgroundColor: Colors.white,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              '${form.studentName} · ${form.rollNumber} · ${form.classCode}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 4),
            Text(
              'Papers: ${form.courseCodes.join(', ')}',
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: CollegeOneLineButton(
                label: 'Close',
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submitForm() async {
    if (!_declaration) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please accept the declaration before submitting.'),
        ),
      );
      return;
    }
    if (_selectedCourses.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select at least one course.')),
      );
      return;
    }

    setState(() => _submitting = true);
    final profile = _dir.lookupByEmail(widget.userEmail);
    final backlogs = _backlogCtrl.text
        .split(',')
        .map((e) => e.trim().toUpperCase())
        .where((e) => e.isNotEmpty)
        .toList();

    final record = await _dir.submitStudentExamForm(
      studentName: profile?.fullName ?? widget.userName,
      rollNumber: profile?.rollNumber ?? 'CS2024001',
      classCode: profile?.classCode ?? 'CSE-S5-A',
      examSession: _examSession,
      semester: profile?.semester ?? 5,
      courseCodes: _selectedCourses.toList()..sort(),
      backlogCodes: backlogs,
      feeReceiptRef: _receiptCtrl.text,
      declarationAccepted: _declaration,
      attendancePercent: 77.2,
      feesCleared: _receiptCtrl.text.trim().isNotEmpty,
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          record.isEligible
              ? 'Exam form submitted and passed auto-checks!'
              : 'Exam form submitted (flagged: ${record.eligibilityNotes}).',
        ),
      ),
    );
  }

  Future<void> _reviewForm(ExamFormRecord form, String targetStatus) async {
    final remarksCtrl = TextEditingController();
    final needsRemark = targetStatus == 'rejected';
    final ok = needsRemark
        ? await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Reject exam form'),
              content: TextField(
                controller: remarksCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Reason for rejection',
                  hintText: 'e.g. Fee receipt mismatch or attendance below 75%',
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Reject'),
                ),
              ],
            ),
          )
        : true;
    final remark = remarksCtrl.text.trim();
    remarksCtrl.dispose();
    if (ok != true || !mounted) return;

    await _dir.verifyExamForm(
      formId: form.id,
      newStatus: targetStatus,
      remarks: remark.isEmpty ? null : remark,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Form ${form.rollNumber} updated to ${targetStatus.replaceAll('_', ' ')}.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = CollegeColors.of(context);
    final profile = _dir.lookupByEmail(widget.userEmail);
    final allCourses = const [
      'CS501',
      'CS502',
      'CS503',
      'CS504',
      'CS505',
      'CS506',
    ];
    final previewCheck = evaluateExamEligibility(
      attendancePercent: 77.2,
      feesCleared: _receiptCtrl.text.trim().isNotEmpty,
      courseCodes: _selectedCourses.toList(),
    );

    if (!_canVerify) {
      return Scaffold(
        appBar: AppBar(title: const Text('Examination Form')),
        body: _buildStudentBody(
          context,
          profile: profile,
          allCourses: allCourses,
          previewCheck: previewCheck,
          c: c,
        ),
      );
    }

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Exam Form & Verification'),
          bottom: TabBar(
            tabs: [
              Tab(text: 'Verification Queue (${_dir.examForms.length})'),
              const Tab(text: 'Student Form'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildVerifierBody(context, c),
            _buildStudentBody(
              context,
              profile: profile,
              allCourses: allCourses,
              previewCheck: previewCheck,
              c: c,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStudentBody(
    BuildContext context, {
    required RosterEntry? profile,
    required List<String> allCourses,
    required ({bool eligible, String notes}) previewCheck,
    required CollegeColors c,
  }) {
    final myForms = _dir.examForms;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        CollegeHeroCard(
          eyebrow: _examSession.toUpperCase(),
          title: profile?.fullName ?? widget.userName,
          subtitle:
              '${profile?.rollNumber ?? 'CS2024001'} · ${profile?.classCode ?? 'CSE-S5-A'} · Sem ${profile?.semester ?? 5}',
        ),
        const SizedBox(height: 14),
        if (myForms.isNotEmpty) ...[
          const CollegeSectionHeader(title: 'Submitted Forms'),
          const SizedBox(height: 8),
          for (final f in myForms) ...[
            Builder(
              builder: (context) {
                final st = _statusStyle(context, f.status);
                return CollegeModuleCard(
                  icon: Icons.description_outlined,
                  title: '${f.examSession} · Sem ${f.semester}',
                  preview:
                      'Courses: ${f.courseCodes.join(', ')}\n'
                      'Attendance: ${f.attendancePercent.toStringAsFixed(1)}% · Fee: ${f.feeStatus}'
                      '${f.verifierRemarks != null ? '\nNote: ${f.verifierRemarks}' : ''}',
                  trailingBadge: CollegeStatusPill(
                    label: st.$3,
                    fg: st.$1,
                    bg: st.$2,
                  ),
                  onTap: (f.status == 'verified' ||
                          f.status == 'hall_ticket_issued')
                      ? () => _showHallTicket(f)
                      : null,
                );
              },
            ),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 6),
        ],
        const CollegeSectionHeader(title: 'Fill / Update Exam Form'),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          initialValue: _examSession,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Exam Session'),
          items: const [
            DropdownMenuItem(
              value: 'May-June 2027',
              child: Text('May-June 2027 (Regular)'),
            ),
            DropdownMenuItem(
              value: 'Nov-Dec 2027',
              child: Text('Nov-Dec 2027 (Winter)'),
            ),
          ],
          onChanged: (v) => setState(() => _examSession = v ?? _examSession),
        ),
        const SizedBox(height: 12),
        Text(
          'Select courses appearing for exam:',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final code in allCourses)
              FilterChip(
                label: Text(code),
                selected: _selectedCourses.contains(code),
                onSelected: (sel) => setState(() {
                  if (sel) {
                    _selectedCourses.add(code);
                  } else {
                    _selectedCourses.remove(code);
                  }
                }),
              ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _backlogCtrl,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(
            labelText: 'Backlog course codes (optional)',
            hintText: 'e.g. CS302, CS401',
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _receiptCtrl,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            labelText: 'Fee receipt reference',
            hintText: 'e.g. RCP-2027-4410',
          ),
        ),
        const SizedBox(height: 12),
        CollegeModuleCard(
          icon: previewCheck.eligible
              ? Icons.verified_outlined
              : Icons.warning_amber_rounded,
          title: previewCheck.eligible
              ? 'Automated check: Eligible'
              : 'Automated check: Needs attention',
          preview: previewCheck.notes,
          iconColor: previewCheck.eligible ? c.successFg : c.warningFg,
          iconBg: previewCheck.eligible ? c.successBg : c.warningBg,
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text(
            'I declare that the subjects and fee details entered above are accurate.',
            style: TextStyle(fontSize: 13),
          ),
          value: _declaration,
          onChanged: (v) => setState(() => _declaration = v ?? false),
        ),
        const SizedBox(height: 8),
        CollegeOneLineButton(
          label: _submitting ? 'Submitting...' : 'Submit Exam Form',
          icon: Icons.send_rounded,
          onPressed: _submitting ? null : _submitForm,
        ),
      ],
    );
  }

  Widget _buildVerifierBody(BuildContext context, CollegeColors c) {
    final forms = _dir.examForms;
    if (forms.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          CollegeModuleCard(
            icon: Icons.inbox_outlined,
            title: 'Queue is clear',
            preview: 'No exam forms pending verification.',
          ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        for (final f in forms) ...[
          Builder(
            builder: (context) {
              final st = _statusStyle(context, f.status);
              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: c.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${f.studentName} (${f.rollNumber})',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        CollegeStatusPill(
                          label: st.$3,
                          fg: st.$1,
                          bg: st.$2,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${f.classCode} · ${f.examSession} · Sem ${f.semester}\n'
                      'Courses: ${f.courseCodes.join(', ')}'
                      '${f.backlogCodes.isNotEmpty ? ' · Backlogs: ${f.backlogCodes.join(', ')}' : ''}\n'
                      'Attendance: ${f.attendancePercent.toStringAsFixed(1)}% · '
                      'Fee: ${f.feeStatus}'
                      '${f.feeReceiptRef != null ? ' (${f.feeReceiptRef})' : ''}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    if (f.eligibilityNotes.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        f.eligibilityNotes,
                        style: TextStyle(
                          fontSize: 12,
                          color: f.isEligible ? c.successFg : c.warningFg,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (f.status == 'submitted' ||
                            f.status == 'under_review')
                          FilledButton.tonalIcon(
                            onPressed: () => _reviewForm(f, 'verified'),
                            icon: const Icon(Icons.verified_outlined, size: 16),
                            label: const Text('Verify'),
                          ),
                        if (f.status == 'verified' ||
                            f.status == 'submitted')
                          FilledButton.icon(
                            onPressed: () =>
                                _reviewForm(f, 'hall_ticket_issued'),
                            icon: const Icon(Icons.qr_code_2_rounded, size: 16),
                            label: const Text('Issue Hall Ticket'),
                          ),
                        if (f.status == 'hall_ticket_issued' ||
                            f.status == 'verified')
                          OutlinedButton.icon(
                            onPressed: () => _showHallTicket(f),
                            icon: const Icon(Icons.visibility_outlined, size: 16),
                            label: const Text('View QR'),
                          ),
                        if (f.status != 'rejected' &&
                            f.status != 'hall_ticket_issued')
                          TextButton(
                            onPressed: () => _reviewForm(f, 'rejected'),
                            child: Text(
                              'Reject',
                              style: TextStyle(color: c.errorFg),
                            ),
                          ),
                      ],
                    ),
                  ],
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
