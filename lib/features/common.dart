import 'package:flutter/material.dart';

import '../data/story.dart';

void notify(BuildContext context, String message, {SnackBarAction? action}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 5),
        action: action,
      ),
    );
}

Future<void> save(BuildContext context, Future<void> operation) async {
  try {
    await operation;
  } catch (_) {
    if (context.mounted) notify(context, 'Could not save your changes.');
  }
}

class Illustration extends StatelessWidget {
  const Illustration(this.story, {super.key, this.thumbnail = false});
  final Story story;
  final bool thumbnail;

  @override
  Widget build(BuildContext context) => Image(
    image: story.illustration,
    fit: thumbnail ? BoxFit.cover : BoxFit.contain,
    width: double.infinity,
    excludeFromSemantics: true,
    errorBuilder: (_, _, _) =>
        const Center(child: Icon(Icons.broken_image_outlined)),
  );
}
