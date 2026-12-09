import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:deutsch_geschichten/app_theme.dart';
import 'package:deutsch_geschichten/features/library/library_screen.dart';
import 'package:deutsch_geschichten/state/user_view_model.dart';

class DeutschGeschichtenApp extends ConsumerWidget {
  const DeutschGeschichtenApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(userProvider);
    return MaterialApp(
      title: 'Deutsch Geschichten',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(Brightness.light),
      darkTheme: buildAppTheme(Brightness.dark),
      themeMode: data.asData?.value.themeMode,
      home: data.when(
        data: (_) => const LibraryScreen(),
        loading: () =>
            const Scaffold(body: Center(child: CircularProgressIndicator())),
        error: (_, _) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => ref.invalidate(userProvider),
              child: const Text('Could not load preferences. Retry'),
            ),
          ),
        ),
      ),
    );
  }
}
