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
  String? reminderNote;
  bool isFormerTenant;
  String? vacatedDate; // YYYY-MM-DD
  List<TenantHistoryEntry> history;

  TenantRentItem({
    required this.id,
    required this.name,
    required this.floor,
    required this.phone,
    required this.dueDate,
    required this.rent,
    required this.electricity,
    required this.maintenance,
    required this.other,
    required this.received,
    this.lastReminded,
    this.agreementPath,
    this.agreementName,
    this.reminderNote,
    this.isFormerTenant = false,
    this.vacatedDate,
    List<TenantHistoryEntry>? history,
  }) : history = history ?? [];

  double get totalDue => rent + electricity + maintenance + other;

  TenantRentItem copyWith({
    String? id,
    String? name,
    String? floor,
    String? phone,
    String? dueDate,
    double? rent,
    double? electricity,
    double? maintenance,
    double? other,
    bool? received,
    String? lastReminded,
    String? agreementPath,
    String? agreementName,
    String? reminderNote,
    bool? isFormerTenant,
    String? vacatedDate,
    List<TenantHistoryEntry>? history,
  }) {
    return TenantRentItem(
      id: id ?? this.id,
      name: name ?? this.name,
      floor: floor ?? this.floor,
      phone: phone ?? this.phone,
      dueDate: dueDate ?? this.dueDate,
      rent: rent ?? this.rent,
      electricity: electricity ?? this.electricity,
      maintenance: maintenance ?? this.maintenance,
      other: other ?? this.other,
      received: received ?? this.received,
      lastReminded: lastReminded ?? this.lastReminded,
      agreementPath: agreementPath ?? this.agreementPath,
      agreementName: agreementName ?? this.agreementName,
      reminderNote: reminderNote ?? this.reminderNote,
      isFormerTenant: isFormerTenant ?? this.isFormerTenant,
      vacatedDate: vacatedDate ?? this.vacatedDate,
      history: history ?? List<TenantHistoryEntry>.from(this.history),
    );
  }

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
        'reminderNote': reminderNote,
        'isFormerTenant': isFormerTenant,
        'vacatedDate': vacatedDate,
        'history': history.map((e) => e.toJson()).toList(),
      };

  factory TenantRentItem.fromJson(Map<String, dynamic> json) {
    final rawHistory = json['history'] as List<dynamic>? ?? const [];
    return TenantRentItem(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      floor: json['floor'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      dueDate: json['dueDate'] as String? ?? '',
      rent: (json['rent'] as num?)?.toDouble() ?? 0,
      electricity: (json['electricity'] as num?)?.toDouble() ?? 0,
      maintenance: (json['maintenance'] as num?)?.toDouble() ?? 0,
      other: (json['other'] as num?)?.toDouble() ?? 0,
      received: json['received'] as bool? ?? false,
      lastReminded: json['lastReminded'] as String?,
      agreementPath: json['agreementPath'] as String?,
      agreementName: json['agreementName'] as String?,
      reminderNote: json['reminderNote'] as String?,
      isFormerTenant: json['isFormerTenant'] as bool? ?? false,
      vacatedDate: json['vacatedDate'] as String?,
      history: rawHistory
          .whereType<Map<String, dynamic>>()
          .map(TenantHistoryEntry.fromJson)
          .toList(),
    );
  }
}
