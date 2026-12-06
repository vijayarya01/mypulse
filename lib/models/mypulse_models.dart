class TransactionItem {
  final String id;
  final String payee;
  final String mode;
  final double amount;
  final String date; // YYYY-MM-DD
  final String category;
  final String type; // 'debit' | 'credit'
  final String bank;
  final String rawSms;
  final String description;
  final String eventHead;

  TransactionItem({
    required this.id,
    required this.payee,
    required this.mode,
    required this.amount,
    required this.date,
    required this.category,
    required this.type,
    required this.bank,
    required this.rawSms,
    this.description = '',
    this.eventHead = '',
  });

  TransactionItem copyWith({
    String? id,
    String? payee,
    String? mode,
    double? amount,
    String? date,
    String? category,
    String? type,
    String? bank,
    String? rawSms,
    String? description,
    String? eventHead,
  }) {
    return TransactionItem(
      id: id ?? this.id,
      payee: payee ?? this.payee,
      mode: mode ?? this.mode,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      category: category ?? this.category,
      type: type ?? this.type,
      bank: bank ?? this.bank,
      rawSms: rawSms ?? this.rawSms,
      description: description ?? this.description,
      eventHead: eventHead ?? this.eventHead,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'payee': payee,
        'mode': mode,
        'amount': amount,
        'date': date,
        'category': category,
        'type': type,
        'bank': bank,
        'rawSms': rawSms,
        'description': description,
        'eventHead': eventHead,
      };

  factory TransactionItem.fromJson(Map<String, dynamic> j) => TransactionItem(
        id: j['id'] ?? '',
        payee: j['payee'] ?? 'Merchant',
        mode: j['mode'] ?? 'UPI',
        amount: (j['amount'] as num?)?.toDouble() ?? 0.0,
        date: j['date'] ?? '2026-12-01',
        category: j['category'] ?? 'Other',
        type: j['type'] ?? 'debit',
        bank: j['bank'] ?? 'Bank SMS',
        rawSms: j['rawSms'] ?? '',
        description: j['description'] ?? '',
        eventHead: j['eventHead'] ?? '',
      );
}

class BillReminder {
  final String id;
  final String title;
  final double amount;
  final String dueDate;
  final String mode;
  bool paid;

  BillReminder({
    required this.id,
    required this.title,
    required this.amount,
    required this.dueDate,
    required this.mode,
    this.paid = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'amount': amount,
        'dueDate': dueDate,
        'mode': mode,
        'paid': paid,
      };

  factory BillReminder.fromJson(Map<String, dynamic> j) => BillReminder(
        id: j['id'] ?? '',
        title: j['title'] ?? '',
        amount: (j['amount'] as num?)?.toDouble() ?? 0.0,
        dueDate: j['dueDate'] ?? '2026-12-05',
        mode: j['mode'] ?? 'UPI',
        paid: j['paid'] == true,
      );
}

class TenantHistoryEntry {
  final String id;
  final String date; // YYYY-MM-DD
  final String type; // 'payment' | 'reminder'
  final double amount;
  final String note;

  TenantHistoryEntry({
    required this.id,
    required this.date,
    required this.type,
    required this.amount,
    this.note = '',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date,
        'type': type,
        'amount': amount,
        'note': note,
      };

  factory TenantHistoryEntry.fromJson(Map<String, dynamic> j) =>
      TenantHistoryEntry(
        id: j['id'] ?? '',
        date: j['date'] ?? '',
        type: j['type'] ?? 'payment',
        amount: (j['amount'] as num?)?.toDouble() ?? 0.0,
        note: j['note'] ?? '',
      );
}

class TenantRentItem {
  final String id;
  final String name;
  final String floor;
  final String phone;
  final String dueDate; // YYYY-MM-DD
  final double rent;
  final double electricity;
  final double maintenance;
  final double other;
  bool received;
  String? lastReminded;
  String? agreementPath;
  String? agreementName;
  List<TenantHistoryEntry> history;

  TenantRentItem({
    required this.id,
    required this.name,
    required this.floor,
    required this.phone,
    required this.dueDate,
    required this.rent,
    this.electricity = 0,
    this.maintenance = 0,
    this.other = 0,
    this.received = false,
    this.lastReminded,
    this.agreementPath,
    this.agreementName,
    List<TenantHistoryEntry>? history,
  }) : history = history ?? [];

  double get totalDue => rent + electricity + maintenance + other;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'floor': floor,
        'phone': phone,
        'dueDate': dueDate,
        'rent': rent,
        'electricity': electricity,
        'maintenance': maintenance,
        'other': other,
        'received': received,
        'lastReminded': lastReminded,
        'agreementPath': agreementPath,
        'agreementName': agreementName,
        'history': history.map((e) => e.toJson()).toList(),
      };

  factory TenantRentItem.fromJson(Map<String, dynamic> j) => TenantRentItem(
        id: j['id'] ?? '',
        name: j['name'] ?? 'Tenant',
        floor: j['floor'] ?? 'Ground Floor',
        phone: j['phone'] ?? '',
        dueDate: j['dueDate'] ?? '2026-12-05',
        rent: (j['rent'] as num?)?.toDouble() ?? 0.0,
        electricity: (j['electricity'] as num?)?.toDouble() ?? 0.0,
        maintenance: (j['maintenance'] as num?)?.toDouble() ?? 0.0,
        other: (j['other'] as num?)?.toDouble() ?? 0.0,
        received: j['received'] == true,
        lastReminded: j['lastReminded'],
        agreementPath: j['agreementPath'],
        agreementName: j['agreementName'],
        history: (j['history'] as List?)
                ?.map((e) =>
                    TenantHistoryEntry.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
      );
}
