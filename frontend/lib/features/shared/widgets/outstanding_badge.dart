import 'package:flutter/material.dart';

import '../utils/money.dart';

/// Displays an outstanding INR balance with clear status colouring:
/// red for due/overdue, green for settled, grey for advance/neutral.
class OutstandingBadge extends StatelessWidget {
  const OutstandingBadge({
    super.key,
    required this.amountPaise,
    this.isOverdue = false,
    this.compact = false,
  });

  final int amountPaise;
  final bool isOverdue;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final Color bgColor;
    final Color fgColor;
    final String label;

    if (amountPaise > 0) {
      bgColor = Colors.red.shade50;
      fgColor = Colors.red.shade800;
      final formatted = Money.formatPaise(amountPaise);
      label = isOverdue ? 'Overdue $formatted' : 'Due $formatted';
    } else if (amountPaise < 0) {
      bgColor = Colors.grey.shade200;
      fgColor = Colors.grey.shade800;
      label = 'Advance ${Money.formatPaise(amountPaise.abs())}';
    } else {
      bgColor = Colors.green.shade50;
      fgColor = Colors.green.shade800;
      label = compact ? '₹0' : 'Settled';
    }

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: fgColor,
          fontWeight: FontWeight.bold,
          fontSize: compact ? 12 : 13,
        ),
      ),
    );
  }
}
