import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/app_route.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/online/online_api.dart';
import 'package:ludo/core/outlined_box.dart';
import 'package:ludo/core/save_or_tell.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:ludo/core/widgets/confirm_dialog.dart';
import 'package:ludo/core/widgets/haptic_icon_button.dart';
import 'package:ludo/core/widgets/tappable.dart';
import 'package:ludo/features/online/my_match_provider.dart';
import 'package:material_ui/material_ui.dart';

// The way back to the open online game, and out of it for good. It is as tall as the button whose place it takes.
class OnlineCard extends StatelessWidget {
  const OnlineCard(this.matchId, {super.key});

  final String matchId;

  Future<void> _leave(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final providers = ProviderScope.containerOf(context);
    final isSure = await askToConfirm(
      context,
      title: 'Leave for good?',
      message: 'You lose your seat. If the game has started, a bot takes it and you cannot come back.',
      confirmLabel: 'Leave for good',
    );
    if (!isSure) return;
    await runOrTell(messenger, () async {
      await leaveMatch();
      providers.invalidate(myMatchProvider);
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DecoratedBox(
      decoration: outlinedBox(colors),
      child: Row(
        children: [
          Expanded(
            child: Tappable(
              onTap: () => context.pushNamed(
                AppRoute.onlineMatch.name,
                pathParameters: {'matchId': matchId},
              ),
              child: Container(
                constraints: const BoxConstraints(minHeight: buttonHeight),
                alignment: Alignment.center,
                padding: const EdgeInsets.only(left: space8),
                // Smaller where half a screen is too narrow for it.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Your online game',
                        style: captionStyle.copyWith(color: colors.muted),
                      ),
                      const Text('Return', style: panelStyle),
                    ],
                  ),
                ),
              ),
            ),
          ),
          HapticIconButton(
            icon: Icons.close,
            tooltip: 'Leave for good',
            onPressed: () => _leave(context),
          ),
        ],
      ),
    );
  }
}
