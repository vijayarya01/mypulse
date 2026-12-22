import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;

class PulseSeedEntry {
  const PulseSeedEntry({
    required this.id,
    required this.type,
    required this.title,
    required this.amount,
    required this.category,
    required this.source,
    required this.date,
    required this.isCredit,
    this.eventHead,
    this.notes,
  });

  final String id;
  final String type; // 'expense' | 'income'
  final String title;
  final double amount;
  final String category;
  final String source;
  final String date;
  final bool isCredit;
  final String? eventHead;
  final String? notes;

  factory PulseSeedEntry.fromJson(Map<String, dynamic> json) {
    return PulseSeedEntry(
      id: json['id'] as String,
      type: json['type'] as String,
      title: json['title'] as String,
      amount: (json['amount'] as num).toDouble(),
      category: json['category'] as String,
      source: json['source'] as String,
      date: json['date'] as String,
      isCredit: json['isCredit'] as bool? ?? false,
      eventHead: json['eventHead'] as String?,
      notes: json['notes'] as String?,
    );
  }
}

class PulseSeedLoader {
  const PulseSeedLoader._();

  static const String assetJsonPath = 'assets/data/mypulse_seed_entries.json';

  static Future<List<PulseSeedEntry>> loadEntries() async {
    final raw = await rootBundle.loadString(assetJsonPath);
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final list = (decoded['entries'] as List<dynamic>? ?? const []);
    return list
        .map((e) => PulseSeedEntry.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
