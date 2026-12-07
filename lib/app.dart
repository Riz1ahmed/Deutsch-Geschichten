import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'features/screen/library.dart';
import 'view_models.dart';

class DeutschGeschichtenApp extends ConsumerWidget {
  const DeutschGeschichtenApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(userProvider);
    ThemeData theme(Brightness brightness) {
      final scheme = ColorScheme.fromSeed(
        seedColor: const Color(0xff3d91c4),
        brightness: brightness,
      );
      return ThemeData(
        colorScheme: scheme,
        scaffoldBackgroundColor: brightness == Brightness.light
            ? const Color(0xfff6f9fc)
            : scheme.surface,
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
      );
    }

    return MaterialApp(
      title: 'Deutsch Geschichten',
      debugShowCheckedModeBanner: false,
      theme: theme(Brightness.light),
      darkTheme: theme(Brightness.dark),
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
