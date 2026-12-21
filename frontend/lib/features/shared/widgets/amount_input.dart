import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../utils/money.dart';

/// Decimal-safe INR amount input field for forms.
class AmountInput extends StatelessWidget {
  const AmountInput({
    super.key,
    required this.controller,
    required this.labelText,
    this.hintText = '0.00',
    this.allowZero = true,
    this.maxPaise,
    this.enabled = true,
    this.validator,
    this.onChanged,
  });

  final TextEditingController controller;
  final String labelText;
  final String hintText;
  final bool allowZero;
  final int? maxPaise;
  final bool enabled;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      enabled: enabled,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
      ],
      decoration: InputDecoration(
        labelText: labelText,
        hintText: hintText,
        prefixText: '₹ ',
        border: const OutlineInputBorder(),
      ),
      onChanged: onChanged,
      validator: validator ??
          (value) {
            final text = (value ?? '').trim();
            if (text.isEmpty) {
              return allowZero ? null : 'Enter an amount';
            }
            final paise = Money.tryParseRupeesToPaise(text);
            if (paise == null) {
              return 'Enter a valid amount (max 2 decimals)';
            }
            if (!allowZero && paise <= 0) {
              return 'Amount must be greater than 0';
            }
            if (maxPaise != null && paise > maxPaise!) {
              return 'Amount cannot exceed ${Money.formatPaise(maxPaise!)}';
            }
            return null;
          },
    );
  }
}
