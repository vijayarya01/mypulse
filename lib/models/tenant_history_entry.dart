class TenantHistoryEntry {
  final String id;
  final DateTime date;
  final String type; // 'payment' or 'reminder'
  final String title;
  final double amount;
  final String channel; // 'WhatsApp', 'SMS', 'Email', 'Share', 'Manual'
  final String note;

  const TenantHistoryEntry({
    required this.id,
    required this.date,
    required this.type,
    required this.title,
    required this.amount,
    this.channel = 'Manual',
    this.note = '',
  });
}
