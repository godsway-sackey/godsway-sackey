import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/gs_brand.dart';

class VitalFieldInput extends StatelessWidget {
  final String label;
  final String unit;
  final double? value;
  final ValueChanged<double?> onChanged;
  final double? normalMin;
  final double? normalMax;
  final bool isIntegerOnly;

  const VitalFieldInput({
    super.key,
    required this.label,
    required this.unit,
    required this.value,
    required this.onChanged,
    this.normalMin,
    this.normalMax,
    this.isIntegerOnly = false,
  });

  @override
  Widget build(BuildContext context) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;
    final theme = Theme.of(context);

    bool isAbnormal = false;
    if (value != null) {
      if (normalMin != null && value! < normalMin!) isAbnormal = true;
      if (normalMax != null && value! > normalMax!) isAbnormal = true;
    }

    final borderColor = isAbnormal ? const Color(0xFFDC2626) : brand.border;
    final inputColor = isAbnormal ? const Color(0xFFB91C1C) : brand.text;

    return TextFormField(
      initialValue: value != null
          ? (isIntegerOnly ? value!.toInt().toString() : value.toString())
          : '',
      keyboardType: TextInputType.numberWithOptions(decimal: !isIntegerOnly),
      inputFormatters: [
        FilteringTextInputFormatter.allow(
          RegExp(isIntegerOnly ? r'^\d*$' : r'^\d*\.?\d*$'),
        ),
      ],
      style: theme.textTheme.bodyLarge?.copyWith(
        fontWeight: FontWeight.w600,
        color: inputColor,
      ),
      decoration: InputDecoration(
        labelText: label,
        hintText: 'Enter $label',
        prefixIcon: Icon(_iconFor(label),
            color: isAbnormal ? borderColor : brand.primary),
        suffixText: unit,
        suffixStyle: theme.textTheme.bodyMedium?.copyWith(color: brand.muted),
        filled: true,
        fillColor: isAbnormal ? const Color(0xFFFEF2F2) : brand.cardSolid,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(brand.buttonRadius),
          borderSide: BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(brand.buttonRadius),
          borderSide: BorderSide(
              color: isAbnormal ? borderColor : brand.accent, width: 2),
        ),
      ),
      onChanged: (text) => onChanged(
        text.trim().isEmpty ? null : double.tryParse(text.trim()),
      ),
    );
  }

  IconData _iconFor(String fieldLabel) {
    switch (fieldLabel) {
      case 'Temp':
        return Icons.thermostat_outlined;
      case 'Pulse Rate':
        return Icons.favorite_outline;
      case 'BP Systolic':
      case 'BP Diastolic':
        return Icons.monitor_heart_outlined;
      case 'Resp Rate':
        return Icons.air_outlined;
      case 'SpO2':
        return Icons.water_drop_outlined;
      case 'Weight':
        return Icons.scale_outlined;
      default:
        return Icons.edit_outlined;
    }
  }
}
