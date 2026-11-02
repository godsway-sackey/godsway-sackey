import 'package:flutter/material.dart';
import '../../theme/gs_brand.dart';
import '../../theme/gs_spacing.dart';

/// Source-inspired form introduction: simple border, muted surface, orange icon.
class HealthOSFormIntro extends StatelessWidget {
  const HealthOSFormIntro({
    super.key,
    required this.message,
    required this.icon,
  });
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final brand = context.healthOSBrand;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: brand.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: brand.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 32, color: brand.accent),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontSize: 16,
                height: 1.45,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Standard label with optional required indicator; form-specific validators
/// and semantics remain the responsibility of the calling clinical module.
class HealthOSFieldLabel extends StatelessWidget {
  const HealthOSFieldLabel(this.label, {super.key, this.isRequired = false});
  final String label;
  final bool isRequired;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: HealthOSSpacing.sm),
    child: Text(
      isRequired && !label.trim().endsWith('*') ? '$label *' : label,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w700,
        fontSize: 16,
      ),
    ),
  );
}

/// Responsive single-column form shell. Use a Scaffold with SafeArea around it.
/// A wider tablet/desktop layout stays bounded and readable.
class HealthOSFormBody extends StatelessWidget {
  const HealthOSFormBody({
    super.key,
    required this.children,
    this.maxWidth = 760,
  });
  final List<Widget> children;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.symmetric(
      horizontal: HealthOSSpacing.phonePagePadding,
      vertical: HealthOSSpacing.base,
    ),
    child: Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    ),
  );
}

/// Primary and secondary actions with loading/disabled state.
class HealthOSFormActions extends StatelessWidget {
  const HealthOSFormActions({
    super.key,
    required this.primaryLabel,
    required this.onPrimary,
    this.secondaryLabel = 'Cancel',
    this.onSecondary,
    this.loading = false,
  });
  final String primaryLabel;
  final VoidCallback? onPrimary;
  final String secondaryLabel;
  final VoidCallback? onSecondary;
  final bool loading;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FilledButton(
        onPressed: loading ? null : onPrimary,
        style: FilledButton.styleFrom(
          minimumSize: const Size(
            double.infinity,
            HealthOSSpacing.primaryButtonHeight,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: loading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : Text(primaryLabel, textAlign: TextAlign.center),
      ),
      if (onSecondary != null) ...[
        const SizedBox(height: 14),
        OutlinedButton(
          onPressed: loading ? null : onSecondary,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(double.infinity, 52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: Text(secondaryLabel),
        ),
      ],
    ],
  );
}

/// A full-width, touch-first choice field for short clinical option lists.
///
/// Keep selections visible and immediately tappable when there are only a few
/// valid choices; long clinical catalogues should continue to use searchable
/// selection controls. Each option takes the same available width so the
/// layout remains usable on narrow phones and with large text enabled.
class HealthOSQuickChoiceGroup<T> extends StatelessWidget {
  const HealthOSQuickChoiceGroup({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.optionLabel,
    required this.onChanged,
  });

  final String label;
  final T value;
  final List<T> options;
  final String Function(T option) optionLabel;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HealthOSFieldLabel(label),
        for (final option in options) ...[
          SizedBox(
            width: double.infinity,
            height: HealthOSSpacing.preferredTouch,
            child: value == option
                ? FilledButton.icon(
                    onPressed: () => onChanged(option),
                    icon: const Icon(Icons.check, size: 18),
                    label: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(optionLabel(option)),
                    ),
                  )
                : OutlinedButton(
                    onPressed: () => onChanged(option),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colors.onSurface,
                      alignment: Alignment.centerLeft,
                    ),
                    child: Text(optionLabel(option)),
                  ),
          ),
          if (option != options.last)
            const SizedBox(height: HealthOSSpacing.sm),
        ],
      ],
    );
  }
}

/// Touch-first multiple-choice field for compact clinical checklists.
class HealthOSMultiChoiceGroup<T> extends StatelessWidget {
  const HealthOSMultiChoiceGroup({
    super.key,
    required this.label,
    required this.values,
    required this.options,
    required this.optionLabel,
    required this.onChanged,
  });

  final String label;
  final Set<T> values;
  final List<T> options;
  final String Function(T option) optionLabel;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      HealthOSFieldLabel(label),
      for (final option in options) ...[
        SizedBox(
          width: double.infinity,
          height: HealthOSSpacing.preferredTouch,
          child: values.contains(option)
              ? FilledButton.icon(
                  onPressed: () => onChanged(option),
                  icon: const Icon(Icons.check, size: 18),
                  label: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(optionLabel(option)),
                  ),
                )
              : OutlinedButton(
                  onPressed: () => onChanged(option),
                  style: OutlinedButton.styleFrom(
                    alignment: Alignment.centerLeft,
                  ),
                  child: Text(optionLabel(option)),
                ),
        ),
        if (option != options.last) const SizedBox(height: HealthOSSpacing.sm),
      ],
    ],
  );
}

/// Canonical single-column numeric entry for frontline forms.
///
/// The label, unit and helper remain visible at phone widths; callers should
/// stack instances rather than place clinical measurements in narrow columns.
class HealthOSNumberField extends StatelessWidget {
  const HealthOSNumberField({
    super.key,
    required this.label,
    required this.controller,
    required this.onChanged,
    this.unit,
    this.helperText,
    this.isRequired = false,
    this.icon = Icons.straighten_outlined,
  });

  final String label;
  final TextEditingController controller;
  final ValueChanged<double?> onChanged;
  final String? unit;
  final String? helperText;
  final bool isRequired;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      HealthOSFieldLabel(label, isRequired: isRequired),
      TextFormField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        onChanged: (raw) => onChanged(double.tryParse(raw.trim())),
        decoration: InputDecoration(
          helperText: helperText,
          prefixIcon: Icon(icon, size: 22),
          suffixText: unit,
        ),
      ),
    ],
  );
}

/// Explicit clinical yes/no decision control with large, labelled touch targets.
/// A null value remains visibly unanswered; it is never quietly converted to no.
class HealthOSYesNoField extends StatelessWidget {
  const HealthOSYesNoField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.yesLabel = 'Yes',
    this.noLabel = 'No',
    this.helperText,
    this.isRequired = true,
  });

  final String label;
  final bool? value;
  final ValueChanged<bool> onChanged;
  final String yesLabel;
  final String noLabel;
  final String? helperText;
  final bool isRequired;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    Widget choice({
      required bool selected,
      required String text,
      required IconData icon,
      required VoidCallback onPressed,
    }) => Expanded(
      child: SizedBox(
        height: HealthOSSpacing.primaryButtonHeight,
        child: selected
            ? FilledButton.icon(
                onPressed: onPressed,
                icon: Icon(icon, size: 20),
                label: Text(text),
              )
            : OutlinedButton.icon(
                onPressed: onPressed,
                icon: Icon(icon, size: 20),
                label: Text(text),
                style: OutlinedButton.styleFrom(
                  foregroundColor: colors.onSurface,
                ),
              ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HealthOSFieldLabel(label, isRequired: isRequired),
        if (helperText != null) ...[
          Text(helperText!, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: HealthOSSpacing.sm),
        ],
        Row(
          children: [
            choice(
              selected: value == true,
              text: yesLabel,
              icon: Icons.check_circle_outline,
              onPressed: () => onChanged(true),
            ),
            const SizedBox(width: HealthOSSpacing.sm),
            choice(
              selected: value == false,
              text: noLabel,
              icon: Icons.remove_circle_outline,
              onPressed: () => onChanged(false),
            ),
          ],
        ),
      ],
    );
  }
}

/// Canonical labelled multi-line note input for phone-first forms.
class HealthOSNoteField extends StatelessWidget {
  const HealthOSNoteField({
    super.key,
    required this.label,
    required this.controller,
    this.helperText,
    this.maxLines = 3,
  });

  final String label;
  final TextEditingController controller;
  final String? helperText;
  final int maxLines;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      HealthOSFieldLabel(label),
      TextFormField(
        controller: controller,
        minLines: 2,
        maxLines: maxLines,
        decoration: InputDecoration(
          helperText: helperText,
          alignLabelWithHint: true,
          prefixIcon: const Icon(Icons.notes_outlined, size: 22),
        ),
      ),
    ],
  );
}

/// A full-width, touch-first date input with an interactive calendar picker dialog.
///
/// Ensures all dates in the system are formatted as 'DD-MM-YYYY' and selected
/// via a calendar picker, preventing keyboard typing errors, format mismatches,
/// and horizontal resolution overflows.
class HealthOSDatePickerField extends StatefulWidget {
  const HealthOSDatePickerField({
    super.key,
    required this.label,
    this.selectedDate,
    this.onDateSelected,
    this.controller,
    this.firstDate,
    this.lastDate,
    this.initialDate,
    this.helperText,
    this.hintText = 'DD-MM-YYYY',
    this.isRequired = false,
    this.enabled = true,
    this.prefixIcon = Icons.calendar_today_outlined,
    this.suffixIcon,
    this.onClear,
  });

  final String label;
  final DateTime? selectedDate;
  final ValueChanged<DateTime>? onDateSelected;
  final TextEditingController? controller;
  final DateTime? firstDate;
  final DateTime? lastDate;
  final DateTime? initialDate;
  final String? helperText;
  final String hintText;
  final bool isRequired;
  final bool enabled;
  final IconData prefixIcon;
  final Widget? suffixIcon;
  final VoidCallback? onClear;

  static String formatDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';

  static DateTime? parseDate(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final trimmed = raw.trim();
    // Match DD-MM-YYYY
    final dmy = RegExp(r'^(\d{1,2})-(\d{1,2})-(\d{4})$').firstMatch(trimmed);
    if (dmy != null) {
      final day = int.tryParse(dmy[1]!);
      final month = int.tryParse(dmy[2]!);
      final year = int.tryParse(dmy[3]!);
      if (day != null && month != null && year != null) {
        return DateTime(year, month, day);
      }
    }
    // Fallback: match YYYY-MM-DD
    final ymd = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})$').firstMatch(trimmed);
    if (ymd != null) {
      final year = int.tryParse(ymd[1]!);
      final month = int.tryParse(ymd[2]!);
      final day = int.tryParse(ymd[3]!);
      if (day != null && month != null && year != null) {
        return DateTime(year, month, day);
      }
    }
    return DateTime.tryParse(trimmed);
  }

  @override
  State<HealthOSDatePickerField> createState() =>
      _HealthOSDatePickerFieldState();
}

class _HealthOSDatePickerFieldState extends State<HealthOSDatePickerField> {
  DateTime? _resolvedDate;

  @override
  void initState() {
    super.initState();
    _syncDate();
  }

  @override
  void didUpdateWidget(covariant HealthOSDatePickerField oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncDate();
  }

  void _syncDate() {
    if (widget.selectedDate != null) {
      _resolvedDate = widget.selectedDate;
    } else if (widget.controller != null &&
        widget.controller!.text.isNotEmpty) {
      _resolvedDate = HealthOSDatePickerField.parseDate(
        widget.controller!.text,
      );
    }
  }

  Future<void> _openCalendar(BuildContext context) async {
    if (!widget.enabled) return;
    final now = DateTime.now();
    final effectiveInitial =
        _resolvedDate ??
        widget.initialDate ??
        (widget.lastDate != null && now.isAfter(widget.lastDate!)
            ? widget.lastDate!
            : now);

    final picked = await showDatePicker(
      context: context,
      initialDate: effectiveInitial,
      firstDate: widget.firstDate ?? DateTime(1920),
      lastDate: widget.lastDate ?? DateTime(now.year + 25),
      helpText: 'Select ${widget.label}',
    );

    if (picked != null && mounted) {
      setState(() => _resolvedDate = picked);
      final formatted = HealthOSDatePickerField.formatDate(picked);
      if (widget.controller != null) {
        widget.controller!.text = formatted;
      }
      widget.onDateSelected?.call(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = widget.controller?.text.isNotEmpty == true
        ? widget.controller!.text
        : (_resolvedDate != null
              ? HealthOSDatePickerField.formatDate(_resolvedDate!)
              : '');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HealthOSFieldLabel(widget.label, isRequired: widget.isRequired),
        InkWell(
          onTap: widget.enabled ? () => _openCalendar(context) : null,
          borderRadius: BorderRadius.circular(10),
          child: InputDecorator(
            decoration: InputDecoration(
              hintText: widget.hintText,
              prefixIcon: Icon(widget.prefixIcon, size: 20),
              helperText: widget.helperText,
              suffixIcon:
                  widget.suffixIcon ??
                  (widget.onClear != null && text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            setState(() => _resolvedDate = null);
                            if (widget.controller != null) {
                              widget.controller!.clear();
                            }
                            widget.onClear?.call();
                          },
                        )
                      : IconButton(
                          icon: const Icon(Icons.calendar_month, size: 20),
                          onPressed: widget.enabled
                              ? () => _openCalendar(context)
                              : null,
                        )),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 14,
              ),
            ),
            child: Text(
              text.isEmpty ? widget.hintText : text,
              style: TextStyle(
                fontSize: 15,
                color: text.isEmpty
                    ? theme.hintColor
                    : theme.textTheme.bodyLarge?.color,
                fontWeight: text.isEmpty ? FontWeight.normal : FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
