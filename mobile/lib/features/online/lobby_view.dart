import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/app_route.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/online/game_code.dart';
import 'package:ludo/core/online/online_api.dart';
import 'package:ludo/core/online/online_words.dart';
import 'package:ludo/core/online/server_message.dart';
import 'package:ludo/core/save_or_tell.dart';
import 'package:ludo/core/start_words.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:ludo/core/web_address.dart';
import 'package:ludo/core/widgets/app_screen.dart';
import 'package:ludo/core/widgets/back_bar.dart';
import 'package:ludo/core/widgets/color_row.dart';
import 'package:ludo/core/widgets/color_sheet.dart';
import 'package:ludo/core/widgets/confirm_dialog.dart';
import 'package:ludo/core/widgets/main_button.dart';
import 'package:ludo/core/widgets/panel.dart';
import 'package:ludo/core/widgets/waiting_note.dart';
import 'package:ludo/engine/seat_color.dart';
import 'package:ludo/features/online/ask_to_remove.dart';
import 'package:ludo/features/online/code_tiles.dart';
import 'package:ludo/features/online/my_match_provider.dart';
import 'package:ludo/features/online/open_seat_row.dart';
import 'package:ludo/features/online/person_row.dart';
import 'package:ludo/features/online/room_provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

// Who has joined a game that has not started (docs/LUDO_UI_SPEC.md section 8).
class LobbyView extends ConsumerWidget {
  const LobbyView(this.matchId, this.lobby, {super.key});

  final String matchId;
  final LobbyMessage lobby;

  // The link and the code, into the share sheet of the phone.
  Future<void> _share(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final path = context.namedLocation(
      AppRoute.join.name,
      pathParameters: {codeParameter: lobby.code},
    );
    await runOrTell(
      messenger,
      () => SharePlus.instance.share(
        ShareParams(
          text:
              'Join my Ludo game: ${Uri.https(webHost, path)}\nCode: ${lobby.code}',
        ),
      ),
    );
  }

  // Nothing is kept of a game that has not started, so Back gives the seat up.
  Future<void> _quit(
    BuildContext context,
    WidgetRef widgetRef, {
    required bool isHost,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    final providers = ProviderScope.containerOf(context);
    final room = widgetRef.read(roomProvider(matchId).notifier);
    final isSure = await askToQuit(
      context,
      onlineQuitWords(isStarted: false, isHost: isHost),
    );
    if (!isSure || !context.mounted) return;
    room.hangUp();
    context.goNamed(AppRoute.home.name);
    await runOrTell(messenger, () async {
      await leaveMatch();
      providers.invalidate(myMatchProvider);
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef widgetRef) {
    final (myId, isLost) = widgetRef.watch(
      roomProvider(matchId).select((room) => (room.myId, room.isLost)),
    );
    final LobbyMessage(:people, :hostId, :code) = lobby;
    final isHost = hostId == myId;
    final hostName =
        people.where((person) => person.id == hostId).firstOrNull?.name ??
        'the host';
    final reason = people.length < 2
        ? 'Wait for a friend to join.'
        : people.any((person) => person.color == null)
        ? colorNeededWords
        : null;
    final muted = captionStyle.copyWith(color: context.colors.muted);
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _quit(context, widgetRef, isHost: isHost);
      },
      child: AppScreen(
        appBar: const BackBar(Text(onlineTitle)),
        footer: Column(
          spacing: space8,
          children: [
            if (isLost) const WaitingNote(reconnectingWords, isLine: true),
            if (!isHost)
              Text(
                'Waiting for $hostName to start',
                style: headingStyle,
                textAlign: TextAlign.center,
              )
            else if (reason != null)
              Text(reason, style: muted, textAlign: TextAlign.center),
            Row(
              spacing: space12,
              children: [
                Expanded(
                  child: MainButton(
                    'Share',
                    secondary: true,
                    onPressed: () => _share(context),
                  ),
                ),
                if (isHost)
                  Expanded(
                    child: MainButton(
                      startGameLabel,
                      onPressed: reason == null && !isLost
                          ? widgetRef.read(roomProvider(matchId).notifier).start
                          : null,
                    ),
                  ),
              ],
            ),
          ],
        ),
        children: [
          Panel(title: gameCodeWords, children: [CodeTiles(code)]),
          Panel(
            title: 'Players',
            note: '${people.length} of ${SeatColor.values.length}',
            children: [
              for (final person in people)
                PersonRow(
                  person,
                  note: [
                    if (person.id == hostId) 'Host',
                    if (person.id == myId) 'You',
                    if (!person.isOnline) awayWord,
                    if (person.id == myId && person.color == null)
                      'Tap to pick a color',
                  ].join(', '),
                  // The server has to hear both.
                  onTap: person.id == myId && !isLost
                      ? () => showColorSheet(context, (sheetRef) {
                          final room = sheetRef.watch(roomProvider(matchId));
                          return ColorRow(
                            selected: room.me?.color,
                            takenBy: (color) => room.people
                                .where(
                                  (other) =>
                                      other.color == color && other.id != myId,
                                )
                                .firstOrNull
                                ?.name,
                            onPick: (color) {
                              // A color is changed, never given back.
                              if (color != null) {
                                sheetRef
                                    .read(roomProvider(matchId).notifier)
                                    .pickColor(color);
                              }
                            },
                          );
                        })
                      : null,
                  onRemove: isHost && person.id != myId && !isLost
                      ? () => askToRemove(
                          context,
                          widgetRef,
                          matchId,
                          person,
                          message: 'They cannot join this game again.',
                        )
                      : null,
                ),
              if (people.length < SeatColor.values.length) const OpenSeatRow(),
            ],
          ),
        ],
      ),
    );
  }
}
