import 'package:flutter/material.dart';

void notify(BuildContext context, String message) {
  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 5)),
    );
}

Future<void> save(BuildContext context, Future<void> operation) async {
  try {
    await operation;
  } catch (_) {
    if (context.mounted) notify(context, 'Could not save your changes.');
  }
}
