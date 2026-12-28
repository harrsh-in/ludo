import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/app_route.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/outlined_box.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:ludo/core/widgets/confirm_dialog.dart';
import 'package:ludo/core/widgets/haptic_icon_button.dart';
import 'package:ludo/core/widgets/main_button.dart';
import 'package:ludo/core/widgets/seat_token.dart';
import 'package:ludo/engine/ludo_match.dart';
import 'package:ludo/features/game/saved_match.dart';
import 'package:material_ui/material_ui.dart';

// The Resume Match card (docs/LUDO_UI_SPEC.md, screen 1).
class ResumeCard extends ConsumerWidget {
  const ResumeCard(this.match, {super.key});

  final LudoMatch match;

  @override
  Widget build(BuildContext context, WidgetRef widgetRef) {
    final bots = match.seats.where((seat) => seat.isBot).length;
    final count = match.seats.length - bots;
    final people = count == 1 ? '1 Player' : '$count Players';
    final mode = switch (bots) {
      0 => people,
      1 => '$people + 1 Bot',
      _ => '$people + $bots Bots',
    };
    final turn = match.activeSeat.color;
    return Container(
      decoration: outlinedBox(context.colors),
      padding: const EdgeInsets.all(space12),
      child: Column(
        spacing: space8,
        children: [
          Row(
            spacing: space12,
            children: [
              // Whose turn it is, seen before it is read.
              SeatToken(turn),
              Expanded(
                child: Text('$mode • Turn: ${turn.label}', style: rowStyle),
              ),
              HapticIconButton(
                icon: Icons.close,
                tooltip: 'Delete game',
                onPressed: () => _discard(context, widgetRef),
              ),
            ],
          ),
          MainButton(
            'Continue',
            onPressed: () => context.pushNamed(AppRoute.game.name),
          ),
        ],
      ),
    );
  }

  Future<void> _discard(BuildContext context, WidgetRef widgetRef) async {
    final isConfirmed = await askToConfirm(
      context,
      title: 'Delete this game?',
      message: 'You cannot get it back.',
      confirmLabel: 'Delete',
    );
    if (isConfirmed && context.mounted) {
      await saveMatchOrTell(context, widgetRef, null);
    }
  }
}
