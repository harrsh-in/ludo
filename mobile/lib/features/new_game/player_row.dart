import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/haptics.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/outlined_box.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:ludo/core/widgets/color_row.dart';
import 'package:ludo/core/widgets/color_sheet.dart';
import 'package:ludo/core/widgets/name_field.dart';
import 'package:ludo/core/widgets/seat_token.dart';
import 'package:ludo/core/widgets/tappable.dart';
import 'package:ludo/features/new_game/new_game_provider.dart';
import 'package:material_ui/material_ui.dart';

// One player of the new game: color, name and, for all but the first, the bot switch. The row of a bot cannot be edited.
class PlayerRow extends ConsumerStatefulWidget {
  const PlayerRow(this.index, {super.key});

  final int index;

  @override
  ConsumerState<PlayerRow> createState() => _PlayerRowState();
}

class _PlayerRowState extends ConsumerState<PlayerRow> {
  final _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller.text = ref.read(newGameProvider).players[widget.index].name;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final index = widget.index;
    final (player, name, seatColor) = ref.watch(
      newGameProvider.select(
        (game) =>
            (game.players[index], game.nameOf(index), game.colorOf(index)),
      ),
    );
    final notifier = ref.read(newGameProvider.notifier);
    final token = SizedBox.square(
      dimension: tapTargetSize,
      child: Center(child: SeatToken(seatColor, bot: player.isBot)),
    );
    return Container(
      padding: const EdgeInsets.all(space8),
      decoration: player.isBot
          ? BoxDecoration(color: colors.subtle, borderRadius: corners)
          : outlinedBox(colors),
      child: Row(
        spacing: space8,
        children: [
          if (player.isBot)
            token
          else
            Semantics(
              label: 'Choose color',
              child: Tappable(
                onTap: () => showColorSheet(context, (sheetRef) {
                  final game = sheetRef.watch(newGameProvider);
                  return ColorRow(
                    selected: game.players[index].color,
                    takenBy: (color) => switch (game.ownerOf(color)) {
                      final owner? when owner != index => game.nameOf(owner),
                      _ => null,
                    },
                    onPick: (color) =>
                        notifier.change((game) => game.pick(index, color)),
                  );
                }),
                child: token,
              ),
            ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: space2,
              children: [
                if (player.isBot)
                  Text(name, style: headingStyle.copyWith(color: colors.muted))
                else
                  NameField(
                    controller: _controller,
                    hint: player.defaultName,
                    onChanged: (name) =>
                        notifier.change((game) => game.rename(index, name)),
                  ),
                Text(
                  seatColor?.label ??
                      (player.isBot ? 'Takes a free color' : 'Pick a color'),
                  style: captionStyle.copyWith(color: colors.muted),
                ),
              ],
            ),
          ),
          if (index > 0)
            Column(
              children: [
                const Text('Bot', style: captionStyle),
                Switch(
                  value: player.isBot,
                  onChanged: (isBot) {
                    haptic();
                    notifier.change((game) => game.setBot(index, isBot: isBot));
                  },
                ),
              ],
            ),
        ],
      ),
    );
  }
}
