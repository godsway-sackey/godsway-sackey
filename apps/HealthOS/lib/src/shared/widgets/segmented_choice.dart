import 'package:flutter/material.dart';
import '../../theme/gs_brand.dart';
import '../../theme/gs_spacing.dart';
import '../../features/opd/domain/encounter.dart';

class ThreeWayChoiceControl extends StatelessWidget {
  final String label;
  final String? subtitle;
  final ScreeningAnswer? value;
  final ValueChanged<ScreeningAnswer?> onChanged;
  final bool required;

  const ThreeWayChoiceControl({
    super.key,
    required this.label,
    this.subtitle,
    required this.value,
    required this.onChanged,
    this.required = false,
  });

  @override
  Widget build(BuildContext context) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(GSSpacing.sm),
      decoration: BoxDecoration(
        color: brand.cardSolid,
        borderRadius: BorderRadius.circular(brand.cardRadius),
        border: Border.all(color: brand.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label + (required ? ' *' : ''),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: brand.primary,
                  ),
                ),
              ),
              if (value == null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: brand.highlight.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'Select Answer',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: brand.primary,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: brand.muted,
                fontSize: 12,
              ),
            ),
          ],
          const SizedBox(height: GSSpacing.sm),
          Row(
            children: [
              _buildChoiceButton(
                context,
                answer: ScreeningAnswer.yes,
                icon: Icons.check_circle_outline,
                activeColor: Colors.green.shade700,
              ),
              const SizedBox(width: GSSpacing.xs),
              _buildChoiceButton(
                context,
                answer: ScreeningAnswer.no,
                icon: Icons.cancel_outlined,
                activeColor: brand.primary,
              ),
              const SizedBox(width: GSSpacing.xs),
              _buildChoiceButton(
                context,
                answer: ScreeningAnswer.unknown,
                icon: Icons.help_outline,
                activeColor: brand.highlight,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChoiceButton(
    BuildContext context, {
    required ScreeningAnswer answer,
    required IconData icon,
    required Color activeColor,
  }) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;
    final isSelected = value == answer;

    return Expanded(
      child: InkWell(
        onTap: () {
          onChanged(isSelected ? null : answer);
        },
        borderRadius: BorderRadius.circular(brand.buttonRadius),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          height: GSSpacing.minTouch,
          decoration: BoxDecoration(
            color: isSelected ? activeColor : brand.background,
            borderRadius: BorderRadius.circular(brand.buttonRadius),
            border: Border.all(
              color: isSelected ? activeColor : brand.border,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 14,
                  color: isSelected ? Colors.white : brand.primary,
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    answer.label,
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                    style: TextStyle(
                      color: isSelected ? Colors.white : brand.text,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
