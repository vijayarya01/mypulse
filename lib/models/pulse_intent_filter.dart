enum PulseIntentFilter {
  all('All'),
  unreviewedAlerts('Unreviewed Alerts'),
  thisWeek('This Week'),
  rentDue('Rent Due'),
  income('Income');

  const PulseIntentFilter(this.label);
  final String label;
}
