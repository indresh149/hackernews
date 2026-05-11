import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../features/settings/theme_mode_provider.dart';
import 'router.dart';
import 'theme/app_theme.dart';

/// Design baseline: 390 × 844 (iPhone 14 / Pixel 7 portrait). Every `.w`,
/// `.h`, `.sp`, `.r` extension scales relative to this, so the UI looks
/// the same on a 320dp budget phone and a 480dp foldable.
const Size _designSize = Size(390, 844);

class HackerNewsApp extends ConsumerWidget {
  const HackerNewsApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    return ScreenUtilInit(
      designSize: _designSize,
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, _) {
        return MaterialApp.router(
          title: 'Hacker News',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: themeMode,
          routerConfig: appRouter,
        );
      },
    );
  }
}
