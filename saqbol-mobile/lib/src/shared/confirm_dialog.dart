import 'package:flutter/material.dart';

import 'app_theme.dart';

/// Asks before something is deleted for good. True only when the user
/// confirmed; closing the dialog any other way counts as no.
Future<bool> confirmDeletion(
  BuildContext context, {
  required String title,
  required String body,
  required String confirm,
  required String cancel,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(cancel)),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: context.saq.scam),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(confirm),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
