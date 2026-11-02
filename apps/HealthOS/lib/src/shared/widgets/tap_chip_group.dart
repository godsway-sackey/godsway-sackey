import 'package:flutter/material.dart';
import '../../theme/gs_brand.dart';
import '../../theme/gs_spacing.dart';

class TapChipItem<T> {
  final T value;
  final String label;
  final String? subtitle;
  final IconData? icon;

  const TapChipItem({
    required this.value,
    required this.label,
    this.subtitle,
    this.icon,
  });
}

class TapChipGroup<T> extends StatelessWidget {
  final String? label;
  final String? helperText;
  final List<TapChipItem<T>> items;
  final T? selectedValue;
  final ValueChanged<T?> onChanged;
  final bool allowDeselect;
  final bool showOtherField;
  final String? otherFieldValue;
  final ValueChanged<String>? onOtherFieldChanged;
  final String otherFieldLabel;
  final bool isOtherSelected;
  final bool forceVertical;

  const TapChipGroup({
    super.key,
    this.label,
    this.helperText,
    required this.items,
    required this.selectedValue,
    required this.onChanged,
    this.allowDeselect = false,
    this.showOtherField = false,
    this.otherFieldValue,
    this.onOtherFieldChanged,
    this.otherFieldLabel = 'Specify other details',
    this.isOtherSelected = false,
    this.forceVertical = false,
  });

  @override
  Widget build(BuildContext context) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) ...[
          Text(
            label!,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: brand.primary,
            ),
          ),
          const SizedBox(height: GSSpacing.xs),
        ],
        if (helperText != null) ...[
          Text(
            helperText!,
            style: theme.textTheme.bodySmall?.copyWith(color: brand.muted),
          ),
          const SizedBox(height: GSSpacing.sm),
        ],
        LayoutBuilder(
          builder: (context, constraints) {
            final maxWidth =
                constraints.maxWidth.isFinite ? constraints.maxWidth : 360.0;
            final hasLongLabel = items.any(
              (i) => i.label.length > 26 || (i.subtitle?.length ?? 0) > 34,
            );
            final int columns;
            if (forceVertical ||
                maxWidth < 340 ||
                (hasLongLabel && maxWidth < 520)) {
              columns = 1;
            } else if (maxWidth >= 680 && items.length >= 3 && !hasLongLabel) {
              columns = 3;
            } else {
              columns = items.length == 1 ? 1 : 2;
            }
            final chipWidth = columns == 1
                ? maxWidth
                : (maxWidth - (GSSpacing.sm * (columns - 1))) / columns;

            return Wrap(
              spacing: GSSpacing.sm,
              runSpacing: GSSpacing.sm,
              children: items.map((item) {
                final isSelected = selectedValue == item.value;
                return SizedBox(
                  width: chipWidth,
                  child: InkWell(
                    onTap: () {
                      if (isSelected && allowDeselect) {
                        onChanged(null);
                      } else {
                        onChanged(item.value);
                      }
                    },
                    borderRadius: BorderRadius.circular(brand.buttonRadius),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      constraints: const BoxConstraints(
                        minHeight: GSSpacing.minTouch,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: GSSpacing.md,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected ? brand.accent : brand.cardSolid,
                        borderRadius: BorderRadius.circular(brand.buttonRadius),
                        border: Border.all(
                          color: isSelected ? brand.accent : brand.border,
                          width: isSelected ? 2 : 1,
                        ),
                        boxShadow: isSelected ? brand.shadow : null,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            item.icon ??
                                (isSelected
                                    ? Icons.check_circle
                                    : Icons.radio_button_unchecked),
                            size: 20,
                            color: isSelected ? Colors.white : brand.primary,
                          ),
                          const SizedBox(width: GSSpacing.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  item.label,
                                  softWrap: true,
                                  style: theme.textTheme.bodyLarge?.copyWith(
                                    fontSize: 16,
                                    fontWeight: isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color:
                                        isSelected ? Colors.white : brand.text,
                                  ),
                                ),
                                if (item.subtitle != null) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    item.subtitle!,
                                    softWrap: true,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: isSelected
                                          ? Colors.white.withValues(alpha: 0.9)
                                          : brand.muted,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
        if (showOtherField && isOtherSelected) ...[
          const SizedBox(height: GSSpacing.sm),
          TextFormField(
            initialValue: otherFieldValue,
            onChanged: onOtherFieldChanged,
            style: const TextStyle(fontSize: 16),
            decoration: InputDecoration(
              labelText: otherFieldLabel,
              prefixIcon: const Icon(Icons.edit_note, size: 20),
            ),
          ),
        ],
      ],
    );
  }
}
