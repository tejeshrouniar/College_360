/// Fee invoice model with balance & status helpers.
class FeeInvoice {
  final String id;
  final String? invoiceNumber;
  final String title;
  final String category;
  final double amountDue;
  final double amountPaid;
  final String dueDate;
  final String status; // pending | partial | paid | overdue | waived
  final String? receiptUrl;

  const FeeInvoice({
    required this.id,
    this.invoiceNumber,
    required this.title,
    required this.category,
    required this.amountDue,
    required this.amountPaid,
    required this.dueDate,
    required this.status,
    this.receiptUrl,
  });

  double get balance => (amountDue - amountPaid).clamp(0.0, amountDue);
  bool get isPaid => status == 'paid' || status == 'waived' || balance <= 0;

  factory FeeInvoice.fromSupabase(Map<String, dynamic> map) {
    return FeeInvoice(
      id: (map['id'] ?? '').toString(),
      invoiceNumber: map['invoice_number'] as String?,
      title: (map['title'] ?? 'Fee Invoice').toString(),
      category: (map['category'] ?? 'tuition').toString(),
      amountDue: (map['amount_due'] as num?)?.toDouble() ?? 0.0,
      amountPaid: (map['amount_paid'] as num?)?.toDouble() ?? 0.0,
      dueDate: (map['due_date'] ?? '').toString(),
      status: (map['status'] ?? 'pending').toString(),
      receiptUrl: map['receipt_url'] as String?,
    );
  }
}

abstract final class FeeSamples {
  static const List<FeeInvoice> fallback = [
    FeeInvoice(
      id: 'f1',
      invoiceNumber: 'INV-2026-501',
      title: 'Semester 5 Tuition Fee',
      category: 'tuition',
      amountDue: 42000,
      amountPaid: 42000,
      dueDate: '2026-08-15',
      status: 'paid',
    ),
    FeeInvoice(
      id: 'f2',
      invoiceNumber: 'INV-2026-502',
      title: 'Hostel & Mess Charges',
      category: 'hostel',
      amountDue: 18500,
      amountPaid: 10000,
      dueDate: '2027-01-10',
      status: 'partial',
    ),
    FeeInvoice(
      id: 'f3',
      invoiceNumber: 'INV-2026-503',
      title: 'University Exam Fee',
      category: 'exam',
      amountDue: 2200,
      amountPaid: 0,
      dueDate: '2027-01-20',
      status: 'pending',
    ),
  ];
}
