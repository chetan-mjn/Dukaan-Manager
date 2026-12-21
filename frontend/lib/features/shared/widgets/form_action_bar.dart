import 'package:flutter/material.dart';

/// Standard bottom action row for forms: Outlined "Cancel" and Filled "Save"
/// with minimum 48px touch targets and inline progress indicator.
class FormActionBar extends StatelessWidget {
  const FormActionBar({
    super.key,
    required this.onSave,
    required this.onCancel,
    this.saveLabel = 'Save',
    this.cancelLabel = 'Cancel',
    this.isSaving = false,
  });

  final VoidCallback? onSave;
  final VoidCallback? onCancel;
  final String saveLabel;
  final String cancelLabel;
  final bool isSaving;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 48,
            child: OutlinedButton(
              onPressed: isSaving ? null : onCancel,
              child: Text(cancelLabel),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 2,
          child: SizedBox(
            height: 48,
            child: FilledButton(
              onPressed: isSaving ? null : onSave,
              child: isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(saveLabel),
            ),
          ),
        ),
      ],
    );
  }
}
