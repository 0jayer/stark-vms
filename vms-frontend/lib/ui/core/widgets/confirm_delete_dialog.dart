import 'package:flutter/material.dart';
import '../../../app/theme.dart';

/// Displays a confirmation dialog before deleting a vehicle.
/// Uses red styling specifically for the destructive delete action.
Future<bool?> showConfirmDeleteDialog({
  required BuildContext context,
  required String vehicleNumber,
}) {
  return showConfirmDeleteEntityDialog(
    context: context,
    message:
        'Are you sure you want to delete vehicle "$vehicleNumber"? This action cannot be undone.',
    confirmLabel: 'Delete Vehicle',
  );
}

/// Displays a confirmation dialog before deleting a driver.
Future<bool?> showConfirmDeleteDriverDialog({
  required BuildContext context,
  required String driverName,
}) {
  return showConfirmDeleteEntityDialog(
    context: context,
    message:
        'Are you sure you want to delete driver "$driverName"? Any assigned vehicles will be unassigned. This action cannot be undone.',
    confirmLabel: 'Delete Driver',
  );
}

/// Generic confirmation dialog for destructive delete actions.
Future<bool?> showConfirmDeleteEntityDialog({
  required BuildContext context,
  required String message,
  required String confirmLabel,
}) {
  return showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: AppTheme.errorRed, size: 28),
          SizedBox(width: 12),
          Text(
            'Confirm Delete',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: AppTheme.deepBlue,
              fontSize: 18,
            ),
          ),
        ],
      ),
      content: Text(
        message,
        style: const TextStyle(
          color: AppTheme.textSecondary,
          fontSize: 14,
          height: 1.5,
        ),
      ),
      actionsPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: AppTheme.errorRed,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
}

