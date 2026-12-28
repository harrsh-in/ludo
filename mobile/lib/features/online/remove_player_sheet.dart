import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/online/online_words.dart';
import 'package:ludo/core/widgets/show_app_sheet.dart';
import 'package:ludo/features/online/ask_to_remove.dart';
import 'package:ludo/features/online/person_row.dart';
import 'package:ludo/features/online/room_provider.dart';
import 'package:material_ui/material_ui.dart';

const removePlayerTitle = 'Remove a player';

// The host picks the player to remove from a game under way. [pageRef] is of the game screen, which asks once the sheet is closed.
Future<void> showRemovePlayerSheet(
  BuildContext context,
  WidgetRef pageRef,
  String matchId,
) => showAppSheet(
  context,
  title: removePlayerTitle,
  builder: (sheetContext) => Consumer(
    builder: (_, widgetRef, _) {
      final room = widgetRef.watch(roomProvider(matchId));
      return Column(
        spacing: space8,
        children: [
          for (final person in room.people)
            if (person.id != room.myId)
              PersonRow(
                person,
                note: person.isOnline ? '' : awayWord,
                onTap: () {
                  Navigator.pop(sheetContext);
                  askToRemove(
                    context,
                    pageRef,
                    matchId,
                    person,
                    message: 'A bot plays their seat from now on.',
                  );
                },
              ),
        ],
      );
    },
  ),
);
