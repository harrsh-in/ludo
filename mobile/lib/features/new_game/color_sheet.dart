import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:ludo/core/widgets/show_app_sheet.dart';
import 'package:ludo/engine/seat_color.dart';
import 'package:ludo/features/new_game/color_choice.dart';
import 'package:ludo/features/new_game/new_game_provider.dart';
import 'package:material_ui/material_ui.dart';

Future<void> showColorSheet(BuildContext context, int index) =>
    showAppSheet(context, (_) => _ColorSheet(index));

// The colors one player can take. A tap on their own color gives it back.
class _ColorSheet extends ConsumerWidget {
  const _ColorSheet(this.index);

  final int index;

  @override
  Widget build(BuildContext context, WidgetRef widgetRef) {
    final game = widgetRef.watch(newGameProvider);
    void pick(SeatColor? color) {
      widgetRef
          .read(newGameProvider.notifier)
          .change((game) => game.pick(index, color));
      Navigator.pop(context);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: space12,
      children: [
        const Text('Pick a color', style: headingStyle),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: space4,
          children: [
            for (final seatColor in SeatColor.values)
              Expanded(
                child: switch (game.ownerOf(seatColor)) {
                  null => ColorChoice(
                    seatColor,
                    note: '',
                    selected: false,
                    onTap: () => pick(seatColor),
                  ),
                  final owner when owner == index => ColorChoice(
                    seatColor,
                    note: 'Selected',
                    selected: true,
                    onTap: () => pick(null),
                  ),
                  final owner => ColorChoice(
                    seatColor,
                    note: game.nameOf(owner),
                    selected: false,
                  ),
                },
              ),
          ],
        ),
      ],
    );
  }
}
