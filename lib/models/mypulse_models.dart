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

  factory TransactionItem.fromJson(Map<String, dynamic> json) => TransactionItem(
        id: json['id'] ?? '',
        payee: json['payee'] ?? '',
        mode: json['mode'] ?? '',
        amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
        date: json['date'] ?? '',
        category: json['category'] ?? '',
        type: json['type'] ?? '',
        bank: json['bank'] ?? '',
        rawSms: json['rawSms'] ?? '',
        description: json['description'] ?? '',
        eventHead: json['eventHead'] ?? '',
      );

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
}

class TenantHistoryEntry {
  final String timestamp;
  final String action;
  final String details;

  TenantHistoryEntry({
    required this.timestamp,
    required this.action,
    required this.details,
  });

  Map<String, dynamic> toJson() => {
        'timestamp': timestamp,
        'action': action,
        'details': details,
      };

  factory TenantHistoryEntry.fromJson(Map<String, dynamic> json) => TenantHistoryEntry(
        timestamp: json['timestamp'] ?? '',
        action: json['action'] ?? '',
        details: json['details'] ?? '',
      );
}

class TenantRentItem {
  final String id;
  final String name;
  final String phone;
  final double amount;
  final String dueDate;
  final bool received;
  final String? lastReminderDate;
  final String? receivedDate;
  final String? agreementPath;
  final String? agreementName;
  final List<TenantHistoryEntry> history;

  TenantRentItem({
    required this.id,
    required this.name,
    required this.phone,
    required this.amount,
    required this.dueDate,
    this.received = false,
    this.lastReminderDate,
    this.receivedDate,
    this.agreementPath,
    this.agreementName,
    this.history = const [],
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'amount': amount,
        'dueDate': dueDate,
        'received': received,
        'lastReminderDate': lastReminderDate,
        'receivedDate': receivedDate,
        'agreementPath': agreementPath,
        'agreementName': agreementName,
        'history': history.map((e) => e.toJson()).toList(),
      };

  factory TenantRentItem.fromJson(Map<String, dynamic> json) => TenantRentItem(
        id: json['id'] ?? '',
        name: json['name'] ?? '',
        phone: json['phone'] ?? '',
        amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
        dueDate: json['dueDate'] ?? '',
        received: json['received'] ?? false,
        lastReminderDate: json['lastReminderDate'],
        receivedDate: json['receivedDate'],
        agreementPath: json['agreementPath'],
        agreementName: json['agreementName'],
        history: (json['history'] as List<dynamic>?)
                ?.map((e) => TenantHistoryEntry.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
      );

  TenantRentItem copyWith({
    String? id,
    String? name,
    String? phone,
    double? amount,
    String? dueDate,
    bool? received,
    String? lastReminderDate,
    String? receivedDate,
    String? agreementPath,
    String? agreementName,
    List<TenantHistoryEntry>? history,
  }) {
    return TenantRentItem(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      amount: amount ?? this.amount,
      dueDate: dueDate ?? this.dueDate,
      received: received ?? this.received,
      lastReminderDate: lastReminderDate ?? this.lastReminderDate,
      receivedDate: receivedDate ?? this.receivedDate,
      agreementPath: agreementPath ?? this.agreementPath,
      agreementName: agreementName ?? this.agreementName,
      history: history ?? this.history,
    );
  }
}
