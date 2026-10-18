import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

/// Asks "are you sure?" and returns true if the answer is yes.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
  bool destructive = true,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          style: TextButton.styleFrom(
            foregroundColor:
                destructive ? AppColors.redText : AppColors.primary,
          ),
          child: Text(action),
        ),
      ],
    ),
  );
  return result ?? false;
}