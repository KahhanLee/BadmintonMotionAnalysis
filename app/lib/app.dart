import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shuttlesense/core/router/app_router.dart';
import 'package:shuttlesense/core/theme/app_fonts.dart';
import 'package:shuttlesense/core/theme/app_theme.dart';

class ShuttleSenseApp extends ConsumerWidget {
  const ShuttleSenseApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final fonts = ref.watch(appFontsProvider);
    return MaterialApp.router(
      title: 'ShuttleSense AI',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(fonts),
      darkTheme: AppTheme.dark(fonts),
      routerConfig: router,
    );
  }
}
