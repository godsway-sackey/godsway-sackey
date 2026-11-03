import 'package:flutter/material.dart';

/// The GS portfolio displays dates as DD-MM-YYYY. Persist timestamps in
/// standards-compliant ISO-8601; never change database date serialization to
/// locale-specific strings.
class GsDate {
  const GsDate._();

  static String format(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.year.toString().padLeft(4, '0')}';

  /// Parse an explicitly entered DD-MM-YYYY date, rejecting rollover dates.
  static DateTime? parse(String raw) {
    final match = RegExp(r'^(\d{2})-(\d{2})-(\d{4})$')
        .firstMatch(raw.trim());
    if (match == null) return null;
    final day = int.parse(match[1]!);
    final month = int.parse(match[2]!);
    final year = int.parse(match[3]!);
    if (year < 1 || month < 1 || month > 12 ||
        day < 1 || day > 31) return null;
    final result = DateTime(year, month, day);
    if (result.year != year || result.month != month ||
        result.day != day) return null;
    return result;
  }

  /// Complete birthdays, rather than subtracting birth year alone.
  static int? ageInYears(DateTime? birthDate, {DateTime? asOf}) {
    if (birthDate == null) return null;
    final today = asOf ?? DateTime.now();
    final birth = DateTime(birthDate.year, birthDate.month, birthDate.day);
    final now = DateTime(today.year, today.month, today.day);
    if (birth.isAfter(now)) return null;
    var years = today.year - birth.year;
    if (today.month < birth.month ||
        (today.month == birth.month && today.day < birth.day)) {
      years--;
    }
    return years;
  }
}

/// Reusable manually editable date field with a calendar button.
/// Use in all GS create/edit forms, not with hidden conversion to ISO.
class GsDateField extends StatelessWidget {
  const GsDateField({
    super.key,
    required this.controller,
    required this.label,
    this.required = false,
    this.firstDate,
    this.lastDate,
    this.onChanged,
    this.enabled = true,
  });

  final TextEditingController controller;
  final String label;
  final bool required;
  final DateTime? firstDate;
  final DateTime? lastDate;
  final ValueChanged<String>? onChanged;
  final bool enabled;

  Future<void> _pickDate(BuildContext context) async {
    final min = firstDate ?? DateTime(1900);
    final max = lastDate ?? DateTime(DateTime.now().year + 100, 12, 31);
    final candidate = GsDate.parse(controller.text);
    final today = DateTime.now();
    var initial = candidate ?? today;
    if (initial.isBefore(min)) initial = min;
    if (initial.isAfter(max)) initial = max;
    final selected = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: min,
      lastDate: max,
      initialEntryMode: DatePickerEntryMode.calendar,
    );
    if (selected == null) return;
    controller.text = GsDate.format(selected);
    onChanged?.call(controller.text);
  }

  @override
  Widget build(BuildContext context) => TextFormField(
        controller: controller,
        enabled: enabled,
        keyboardType: TextInputType.datetime,
        decoration: InputDecoration(
          labelText: '$label${required ? ' *' : ''}',
          hintText: 'DD-MM-YYYY',
          border: const OutlineInputBorder(),
          suffixIcon: IconButton(
            key: Key('gs_date_picker_${label.toLowerCase().replaceAll(' ', '_')}'),
            icon: const Icon(Icons.calendar_month_outlined),
            tooltip: 'Choose $label from calendar',
            onPressed: enabled ? () => _pickDate(context) : null,
          ),
        ),
        onChanged: onChanged,
        validator: (value) {
          final raw = (value ?? '').trim();
          if (raw.isEmpty) {
            return required ? 'Enter $label (DD-MM-YYYY).' : null;
          }
          final date = GsDate.parse(raw);
          if (date == null) return 'Use a valid DD-MM-YYYY date.';
          if (firstDate != null && date.isBefore(firstDate!)) {
            return 'Date is too early.';
          }
          if (lastDate != null && date.isAfter(lastDate!)) {
            return 'Date cannot be later than ${GsDate.format(lastDate!)}.';
          }
          return null;
        },
      );
}
