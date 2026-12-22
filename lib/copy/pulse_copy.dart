class PulseCopy {
  const PulseCopy._();

  // Alert & expense states
  static const parsedFromAlert = 'Parsed from alert';
  static const confirmedExpense = 'Expense confirmed';
  static const updatedParsedAlert = 'Updated and confirmed alert';
  static const deletedEntry = 'Entry removed';

  // Rent & bill states
  static String paidForMonth(String monthLabel) => 'Marked paid for $monthLabel';
  static String rentDueSoon(int count) => count == 1
      ? '1 rent reminder due soon'
      : '$count rent reminders due soon';
  static String alertsToReview(int count) =>
      count == 1 ? '1 alert to review' : '$count alerts to review';
  static const allCaughtUp = 'All caught up';

  // Actions
  static const undo = 'Undo';
  static const looksRight = 'Looks right';
  static const fix = 'Fix';
  static const addExpense = 'Add expense';
  static const addTenant = 'Add tenant';
}
