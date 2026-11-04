import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// HealthOS-local adaptation of the existing GS 6-digit on-screen PIN style.
///
/// This is only a keypad: no credentials are stored or verified here. HealthOS
/// WorkerRepository remains the sole authentication authority. Keeping this
/// widget inside HealthOS avoids changing the separate apps/emr project.
class HealthOsPinPad extends StatelessWidget {
  const HealthOsPinPad({
    super.key,
    required this.controller,
    this.enabled = true,
    this.onDone,
    this.maxDigits = 6,
  });

  final TextEditingController controller;
  final bool enabled;
  final VoidCallback? onDone;
  final int maxDigits;

  void _digit(String digit) {
    if (!enabled || controller.text.length >= maxDigits) return;
    HapticFeedback.selectionClick();
    controller.value = TextEditingValue(
      text: '${controller.text}$digit',
      selection: TextSelection.collapsed(
        offset: controller.text.length + digit.length),
    );
  }

  void _erase() {
    if (!enabled || controller.text.isEmpty) return;
    HapticFeedback.selectionClick();
    final text = controller.text.substring(0, controller.text.length - 1);
    controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    Widget key(String label, VoidCallback? action, {IconData? icon}) =>
      SizedBox(
        width: 72,
        height: 55,
        child: OutlinedButton(
          key: Key('healthos_keypad_${label.isEmpty ? 'done' : label}'),
          onPressed: enabled ? action : null,
          style: OutlinedButton.styleFrom(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16)),
            padding: EdgeInsets.zero,
          ),
          child: icon == null
            ? Text(label, style: TextStyle(fontSize: 21,
                fontWeight: FontWeight.w700, color: primary))
            : Icon(icon, color: primary),
        ),
      );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (_, value, __) => Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(maxDigits, (i) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: Icon(
                i < value.text.length
                    ? Icons.circle : Icons.circle_outlined,
                size: 14,
                color: primary,
              ),
            )),
          ),
        ),
        const SizedBox(height: 18),
        for (final row in const <List<String>>[
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
        ]) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (final digit in row) Padding(
                padding: const EdgeInsets.all(4),
                child: key(digit, () => _digit(digit)),
              ),
            ],
          ),
          const SizedBox(height: 2),
        ],
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(width: 80),
            Padding(
              padding: const EdgeInsets.all(4),
              child: key('0', () => _digit('0')),
            ),
            Padding(
              padding: const EdgeInsets.all(4),
              child: key('delete', _erase, icon: Icons.backspace_outlined),
            ),
          ],
        ),
        if (onDone != null) ...[
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: enabled ? onDone : null,
            icon: const Icon(Icons.lock_open_outlined),
            label: const Text('Unlock'),
          ),
        ],
      ],
    );
  }
}
