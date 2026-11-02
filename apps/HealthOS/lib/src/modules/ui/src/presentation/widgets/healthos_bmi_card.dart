import 'package:health_centre_app/gs_domain_common.dart';
import 'package:flutter/material.dart';

/// Reactive BMI calculator and standard WHO alert card.
///
/// Automatically calculates Body Mass Index (BMI in kg/m²) when weight (kg)
/// and height (cm or m) are recorded, displaying standard WHO classifications
/// and clinical alerts.
class HealthOsBmiCard extends StatelessWidget {
  final double? weightKg;
  final double? heightCm;
  final double? height;
  final String labelPrefix;

  const HealthOsBmiCard({
    super.key,
    required this.weightKg,
    this.heightCm,
    this.height,
    this.labelPrefix = 'BMI',
  });

  /// Calculates BMI using the canonical [BmiCalculator] utility,
  /// accepting height in centimeters or meters.
  static double? calculateBmi(dynamic weightKg, dynamic height) {
    return BmiCalculator.calculate(weightKg: weightKg, height: height);
  }

  @override
  Widget build(BuildContext context) {
    final effectiveHeight = height ?? heightCm;
    final assessment = BmiCalculator.assess(
      weightKg: weightKg,
      height: effectiveHeight,
    );
    if (assessment == null) return const SizedBox.shrink();

    final categoryStyle = _BmiCategoryStyle.fromCategory(assessment.category);

    return Container(
      margin: const EdgeInsets.only(top: 8, bottom: 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: categoryStyle.backgroundColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: categoryStyle.borderColor, width: 1.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(categoryStyle.icon, size: 24, color: categoryStyle.textColor),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '$labelPrefix: ${assessment.formattedBmi} kg/m²',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: categoryStyle.textColor,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: categoryStyle.textColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: categoryStyle.borderColor),
                      ),
                      child: Text(
                        assessment.categoryLabel,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: categoryStyle.textColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  assessment.clinicalAlert,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: categoryStyle.textColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${assessment.weightKg.toStringAsFixed(1)} kg • ${assessment.heightCm.toStringAsFixed(0)} cm',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w400,
                    color: categoryStyle.textColor.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BmiCategoryStyle {
  final Color backgroundColor;
  final Color borderColor;
  final Color textColor;
  final IconData icon;

  const _BmiCategoryStyle({
    required this.backgroundColor,
    required this.borderColor,
    required this.textColor,
    required this.icon,
  });

  factory _BmiCategoryStyle.fromCategory(BmiCategory category) {
    switch (category) {
      case BmiCategory.underweight:
        return const _BmiCategoryStyle(
          backgroundColor: Color(0xFFFEF3C7),
          borderColor: Color(0xFFFCD34D),
          textColor: Color(0xFF92400E),
          icon: Icons.info_outline,
        );
      case BmiCategory.normalWeight:
        return const _BmiCategoryStyle(
          backgroundColor: Color(0xFFD1FAE5),
          borderColor: Color(0xFF6EE7B7),
          textColor: Color(0xFF065F46),
          icon: Icons.check_circle_outline,
        );
      case BmiCategory.overweight:
        return const _BmiCategoryStyle(
          backgroundColor: Color(0xFFFFEDD5),
          borderColor: Color(0xFFFDBA74),
          textColor: Color(0xFF9A3412),
          icon: Icons.warning_amber_rounded,
        );
      case BmiCategory.obesityClass1:
        return const _BmiCategoryStyle(
          backgroundColor: Color(0xFFFEE2E2),
          borderColor: Color(0xFFFCA5A5),
          textColor: Color(0xFF991B1B),
          icon: Icons.warning_rounded,
        );
      case BmiCategory.obesityClass2:
        return const _BmiCategoryStyle(
          backgroundColor: Color(0xFFFEE2E2),
          borderColor: Color(0xFFF87171),
          textColor: Color(0xFF7F1D1D),
          icon: Icons.report_problem_rounded,
        );
      case BmiCategory.obesityClass3:
        return const _BmiCategoryStyle(
          backgroundColor: Color(0xFFF3E8FF),
          borderColor: Color(0xFFD8B4FE),
          textColor: Color(0xFF581C87),
          icon: Icons.health_and_safety_outlined,
        );
    }
  }
}
