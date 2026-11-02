import 'package:flutter/material.dart';

/// Full-width, equal-width clinical vital sign input field with integrated
/// Decision Support System (DSS) physiological range alerts.
class HealthOsVitalField extends StatelessWidget {
  final String label;
  final String unit;
  final double? value;
  final ValueChanged<double?> onChanged;
  final double? normalMin;
  final double? normalMax;
  final bool isIntegerOnly;
  final IconData? icon;
  final String? alertMessage;

  const HealthOsVitalField({
    super.key,
    required this.label,
    required this.unit,
    required this.value,
    required this.onChanged,
    this.normalMin,
    this.normalMax,
    this.isIntegerOnly = false,
    this.icon,
    this.alertMessage,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    bool isLow = false;
    bool isHigh = false;
    if (value != null) {
      if (normalMin != null && value! < normalMin!) isLow = true;
      if (normalMax != null && value! > normalMax!) isHigh = true;
    }
    final isAbnormal = isLow || isHigh;

    String? dssWarning = alertMessage;
    if (dssWarning == null && isAbnormal) {
      if (isLow) {
        dssWarning = 'Low (Normal: $normalMin - $normalMax $unit)';
      } else if (isHigh) {
        dssWarning = 'Elevated / High (Normal: $normalMin - $normalMax $unit)';
      }
    }

    final initialText = value != null
        ? (isIntegerOnly ? value!.toInt().toString() : value.toString())
        : '';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            initialValue: initialText,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: isAbnormal ? const Color(0xFFB91C1C) : theme.textTheme.bodyLarge?.color,
            ),
            decoration: InputDecoration(
              labelText: '$label ($unit)',
              prefixIcon: icon != null
                  ? Icon(
                      icon,
                      size: 22,
                      color: isAbnormal ? const Color(0xFFDC2626) : theme.colorScheme.primary,
                    )
                  : null,
              suffixText: unit,
              suffixStyle: TextStyle(
                fontWeight: FontWeight.w600,
                color: isAbnormal ? const Color(0xFFDC2626) : theme.hintColor,
              ),
              filled: isAbnormal,
              fillColor: isAbnormal ? const Color(0xFFFEF2F2) : null,
              enabledBorder: isAbnormal
                  ? OutlineInputBorder(
                      borderSide: const BorderSide(color: Color(0xFFEF4444), width: 1.5),
                      borderRadius: BorderRadius.circular(8),
                    )
                  : null,
              focusedBorder: isAbnormal
                  ? OutlineInputBorder(
                      borderSide: const BorderSide(color: Color(0xFFDC2626), width: 2.0),
                      borderRadius: BorderRadius.circular(8),
                    )
                  : null,
            ),
            onChanged: (text) {
              if (text.trim().isEmpty) {
                onChanged(null);
              } else {
                final parsed = double.tryParse(text.trim());
                onChanged(parsed);
              }
            },
          ),
          if (isAbnormal && dssWarning != null) ...[
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFFEE2E2),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: const Color(0xFFFCA5A5)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded, size: 16, color: Color(0xFFB91C1C)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      dssWarning,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF991B1B),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

