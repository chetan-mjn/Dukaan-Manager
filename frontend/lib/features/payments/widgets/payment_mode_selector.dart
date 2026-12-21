import 'package:flutter/material.dart';

import '../models/payment_mode.dart';

/// Large touch-friendly selector for [PaymentMode].
class PaymentModeSelector extends StatelessWidget {
  const PaymentModeSelector({
    super.key,
    required this.selectedMode,
    required this.onChanged,
    this.enabled = true,
  });

  final PaymentMode selectedMode;
  final ValueChanged<PaymentMode> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: PaymentMode.values.map((mode) {
        final isSelected = mode == selectedMode;
        return ChoiceChip(
          label: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: Text(mode.label),
          ),
          selected: isSelected,
          onSelected: enabled ? (_) => onChanged(mode) : null,
        );
      }).toList(),
    );
  }
}
