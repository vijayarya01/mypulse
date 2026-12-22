import 'dart:convert';

class ParsedTransactionAlert {
  const ParsedTransactionAlert({
    required this.dedupeHash,
    required this.senderId,
    required this.sourceChannel,
    required this.rawMessage,
    required this.isCredit,
    required this.amount,
    required this.paymentMode,
    required this.counterparty,
    required this.occurredAt,
  });

  final String dedupeHash;
  final String senderId;
  final String sourceChannel; // 'SMS' | 'Notification' | 'Shortcut'
  final String rawMessage;
  final bool isCredit;
  final double amount;
  final String paymentMode;
  final String counterparty;
  final DateTime occurredAt;

  String get typeLabel => isCredit ? 'Credit (Income)' : 'Debit (Expense)';
}

class ZeroLossSmsParser {
  const ZeroLossSmsParser._();

  static final RegExp _otpOrIgnore = RegExp(
    r'\b(otp|one[\s-]?time[\s-]?password|verification code|verify|login code|promo|offer|cashback up to|flat \d+% off|delivered|dispatched|shipped)\b',
    caseSensitive: false,
  );

  static final RegExp _creditVerb = RegExp(
    r'\b(credited|received|deposited|refunded|cr\.?\b)\b',
    caseSensitive: false,
  );

  static final RegExp _debitVerb = RegExp(
    r'\b(debited|spent|paid|sent|withdrawn|charged|purchase|dr\.?\b)\b',
    caseSensitive: false,
  );

  static final RegExp _amountRegex = RegExp(
    r'(?:inr|rs\.?|₹)\s*([0-9][0-9,]*(?:\.[0-9]{1,2})?)',
    caseSensitive: false,
  );

  static final RegExp _counterpartyRegex = RegExp(
    r'(?:to|at|from|via|vpa|info:|merchant)\s+([A-Za-z0-9@._\-\s]{2,32}?)(?=\s+(?:on|ref|upi|avl|bal|using|via|not you|$)|[.,;])',
    caseSensitive: false,
  );

  /// Strict parse: returns null if the message is NOT a clear credit/debit alert.
  static ParsedTransactionAlert? parse({
    required String rawMessage,
    required String senderId,
    required DateTime receivedAt,
    String sourceChannel = 'SMS',
  }) {
    final normalized = rawMessage.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (normalized.isEmpty) return null;

    // Strictly reject OTPs, promos, and delivery updates
    if (_otpOrIgnore.hasMatch(normalized)) return null;

    final hasCredit = _creditVerb.hasMatch(normalized);
    final hasDebit = _debitVerb.hasMatch(normalized);
    if (!hasCredit && !hasDebit) return null;

    final amountMatch = _amountRegex.firstMatch(normalized);
    if (amountMatch == null) return null;

    final cleanedAmount = amountMatch.group(1)!.replaceAll(',', '');
    final amount = double.tryParse(cleanedAmount);
    if (amount == null || amount <= 0) return null;

    // If both appear, prefer the first occurrence in the sentence
    final bool isCredit;
    if (hasCredit && hasDebit) {
      final cIdx = _creditVerb.firstMatch(normalized)!.start;
      final dIdx = _debitVerb.firstMatch(normalized)!.start;
      isCredit = cIdx < dIdx;
    } else {
      isCredit = hasCredit;
    }

    final mode = _detectMode(normalized);
    final cpMatch = _counterpartyRegex.firstMatch(normalized);
    final counterparty = cpMatch?.group(1)?.trim().isNotEmpty == true
        ? cpMatch!.group(1)!.trim()
        : (isCredit ? 'Unknown Sender' : 'Unknown Merchant');

    // Deterministic hash for idempotent deduplication (minute-bucketed timestamp)
    final minuteBucket =
        '${receivedAt.year}-${receivedAt.month}-${receivedAt.day}-${receivedAt.hour}-${receivedAt.minute}';
    final hashSource =
        '${senderId.toUpperCase()}|${isCredit ? 'CR' : 'DR'}|${amount.toStringAsFixed(2)}|$minuteBucket|${normalized.toLowerCase()}';
    final dedupeHash = base64Url.encode(utf8.encode(hashSource)).replaceAll('=', '');

    return ParsedTransactionAlert(
      dedupeHash: dedupeHash,
      senderId: senderId,
      sourceChannel: sourceChannel,
      rawMessage: rawMessage,
      isCredit: isCredit,
      amount: amount,
      paymentMode: mode,
      counterparty: counterparty,
      occurredAt: receivedAt,
    );
  }

  static String _detectMode(String text) {
    final lower = text.toLowerCase();
    if (lower.contains('upi') || lower.contains('@')) return 'UPI';
    if (lower.contains('imps')) return 'IMPS';
    if (lower.contains('neft')) return 'NEFT';
    if (lower.contains('rtgs')) return 'RTGS';
    if (lower.contains('credit card')) return 'Credit Card';
    if (lower.contains('debit card')) return 'Debit Card';
    if (lower.contains('atm')) return 'ATM';
    if (lower.contains('auto-debit') || lower.contains('mandate')) return 'Auto-Debit';
    if (lower.contains('netbanking') || lower.contains('net banking')) return 'NetBanking';
    return 'Bank Alert';
  }
}
