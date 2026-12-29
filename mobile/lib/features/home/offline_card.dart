import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ludo/core/app_route.dart';
import 'package:ludo/core/widgets/confirm_dialog.dart';
import 'package:ludo/features/game/saved_match.dart';
import 'package:ludo/features/home/game_card.dart';
import 'package:material_ui/material_ui.dart';

// The games on this phone, with the saved one (docs/LUDO_UI_SPEC.md, screen 1).
class OfflineCard extends ConsumerWidget {
  const OfflineCard({super.key});

  Future<void> _start(
    BuildContext context,
    WidgetRef widgetRef, {
    required bool hasSaved,
  }) async {
    if (hasSaved) {
      final isSure = await askToStartNew(context);
      if (!isSure || !context.mounted) return;
      await saveMatchOrTell(context, widgetRef, null);
      if (!context.mounted) return;
    }
    unawaited(context.pushNamed(AppRoute.newGame.name));
  }

  Future<void> _quit(BuildContext context, WidgetRef widgetRef) async {
    final isSure = await askToQuit(context, 'It will be deleted.');
    if (isSure && context.mounted) {
      await saveMatchOrTell(context, widgetRef, null);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef widgetRef) {
    final match = widgetRef.watch(savedMatchProvider);
    return GameCard(
      icon: Icons.smartphone,
      title: 'Offline',
      note: match == null ? 'On this phone' : 'Turn: ${match.activeSeat.name}',
      startLabel: 'Play Now',
      onStart: () => _start(context, widgetRef, hasSaved: match != null),
      open: match == null
          ? null
          : (
              onContinue: () => context.pushNamed(AppRoute.game.name),
              onQuit: () => _quit(context, widgetRef),
            ),
    );
  }
}
