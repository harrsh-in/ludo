import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ludo/core/app_route.dart';
import 'package:ludo/core/online/online_api.dart';
import 'package:ludo/core/online/online_words.dart';
import 'package:ludo/core/save_or_tell.dart';
import 'package:ludo/core/widgets/confirm_dialog.dart';
import 'package:ludo/features/home/game_card.dart';
import 'package:ludo/features/online/my_match_provider.dart';
import 'package:material_ui/material_ui.dart';

// Play with friends, with the open online game of this player.
class OnlineCard extends ConsumerWidget {
  const OnlineCard({super.key});

  String _quitWords(OpenMatch match) =>
      onlineQuitWords(isStarted: match.isStarted, isHost: match.isHost);

  // The server keeps one open game for each person, so [open] goes before the screen of a new one.
  Future<void> _start(BuildContext context, OpenMatch? open) async {
    if (open != null) {
      final messenger = ScaffoldMessenger.of(context);
      final isSure = await askToStartNew(context, _quitWords(open));
      if (!isSure || !await runOrTell(messenger, leaveMatch)) return;
      if (!context.mounted) return;
    }
    unawaited(context.pushNamed(AppRoute.online.name));
  }

  Future<void> _quit(BuildContext context, OpenMatch open) async {
    final messenger = ScaffoldMessenger.of(context);
    final providers = ProviderScope.containerOf(context);
    final isSure = await askToQuit(context, _quitWords(open));
    if (isSure && await runOrTell(messenger, leaveMatch)) {
      providers.invalidate(myMatchProvider);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef widgetRef) {
    final match = widgetRef.watch(myMatchProvider).value;
    return GameCard(
      icon: Icons.public,
      title: 'Online',
      note: match?.isStarted == false ? 'Not started yet' : 'With friends',
      startLabel: playOnlineTitle,
      onStart: () => _start(context, match),
      open: match == null
          ? null
          : (
              onContinue: () => context.pushNamed(
                AppRoute.onlineMatch.name,
                pathParameters: {matchParameter: match.matchId},
              ),
              onQuit: () => _quit(context, match),
            ),
    );
  }
}
