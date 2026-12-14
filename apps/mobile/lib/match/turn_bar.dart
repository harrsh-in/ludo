// Turn bar above the board (docs/design/system.md, compact match layout): the pawn of the seat to move, then whose turn and phase on the left, the countdown in a fixed cell on the right so it never shifts. TalkBack hears the label on every turn or phase change and the timer once, at a single reminder in the player's own window, never every second.

import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import '../board/homes.dart';
import '../l10n/app_localizations.dart';
import '../lacquer.dart';
import '../rules/engine.dart';
import '../theme.dart';
import 'labels.dart';

class TurnBar extends StatefulWidget {
  const TurnBar({super.key, required this.state, required this.viewSeat, required this.secondsLeft, this.shared = false});

  /// Height at normal text size. Large text may grow it; the label narrows first, then wraps, never clips.
  static const double minHeight = 40;

  static const double fontSize = 20;

  /// Seconds left in the player's own window when TalkBack reads the timer once. Provisional.
  static const int reminderSeconds = 5;

  final GameState state;

  /// Seat of the player holding this device.
  final int viewSeat;

  /// Whole seconds left in the current window, or null when no window runs.
  final int? secondsLeft;

  /// Whether several players share this phone: each human seat is then named, and the reminder comes in every human's window.
  final bool shared;

  /// Whether the seat to move is played on this phone.
  bool get ownTurn => shared ? state.seats[state.turn].kind == SeatKind.human : state.turn == viewSeat;

  @override
  State<TurnBar> createState() => _TurnBarState();
}

class _TurnBarState extends State<TurnBar> {
  @override
  void didUpdateWidget(TurnBar old) {
    super.didUpdateWidget(old);
    final state = widget.state;
    final samePhase = old.state.turn == state.turn && old.state.phase == state.phase && old.state.die == state.die;
    final (before, now) = (old.secondsLeft, widget.secondsLeft);
    if (!widget.ownTurn || state.phase == Phase.ended || !samePhase || before == null || now == null) return;
    if (before > TurnBar.reminderSeconds && now <= TurnBar.reminderSeconds) {
      SemanticsService.sendAnnouncement(View.of(context), AppLocalizations.of(context).turnSecondsLeft(now), Directionality.of(context));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final viewSeat = widget.viewSeat;
    final l = AppLocalizations.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    const fontSize = TurnBar.fontSize;
    // Above 1.3× the label switches to Anek's condensed width before it would wrap.
    final width = scaler.scale(fontSize) > fontSize * 1.3 ? condensedWidth : 100.0;
    final style = TextStyle(
      fontSize: fontSize,
      fontWeight: FontWeight.w700,
      color: BoardColours.surface,
      fontVariations: [FontVariation.weight(700), FontVariation.width(width)],
    );
    final seconds = widget.secondsLeft;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: TurnBar.minHeight, minWidth: double.infinity),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Row(
          children: [
            // The pawn of the seat to move leads the label, so whose turn it is shows before it is read.
            if (state.phase != Phase.ended)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ExcludeSemantics(
                  child: Pawn(key: const ValueKey('turn-pawn'), seat: state.turn, size: 28),
                ),
              ),
            Expanded(
              // A live region announces the label when the turn or phase changes, never the ticking timer.
              child: Semantics(
                liveRegion: true,
                child: Text(
                  turnLabel(l, state, viewSeat, shared: widget.shared),
                  key: const ValueKey('turn-label'),
                  style: style,
                ),
              ),
            ),
            SizedBox(
              // Room for two digits at any text size, so the label never moves as the timer ticks.
              width: scaler.scale(fontSize) * 1.6,
              child: seconds == null
                  ? null
                  : Semantics(
                      label: l.turnSecondsLeft(seconds),
                      child: ExcludeSemantics(
                        child: Text(
                          '$seconds',
                          key: const ValueKey('timer'),
                          textAlign: TextAlign.end,
                          style: style.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
