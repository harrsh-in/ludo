import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ludo/core/app_name.dart';
import 'package:ludo/core/app_theme.dart';
import 'package:ludo/core/router.dart';
import 'package:material_ui/material_ui.dart';

void main() => runApp(const ProviderScope(child: LudoApp()));

class LudoApp extends ConsumerWidget {
  const LudoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef widgetRef) {
    return MaterialApp.router(
      title: appName,
      theme: appTheme(Brightness.light),
      darkTheme: appTheme(Brightness.dark),
      routerConfig: widgetRef.watch(routerProvider),
    );
  }
}
