import 'package:intl/intl.dart';

class ParsedSmsResult {
  final bool isOtpBlocked;
  final String payee;
  final double amount;
  final String mode;
  final String date;
  final String category;
  final String type;
  final String bank;

  ParsedSmsResult({
    this.isOtpBlocked = false,
    this.payee = 'Merchant / Payee',
    this.amount = 0.0,
    this.mode = 'UPI',
    this.date = '2026-12-01',
    this.category = 'Other',
    this.type = 'debit',
    this.bank = 'Bank SMS',
  });
}

class BankSmsParser {
  static final RegExp _otpRegex = RegExp(
    r'\b(otp|one[\s-]*time[\s-]*password|verification\s*code|cvv|mpin|login\s*code|secret\s*code)\b',
    caseSensitive: false,
  );

  static final RegExp _promoNoiseRegex = RegExp(
    r'\b(win\s+up\s+to|cashback\s+up\s+to|pre-?approved\s+loan|apply\s+now|flat\s+\d+%\s+off|coupon\s+code|use\s+code|offer\s+valid|avail\s+now|congratulations!?\s+you)\b',
    caseSensitive: false,
  );

  static final RegExp _txnVerbRegex = RegExp(
    r'\b(debited|credited|spent|paid|sent|received|withdrawn|transferred|mandate|autopay|trf|purch(?:ase|ased)?|deducted)\b',
    caseSensitive: false,
  );

  // Require clear financial/account/instrument context (Row 39 accuracy guard)
  static final RegExp _financialContextRegex = RegExp(
    r'\b(a\/c|acct|account|upi|vpa|imps|neft|rtgs|credit\s*card|debit\s*card|card\s*(?:xx|\*|\d{4})|bank|hdfc|icici|sbi|axis|kotak|pnb|idfc|yes\s*bank|indusind|bob|baroda|canara|union\s*bank|paytm|phonepe|gpay|amazon\s*pay|avl\s*bal|available\s*bal(?:ance)?|ref\s*no|utr)\b',
    caseSensitive: false,
  );

  // Supports Rs., Rs, INR, ₹, with or without space, with or without decimals
  static final RegExp _amountRegex = RegExp(
    r'(?:Rs\.?|INR|₹)\s*([\d,]+(?:\.\d{1,2})?)',
    caseSensitive: false,
  );

  static final RegExp _fallbackAmountRegex = RegExp(
    r'(?:debited|credited|spent|paid|sent|received|deducted)\s*(?:by|for|with|of)?\s*(?:Rs\.?|INR|₹)\s*([\d,]+(?:\.\d{1,2})?)',
    caseSensitive: false,
  );

  static const Map<String, String> _monthMap = {
    'jan': '01',
    'january': '01',
    'feb': '02',
    'february': '02',
    'mar': '03',
    'march': '03',
    'apr': '04',
    'april': '04',
    'may': '05',
    'jun': '06',
    'june': '06',
    'jul': '07',
    'july': '07',
    'aug': '08',
    'august': '08',
    'sep': '09',
    'sept': '09',
    'september': '09',
    'oct': '10',
    'october': '10',
    'nov': '11',
    'november': '11',
    'dec': '12',
    'december': '12',
  };

  static String normalizeBank(String sender, String body) {
    final cleanSender = sender.trim();
    final hay = '${cleanSender.toUpperCase()} ${body.toUpperCase()}';
    if (hay.contains('HDFC')) return 'HDFC Bank';
    if (hay.contains('ICICI')) return 'ICICI Bank';
    if (hay.contains('SBI')) return 'SBI';
    if (hay.contains('AXIS')) return 'Axis Bank';
    if (hay.contains('KOTAK')) return 'Kotak Bank';
    if (hay.contains('PNB')) return 'PNB';
    if (hay.contains('IDFC')) return 'IDFC First';
    if (hay.contains('YESB') || hay.contains('YES BANK')) return 'Yes Bank';
    if (hay.contains('INDUS')) return 'IndusInd';
    if (hay.contains('BOB') || hay.contains('BARODA')) return 'Bank of Baroda';
    if (hay.contains('CANARA')) return 'Canara Bank';
    if (hay.contains('UNION')) return 'Union Bank';
    if (cleanSender.isNotEmpty) return cleanSender;
    return 'Bank SMS';
  }

  static String _extractDate(String sms) {
    final now = DateTime.now();
    final fallback = DateFormat('yyyy-MM-dd').format(now);

    // 1. Numeric DD-MM-YY or DD/MM/YYYY or DD.MM.YY
    final numericMatch =
        RegExp(r'\b(\d{1,2})[-\/\.](\d{1,2})[-\/\.](\d{2,4})\b').firstMatch(sms);
    if (numericMatch != null) {
      final d = int.tryParse(numericMatch.group(1)!) ?? 0;
      final m = int.tryParse(numericMatch.group(2)!) ?? 0;
      final yyRaw = numericMatch.group(3)!;
      final y = int.tryParse(yyRaw.length == 2 ? '20$yyRaw' : yyRaw) ?? now.year;
      if (m >= 1 && m <= 12 && d >= 1 && d <= 31) {
        final dt = DateTime(y, m, d);
        if (dt.month == m && dt.day == d) {
          return DateFormat('yyyy-MM-dd').format(dt);
        }
      }
    }

    // 2. Named month: "05 Dec 2026", "05-Dec-26", "5 Dec" (Row 32 fix)
    final dayMonthMatch = RegExp(
      r'\b(\d{1,2})[\s\-\/]+(jan(?:uary)?|feb(?:ruary)?|mar(?:ch)?|apr(?:il)?|may|june?|july?|aug(?:ust)?|sep(?:t(?:ember)?)?|oct(?:ober)?|nov(?:ember)?|dec(?:ember)?)(?:[\s,\-\/]+(\d{2,4}))?\b',
      caseSensitive: false,
    ).firstMatch(sms);
    if (dayMonthMatch != null) {
      final d = int.tryParse(dayMonthMatch.group(1)!) ?? 0;
      final mStr = _monthMap[dayMonthMatch.group(2)!.toLowerCase()];
      final m = int.tryParse(mStr ?? '') ?? 0;
      final yyRaw = dayMonthMatch.group(3);
      final y = yyRaw != null
          ? (int.tryParse(yyRaw.length == 2 ? '20$yyRaw' : yyRaw) ?? now.year)
          : now.year;
      if (m >= 1 && m <= 12 && d >= 1 && d <= 31) {
        final dt = DateTime(y, m, d);
        if (dt.month == m && dt.day == d) {
          return DateFormat('yyyy-MM-dd').format(dt);
        }
      }
    }

    // 3. Named month first: "Dec 5, 2026" or "December 5"
    final monthDayMatch = RegExp(
      r'\b(jan(?:uary)?|feb(?:ruary)?|mar(?:ch)?|apr(?:il)?|may|june?|july?|aug(?:ust)?|sep(?:t(?:ember)?)?|oct(?:ober)?|nov(?:ember)?|dec(?:ember)?)\s+(\d{1,2})(?:[\s,]+(\d{2,4}))?\b',
      caseSensitive: false,
    ).firstMatch(sms);
    if (monthDayMatch != null) {
      final mStr = _monthMap[monthDayMatch.group(1)!.toLowerCase()];
      final m = int.tryParse(mStr ?? '') ?? 0;
      final d = int.tryParse(monthDayMatch.group(2)!) ?? 0;
      final yyRaw = monthDayMatch.group(3);
      final y = yyRaw != null
          ? (int.tryParse(yyRaw.length == 2 ? '20$yyRaw' : yyRaw) ?? now.year)
          : now.year;
      if (m >= 1 && m <= 12 && d >= 1 && d <= 31) {
        final dt = DateTime(y, m, d);
        if (dt.month == m && dt.day == d) {
          return DateFormat('yyyy-MM-dd').format(dt);
        }
      }
    }

    return fallback;
  }

  static ParsedSmsResult? parse(String rawText, {String sender = ''}) {
    final sms = rawText.trim();
    if (sms.isEmpty) return null;

    if (_otpRegex.hasMatch(sms) && !_txnVerbRegex.hasMatch(sms)) {
      return ParsedSmsResult(isOtpBlocked: true);
    }

    // Block promotional/spam messages & non-financial messages (Row 39)
    if (_promoNoiseRegex.hasMatch(sms)) return null;
    final combined = '${sender.trim()} $sms';
    if (!_txnVerbRegex.hasMatch(sms) || !_financialContextRegex.hasMatch(combined)) {
      return null;
    }

    final amtMatch =
        _amountRegex.firstMatch(sms) ?? _fallbackAmountRegex.firstMatch(sms);
    final amount = amtMatch != null
        ? double.tryParse(amtMatch.group(1)!.replaceAll(',', '')) ?? 0.0
        : 0.0;
    if (amount <= 0) return null;

    final isCredit =
        RegExp(r'\b(credited|received|refund|deposited|reversed)\b',
                    caseSensitive: false)
                .hasMatch(sms) &&
            !RegExp(r'\bdebited\b', caseSensitive: false).hasMatch(sms);
    final type = isCredit ? 'credit' : 'debit';

    String mode = 'UPI';
    if (RegExp(r'credit\s*card|\bcc\b', caseSensitive: false).hasMatch(sms)) {
      mode = 'Credit Card';
    } else if (RegExp(r'debit\s*card|\bdc\b', caseSensitive: false)
        .hasMatch(sms)) {
      mode = 'Debit Card';
    } else if (RegExp(r'net\s*banking|imps|neft|rtgs', caseSensitive: false)
        .hasMatch(sms)) {
      mode = 'NetBanking';
    } else if (RegExp(r'autopay|mandate|si\b', caseSensitive: false)
        .hasMatch(sms)) {
      mode = 'AutoPay';
    }

    final date = _extractDate(sms);

    String payee = isCredit ? 'Account Credit' : 'Merchant / Payee';
    final payeeMatch = RegExp(
      r'(?:\bto\b|\bat\b|\bfor\b|\bby\b|\bfrom\b|\bvpa\b|\binfo[:\s])\s*([A-Za-z0-9@][A-Za-z0-9\s.@&_-]{1,32}?)(?=\s+(?:on|via|from|ref|avl|upi|bal|not|if)\b|[.,;]|$)',
      caseSensitive: false,
    ).firstMatch(sms);

    if (payeeMatch != null) {
      final candidate =
          payeeMatch.group(1)!.trim().replaceAll(RegExp(r'\s+'), ' ');
      if (!RegExp(r'^(a\/c|acct|account|rs|inr|\d+)$', caseSensitive: false)
          .hasMatch(candidate)) {
        payee = candidate;
      }
    } else {
      final vpaMatch =
          RegExp(r'\b([a-zA-Z0-9._-]+@[a-zA-Z0-9]+)\b').firstMatch(sms);
      if (vpaMatch != null) {
        payee = vpaMatch.group(1)!;
      }
    }

    final lower = '$payee $sms'.toLowerCase();
    String category = 'Other';
    if (isCredit) {
      category = RegExp(r'salary|payroll').hasMatch(lower)
          ? 'Salary'
          : RegExp(r'rent|tenant').hasMatch(lower)
              ? 'Rental Income'
              : 'Income / Refund';
    } else if (RegExp(r'swiggy|zomato|cafe|restaurant|dominos|food')
        .hasMatch(lower)) {
      category = 'Food & Dining';
    } else if (RegExp(r'blinkit|zepto|bigbasket|dmart|grocer').hasMatch(lower)) {
      category = 'Groceries';
    } else if (RegExp(r'amazon|flipkart|myntra|croma|ajio').hasMatch(lower)) {
      category = 'Shopping';
    } else if (RegExp(r'airtel|jio|electricity|uhbvn|fiber|bill|recharge')
        .hasMatch(lower)) {
      category = 'Bills & Utilities';
    } else if (RegExp(r'uber|ola|indianoil|fuel|petrol|metro|irctc|fastag')
        .hasMatch(lower)) {
      category = 'Transport';
    }

    return ParsedSmsResult(
      isOtpBlocked: false,
      payee: payee,
      amount: amount,
      mode: mode,
      date: date,
      category: category,
      type: type,
      bank: normalizeBank(sender, sms),
    );
  }
}
