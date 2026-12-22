import 'tenant_history_entry.dart';

enum TenantPaymentStatus {
  paid('Paid'),
  dueSoon('Due Soon'),
  overdue('Overdue');

  const TenantPaymentStatus(this.label);
  final String label;
}

class TenantProfile {
  const TenantProfile({
    required this.id,
    required this.fullName,
    required this.unitLabel,
    required this.countryCode,
    required this.phone,
    required this.email,
    required this.monthlyRent,
    required this.securityDeposit,
    required this.leaseStart,
    required this.leaseEnd,
    required this.rentDueDay,
    required this.status,
    this.leaseFileName,
    this.notes = '',
    this.isActive = true,
    this.movedOutDate,
    this.history = const [],
  });

  final String id;
  final String fullName;
  final String unitLabel;
  final String countryCode;
  final String phone;
  final String email;
  final double monthlyRent;
  final double securityDeposit;
  final DateTime leaseStart;
  final DateTime leaseEnd;
  final int rentDueDay;
  final TenantPaymentStatus status;
  final String? leaseFileName;
  final String notes;
  final bool isActive;
  final DateTime? movedOutDate;
  final List<TenantHistoryEntry> history;

  String get formattedPhone =>
      phone.trim().isEmpty ? 'No phone' : '$countryCode $phone';

  TenantProfile copyWith({
    String? fullName,
    String? unitLabel,
    String? countryCode,
    String? phone,
    String? email,
    double? monthlyRent,
    double? securityDeposit,
    DateTime? leaseStart,
    DateTime? leaseEnd,
    int? rentDueDay,
    TenantPaymentStatus? status,
    String? leaseFileName,
    String? notes,
    bool? isActive,
    DateTime? movedOutDate,
    List<TenantHistoryEntry>? history,
  }) {
    return TenantProfile(
      id: id,
      fullName: fullName ?? this.fullName,
      unitLabel: unitLabel ?? this.unitLabel,
      countryCode: countryCode ?? this.countryCode,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      monthlyRent: monthlyRent ?? this.monthlyRent,
      securityDeposit: securityDeposit ?? this.securityDeposit,
      leaseStart: leaseStart ?? this.leaseStart,
      leaseEnd: leaseEnd ?? this.leaseEnd,
      rentDueDay: rentDueDay ?? this.rentDueDay,
      status: status ?? this.status,
      leaseFileName: leaseFileName ?? this.leaseFileName,
      notes: notes ?? this.notes,
      isActive: isActive ?? this.isActive,
      movedOutDate: movedOutDate ?? this.movedOutDate,
      history: history ?? this.history,
    );
  }
}
