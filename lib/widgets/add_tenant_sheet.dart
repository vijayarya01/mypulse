import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../models/tenant_profile.dart';

Future<TenantProfile?> showAddTenantSheet(
  BuildContext context, {
  TenantProfile? initialTenant,
}) {
  return showModalBottomSheet<TenantProfile>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (ctx) => _AddTenantSheet(initialTenant: initialTenant),
  );
}

class _AddTenantSheet extends StatefulWidget {
  const _AddTenantSheet({this.initialTenant});
  final TenantProfile? initialTenant;

  @override
  State<_AddTenantSheet> createState() => _AddTenantSheetState();
}

class _AddTenantSheetState extends State<_AddTenantSheet> {
  static const List<String> _countryCodes = ['+91', '+1', '+44', '+61', '+49', '+971'];
  static final RegExp _emailRegex = RegExp(r'^[\w\.\-]+@[\w\-]+\.[\w\.\-]{2,}$');

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _unitCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _rentCtrl;
  late final TextEditingController _depositCtrl;
  late final TextEditingController _notesCtrl;

  late String _countryCode;
  late DateTime _leaseStart;
  late DateTime _leaseEnd;
  late int _rentDueDay;
  late TenantPaymentStatus _status;
  String? _leaseFileName;

  @override
  void initState() {
    super.initState();
    final t = widget.initialTenant;
    _nameCtrl = TextEditingController(text: t?.fullName ?? '');
    _unitCtrl = TextEditingController(text: t?.unitLabel ?? '');
    _countryCode = t?.countryCode ?? '+91';
    _phoneCtrl = TextEditingController(text: t?.phone ?? '');
    _emailCtrl = TextEditingController(text: t?.email ?? '');
    _rentCtrl = TextEditingController(
      text: t != null ? t.monthlyRent.toStringAsFixed(0) : '',
    );
    _depositCtrl = TextEditingController(
      text: t != null ? t.securityDeposit.toStringAsFixed(0) : '',
    );
    _notesCtrl = TextEditingController(text: t?.notes ?? '');
    _leaseStart = t?.leaseStart ?? DateTime.now();
    _leaseEnd = t?.leaseEnd ?? DateTime.now().add(const Duration(days: 365));
    _rentDueDay = t?.rentDueDay ?? 5;
    _status = t?.status ?? TenantPaymentStatus.dueSoon;
    _leaseFileName = t?.leaseFileName;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _unitCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _rentCtrl.dispose();
    _depositCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart ? _leaseStart : _leaseEnd;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020, 1, 1),
      lastDate: DateTime(2035, 12, 31),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isStart) {
        _leaseStart = picked;
        if (_leaseEnd.isBefore(_leaseStart)) {
          _leaseEnd = _leaseStart.add(const Duration(days: 365));
        }
      } else {
        _leaseEnd = picked;
      }
    });
  }

  Future<void> _pickLeaseDocument() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg', 'doc', 'docx'],
      );
      if (result != null && result.files.isNotEmpty && mounted) {
        setState(() => _leaseFileName = result.files.single.name);
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            content: Text('Could not open file picker on this device.'),
            duration: Duration(seconds: 3),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }


  Future<void> _pickFromContacts() async {
    try {
      final granted = await FlutterContacts.requestPermission(readonly: true);
      if (!granted) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            const SnackBar(
              content: Text('Contacts permission denied.'),
              duration: Duration(seconds: 3),
              behavior: SnackBarBehavior.floating,
            ),
          );
        return;
      }
      final picked = await FlutterContacts.openExternalPick();
      if (picked == null || !mounted) return;
      final full = await FlutterContacts.getContact(picked.id);
      if (full == null || !mounted) return;
      setState(() {
        if (full.displayName.isNotEmpty) {
          _nameCtrl.text = full.displayName;
        }
        if (full.phones.isNotEmpty) {
          final digits = full.phones.first.number.replaceAll(RegExp(r'[^0-9]'), '');
          if (digits.length >= 10) {
            _phoneCtrl.text = digits.substring(digits.length - 10);
          } else {
            _phoneCtrl.text = digits;
          }
        }
        if (full.emails.isNotEmpty) {
          _emailCtrl.text = full.emails.first.address;
        }
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            content: Text('Contact picker is available on Android/iOS devices.'),
            duration: Duration(seconds: 3),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final rent = double.tryParse(_rentCtrl.text.trim()) ?? 0.0;
    final deposit = double.tryParse(_depositCtrl.text.trim()) ?? 0.0;

    final profile = TenantProfile(
      id: widget.initialTenant?.id ?? 'ten_${DateTime.now().millisecondsSinceEpoch}',
      fullName: _nameCtrl.text.trim(),
      unitLabel: _unitCtrl.text.trim(),
      countryCode: _countryCode,
      phone: _phoneCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      monthlyRent: rent,
      securityDeposit: deposit,
      leaseStart: _leaseStart,
      leaseEnd: _leaseEnd,
      rentDueDay: _rentDueDay,
      status: _status,
      leaseFileName: _leaseFileName,
      notes: _notesCtrl.text.trim(),
    );

    Navigator.of(context).pop(profile);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final fmt = DateFormat('dd MMM yyyy');
    final isEditing = widget.initialTenant != null;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, 24 + bottomInset),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                isEditing ? 'Edit Tenant Profile' : 'Add New Tenant',
                style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                'Unit details, validated contact info, lease upload, and rent schedule',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: 'Tenant full name *',
                  suffixIcon: IconButton(tooltip: 'Pick from Contacts', icon: const Icon(Icons.contacts_outlined), onPressed: _pickFromContacts),
                  prefixIcon: Icon(Icons.person_outline_rounded),
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter tenant name' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _unitCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Property / Unit *',
                  hintText: 'e.g. Sector 12 Flat 204',
                  prefixIcon: Icon(Icons.apartment_rounded),
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter unit or flat name' : null,
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 108,
                    child: DropdownButtonFormField<String>(
                      initialValue: _countryCode,
                      decoration: const InputDecoration(
                        labelText: 'Code',
                        border: OutlineInputBorder(),
                      ),
                      items: _countryCodes
                          .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _countryCode = v);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _phoneCtrl,
                      keyboardType: TextInputType.number,
                      maxLength: 10,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(10),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Phone (10 digits) *',
                        counterText: '',
                        prefixIcon: Icon(Icons.phone_outlined),
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) {
                        final digits = (v ?? '').trim();
                        if (digits.length != 10) {
                          return 'Enter exactly 10 digits';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email address *',
                  hintText: 'tenant@example.com',
                  prefixIcon: Icon(Icons.email_outlined),
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  final email = (v ?? '').trim();
                  if (email.isEmpty || !_emailRegex.hasMatch(email)) {
                    return 'Enter a valid email address';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _rentCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Monthly rent (INR) *',
                        prefixText: '₹ ',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) {
                        final parsed = double.tryParse((v ?? '').trim());
                        if (parsed == null || parsed <= 0) return 'Enter rent amount';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _depositCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Security deposit',
                        prefixText: '₹ ',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickDate(isStart: true),
                      icon: const Icon(Icons.event_available_outlined, size: 18),
                      label: Text('Start: ${fmt.format(_leaseStart)}'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickDate(isStart: false),
                      icon: const Icon(Icons.event_busy_outlined, size: 18),
                      label: Text('End: ${fmt.format(_leaseEnd)}'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      initialValue: _rentDueDay,
                      decoration: const InputDecoration(
                        labelText: 'Rent due day',
                        border: OutlineInputBorder(),
                      ),
                      items: [1, 5, 7, 10, 15, 20, 25]
                          .map((d) => DropdownMenuItem(value: d, child: Text('Day $d')))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _rentDueDay = v);
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<TenantPaymentStatus>(
                      initialValue: _status,
                      decoration: const InputDecoration(
                        labelText: 'Status',
                        border: OutlineInputBorder(),
                      ),
                      items: TenantPaymentStatus.values
                          .map((s) => DropdownMenuItem(value: s, child: Text(s.label)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _status = v);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Lease Attachment Upload
              OutlinedButton.icon(
                onPressed: _pickLeaseDocument,
                icon: const Icon(Icons.attach_file_rounded),
                label: Text(
                  _leaseFileName == null
                      ? 'Attach Lease Agreement (PDF / Image)'
                      : 'Lease attached: $_leaseFileName',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notesCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Lease notes / meter reading / agreement ID',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.check_rounded),
                label: Text(isEditing ? 'Update Tenant' : 'Save Tenant'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
