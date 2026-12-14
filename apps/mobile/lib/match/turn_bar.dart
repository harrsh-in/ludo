// Turn bar above the board (docs/design/system.md, compact match layout): whose turn and phase on the left, the countdown in a fixed cell on the right so it never shifts.

import 'package:material_ui/material_ui.dart';

import '../board/homes.dart';
import '../l10n/app_localizations.dart';
import '../rules/engine.dart';
import '../theme.dart';
import 'labels.dart';

class TurnBar extends StatelessWidget {
  const TurnBar({super.key, required this.state, required this.viewSeat, required this.secondsLeft});

  /// Height at normal text size. Large text may grow it; the label narrows first, then wraps, never clips.
  static const double minHeight = 40;

  static const double fontSize = 20;

  final GameState state;

  /// Seat of the player holding this device.
  final int viewSeat;

  /// Whole seconds left in the current window, or null when no window runs.
  final int? secondsLeft;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    // Above 1.3× the label switches to Anek's condensed width before it would wrap.
    final width = scaler.scale(fontSize) > fontSize * 1.3 ? condensedWidth : 100.0;
    final style = TextStyle(
      fontSize: fontSize,
      fontWeight: FontWeight.w600,
      color: BoardColours.surface,
      fontVariations: [FontVariation.width(width)],
    );
    final seconds = secondsLeft;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: minHeight, minWidth: double.infinity),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Row(
          children: [
            Expanded(
              // A live region announces the label when the turn or phase changes, never the ticking timer.
              child: Semantics(
                liveRegion: true,
                child: Text(turnLabel(l, state, viewSeat), key: const ValueKey('turn-label'), style: style),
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
