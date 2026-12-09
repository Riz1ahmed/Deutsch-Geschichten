import 'package:flutter/material.dart';

import 'package:deutsch_geschichten/data/models/story.dart';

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
